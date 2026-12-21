// JobQueueService 内存编排器（PRD §10.7）：只留调度、单任务状态机、cancel 竞态裁决。
// LB-03 拆分：产物落盘→JobMediaPersister；写库/启动恢复→JobStatePersister；
// 句柄→JobHandleImpl；共享内件（RunningJob / 裁决谓词）→job_queue_util。

import 'dart:async';
import 'dart:collection';
import 'dart:math';

import '../core/constants/job_statuses.dart';
import '../core/db/columns.dart';
import '../core/errors/ink_error.dart';
import '../core/interfaces/batch_result_repository.dart';
import '../core/interfaces/generation_provider.dart';
import '../core/logging/logger_service.dart';
import '../core/interfaces/job_media_persister.dart';
import '../core/interfaces/job_queue_service.dart';
import '../core/interfaces/job_repository.dart';
import '../core/interfaces/node_repository.dart';
import '../core/interfaces/thumbnail_service.dart';
import '../core/interfaces/file_resolver_service.dart';
import '../core/interfaces/video_download_service.dart';
import '../core/models/generation_task.dart';
import '../core/models/job_status.dart';
import '../core/interfaces/provider_registry.dart';
import 'job_queue/job_handle_impl.dart';
import 'job_queue/job_media_persister.dart';
import 'job_queue/job_queue_util.dart';
import 'job_queue/job_state_persister.dart';

// FIFO + 索引：取消时只标记，出队时跳过，摊还 O(1)。
/// 全局并发上限（渲染队列面板只读显示）。
const int kDefaultGlobalConcurrency = 2;

class InMemoryJobQueueService implements JobQueueService {
  InMemoryJobQueueService({
    required ProviderRegistry registry,
    JobRepository? repo,
    FileResolverService? fileResolver,
    NodeRepository? nodeRepo,
    BatchResultRepository? batchResultRepo,
    VideoDownloadService? videoDownloader,
    ThumbnailService? thumbnailService,
    LoggerService? logger,
    int globalConcurrency = kDefaultGlobalConcurrency,
    Duration pollInitialInterval = const Duration(seconds: 3),
    Duration pollMaxInterval = const Duration(seconds: 30),
    double pollBackoffMultiplier = 2.0,
    Duration pollTimeout = const Duration(minutes: 30),
    Random? random,
  })  : _registry = registry,
        _logger = logger,
        _globalConcurrency = globalConcurrency,
        _pollInitial = pollInitialInterval,
        _pollMax = pollMaxInterval,
        _pollMultiplier = pollBackoffMultiplier,
        _pollTimeout = pollTimeout,
        _random = random ?? Random(),
        _media = (fileResolver != null ||
                nodeRepo != null ||
                batchResultRepo != null ||
                videoDownloader != null ||
                thumbnailService != null)
            ? JobMediaPersisterImpl(
                fileResolver: fileResolver,
                nodeRepo: nodeRepo,
                batchResults: batchResultRepo,
                downloader: videoDownloader,
                thumbnail: thumbnailService,
                logger: logger,
              )
            : const NullJobMediaPersister() {
    _state = JobStatePersister(
      repo: repo,
      batchResults: batchResultRepo,
      nodeRepo: nodeRepo,
      logger: logger,
      media: _media,
    );
  }

  final ProviderRegistry _registry;
  final LoggerService? _logger;
  final JobMediaPersister _media;
  late final JobStatePersister _state;
  final int _globalConcurrency;

  final Duration _pollInitial;
  final Duration _pollMax;
  final double _pollMultiplier;
  final Duration _pollTimeout;
  final Random _random;

  final Queue<PendingJob> _pending = Queue<PendingJob>();
  final Map<String, PendingJob> _pendingIndex = <String, PendingJob>{};
  final Map<String, RunningJob> _running = <String, RunningJob>{};
  final Map<String, int> _perProviderSlots = <String, int>{};
  bool _disposed = false;

  List<ResumableJob> _recovered = const [];
  Future<void>? _initializing;

  @override
  Future<void> init() => _initializing ??= _recover();

  Future<void> _recover() async {
    _recovered = await _state.init(_registry);
  }

  @override
  List<ResumedJob> resume() {
    if (_disposed) return const [];
    final jobs = _recovered;
    _recovered = const [];
    return [
      for (final job in jobs)
        (job, _enqueue(pollingTask(job), job.remoteTaskId)),
    ];
  }

  @override
  Future<JobHandle> submit(GenerationTask task) async => _enqueue(task, null);

  JobHandle _enqueue(GenerationTask task, String? remoteId) {
    if (_disposed) throw StateError('JobQueueService disposed');
    if (_pendingIndex.containsKey(task.jobId) ||
        _running.containsKey(task.jobId)) {
      throw StateError('jobId ${task.jobId} already submitted');
    }
    // ignore: close_sinks  // 终态由 JobHandleImpl._complete 关闭
    final controller = StreamController<JobStatus>.broadcast();
    final doneCompleter = Completer<JobStatus>();
    final handle = JobHandleImpl(task.jobId, controller, doneCompleter);

    _logger?.debug(kJobQueueLogModule, 'job queued', extra: {
      'job_id': task.jobId,
      'provider_id': task.providerId,
    });
    final pendingJob = PendingJob(task, handle, remoteId);
    _pending.add(pendingJob);
    _pendingIndex[task.jobId] = pendingJob;
    _schedule();
    return handle;
  }

  @override
  Future<void> cancel(String jobId) async {
    if (_disposed) return;
    final pending = _pendingIndex.remove(jobId);
    if (pending != null) {
      pending.cancelled = true;
      await _finishCancelled(pending.task, pending.handle);
      final remoteId = pending.remoteId;
      if (remoteId != null) {
        final provider = _registry.get(pending.task.providerId);
        await _cancelProvider(provider, remoteId, jobId);
      }
      return;
    }
    final running = _running[jobId];
    if (running == null) return;
    running.cancelled = true;
    await _state.persistCancel(jobId,
        fromStatuses: const [JobStatuses.submitted, JobStatuses.polling]);
    running.wake(); // ME-01：中断退避睡眠，让 _pollLoop 立即收敛到 cancelled
    await _cancelProvider(
        running.provider, running.providerJobId ?? jobId, jobId);
  }

  Future<void> _finishCancelled(GenerationTask task, JobHandleImpl handle) async {
    await _state.persistCancel(task.jobId, fromStatuses: _inFlight);
    if (task.batchSize > 1) {
      await _media.convergeSlots(
        task.jobId,
        toStatus: SlotStatuses.cancelled,
        errorCode: InkErrorCode.cancelledByUser.wire,
      );
    }
    _emitFailure(handle, _cancelledError(task.jobId));
  }

  Future<void> _cancelProvider(
    Submittable provider,
    String remoteId,
    String jobId,
  ) async {
    if (provider is Cancellable) {
      try {
        await (provider as Cancellable).cancel(remoteId);
      } on InkError catch (e) {
        _logger?.warn(kJobQueueLogModule, 'provider cancel failed (swallowed)',
            extra: {'job_id': jobId, 'error_code': e.code.wire});
      }
    }
  }

  @override
  int get lostOnExitCount {
    if (_disposed) return 0;
    // 取消时立即移出索引，队列本身可能还有已取消的条目。
    final pending = _pendingIndex.values.where((p) => !isRemoteJobId(p.remoteId));
    final running = _running.values.where(
      (job) => !job.cancelled && !isRemoteJobId(job.providerJobId),
    );
    return pending.length + running.length;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final p in _pending) {
      if (!p.cancelled) _exit(p.handle, p.remoteId);
    }
    _pending.clear();
    _pendingIndex.clear();
    for (final running in _running.values) {
      if (running.cancelled) {
        _emitFailure(running.handle, _cancelledError(running.handle.jobId));
      } else {
        running.suspended = true;
        _exit(running.handle, running.providerJobId);
      }
      running.wake();
    }
  }

  static const _inFlight = [
    JobStatuses.pending,
    JobStatuses.submitted,
    JobStatuses.polling,
  ];

  void _exit(JobHandleImpl handle, String? remoteId) {
    if (!isRemoteJobId(remoteId)) {
      // 关池后写入可能失败，下次启动兜底。
      _state
          .persistCancel(handle.jobId, onExit: true, fromStatuses: _inFlight)
          .ignore();
    }
    _emitFailure(handle, CancelledError.onExit(extra: {'job_id': handle.jobId}));
  }

  void _schedule() {
    if (_disposed) return;
    while (_pending.isNotEmpty && _pending.first.cancelled) {
      _pending.removeFirst();
    }
    while (_pending.isNotEmpty &&
        _running.length < _globalConcurrency) {
      final next = _pickNextSchedulable();
      if (next == null) return; // 所有 pending 都被 per-provider 限流卡住
      _pending.remove(next);
      _pendingIndex.remove(next.task.jobId);
      _perProviderSlots.update(next.task.providerId, (n) => n + 1,
          ifAbsent: () => 1);
      unawaited(_runJob(next));
    }
  }

  PendingJob? _pickNextSchedulable() {
    for (final p in _pending) {
      if (p.cancelled) continue;
      final cap = _registry.get(p.task.providerId).capabilities.maxConcurrentJobs;
      final used = _perProviderSlots[p.task.providerId] ?? 0;
      if (used < cap) return p;
    }
    return null;
  }

  void _release(String providerId) {
    final cur = _perProviderSlots[providerId] ?? 0;
    if (cur <= 1) {
      _perProviderSlots.remove(providerId);
    } else {
      _perProviderSlots[providerId] = cur - 1;
    }
  }

  Future<void> _runJob(PendingJob job) async {
    final task = job.task;
    final handle = job.handle;
    final provider = _registry.get(task.providerId);
    final running = RunningJob(provider: provider, handle: handle);
    _running[task.jobId] = running;

    try {
      var providerJobId = job.remoteId;
      if (providerJobId == null) {
        await _state.persistTransition(
          task.jobId,
          from: const [JobStatuses.pending],
          to: JobStatuses.submitted,
          extra: {JobCol.submittedAt: DateTime.now().toUtc().toIso8601String()},
        );
        if (running.suspended) return;
        providerJobId = await provider.submit(task);
        if (running.suspended) return;
        running.providerJobId = providerJobId;
        await _state.persistUpdate(
            task.jobId, {JobCol.remoteTaskId: providerJobId});
      } else {
        running.providerJobId = providerJobId;
      }
      if (running.suspended) return;
      if (provider is! Pollable) {
        throw ProviderError(
          code: InkErrorCode.providerServer,
          extra: {
            'provider_id': provider.capabilities.providerId,
            'reason': 'provider_not_pollable',
          },
        );
      }

      final caps = provider.capabilities;
      await _pollLoop(
        provider as Pollable,
        providerJobId,
        task,
        handle,
        running,
        pollTimeout: caps.pollTimeout ?? _pollTimeout,
        pollInitial: caps.pollInterval ?? _pollInitial,
      );
    } catch (e, st) {
      if (running.suspended) return;
      final error = e is InkError
          ? e
          : UnknownError(cause: e, stackTrace: st, extra: {'job_id': task.jobId});
      if (running.canResume && canDeferFetch(error)) {
        // 暂停只结束本次句柄，不写终态。取消已抢先时仍须收敛槽位。
        if (running.cancelled) {
          await _finishCancelled(task, handle);
        } else {
          _emitFailure(handle, RemoteResultPendingError(cause: error));
        }
        return;
      }
      await _finishFailure(task, running, error);
    } finally {
      _running.remove(task.jobId);
      _release(task.providerId);
      _schedule();
    }
  }

  Future<void> _finishFailure(
    GenerationTask task,
    RunningJob running,
    InkError error,
  ) async {
    int? rows;
    try {
      rows = await _state.persistFailure(task, error, running);
    } catch (_) {
      // 还原时池可能已关闭，仍须结束句柄。
    }
    _emitFailure(running.handle, _arbitrate(rows, running, error, task.jobId));
  }

  Future<void> _pollLoop(
    Pollable provider,
    String providerJobId,
    GenerationTask task,
    JobHandleImpl handle,
    RunningJob running, {
    required Duration pollTimeout,
    required Duration pollInitial,
  }) async {
    final backoff = PollBackoff(
      pollInitial,
      _pollMax,
      _pollMultiplier,
      _random,
      pollTimeout,
    );
    var enteredPolling = false;
    var downloads = 0;
    InkError? lastPollError;

    while (!running.suspended) {
      if (running.cancelled) {
        await _finishCancelled(task, handle);
        return;
      }
      if (backoff.expired) {
        final timeoutErr = ProviderError(
          code: InkErrorCode.pollTimeout,
          extra: {'provider_id': task.providerId, 'job_id': task.jobId},
        );
        if (running.canResume) throw lastPollError ?? timeoutErr;
        final rows = await _state.persistTimeout(task, timeoutErr, running);
        _emitFailure(handle, _arbitrate(rows, running, timeoutErr, task.jobId));
        return;
      }

      final JobStatus status;
      try {
        status = await provider.poll(providerJobId);
        lastPollError = null;
      } on InkError catch (e) {
        if (!e.retryable) rethrow;
        lastPollError = e;
        await backoff.wait(running);
        continue;
      }
      if (running.suspended) return;
      switch (status) {
        case JobInProgress(:final progress):
          if (!enteredPolling) {
            await _state.persistTransition(
              task.jobId,
              from: const [JobStatuses.submitted, JobStatuses.polling],
              to: JobStatuses.polling,
              extra: {JobCol.progress: progress},
            );
            enteredPolling = true;
          } else {
            await _state.persistUpdate(task.jobId, {JobCol.progress: progress});
          }
          handle.emit(status);
        case JobSuccess(:final inlineBytes, :final remoteUrls):
          // HI-02：cancel 已落库则不再落盘 / 下载，直接收敛 cancelled。
          if (running.cancelled) {
            await _finishCancelled(task, handle);
            return;
          }
          final hasInline = inlineBytes != null && inlineBytes.isNotEmpty;

          validateBatchOutput(task, hasInline, remoteUrls);
          if (hasInline) {
            final ioErr =
                await _media.persistInlineBytes(task, inlineBytes, running);
            if (running.suspended) return;
            if (ioErr != null) throw ioErr;
          }

          // 批量下 inline 与 remote 互斥，避免同名双写。
          if (remoteUrls.isNotEmpty && !(task.batchSize > 1 && hasInline)) {
            downloads++;
            try {
              final err =
                  await _media.persistRemoteUrls(task, remoteUrls, running);
              if (err != null) throw err;
            } on InkError catch (e) {
              if (!e.retryable || downloads >= 3) rethrow;
              // 签名链接可能过期，退避后重新轮询。
              await backoff.wait(running);
              continue;
            }
            if (running.suspended) return;
          }
          final rows = await _state.persistTransition(
            task.jobId,
            from: const [JobStatuses.submitted, JobStatuses.polling],
            to: JobStatuses.success,
            extra: {
              JobCol.completedAt: DateTime.now().toUtc().toIso8601String(),
              JobCol.progress: 1.0,
              JobCol.errorCode: null,
              JobCol.errorMessage: null,
            },
          );
          // HI-02：0 行 = cancel 抢先落库，对外以 cancelled 为准，不补发 success。
          if (_lostToCancel(rows, running)) {
            _emitFailure(handle, _cancelledError(task.jobId));
            return;
          }
          handle.emit(status);
          handle.complete(status);
          return;
        case JobFailure(:final error):
          // 服务商明确判定任务失败，即使错误码与临时故障相同也要落终态。
          await _finishFailure(task, running, error);
          return;
      }

      await backoff.wait(running);
    }
  }

  /// 终态写库被 cancel 抢先：有 repo 时以 affectedRows==0 为准；
  /// 无 repo（纯内存）时退化为内存 cancelled 标志。
  bool _lostToCancel(int? rows, RunningJob running) =>
      lostToCancel(rows: rows, cancelled: running.cancelled);

  /// 终态裁决：cancel 赢 → 对外发 cancelled，否则用原终态错误。
  InkError _arbitrate(
    int? rows,
    RunningJob running,
    InkError original,
    String jobId,
  ) =>
      _lostToCancel(rows, running) ? _cancelledError(jobId) : original;

  void _emitFailure(JobHandleImpl handle, InkError error) {
    final failure = JobStatus.failure(error: error);
    handle.emit(failure);
    handle.complete(failure);
  }

  InkError _cancelledError(String jobId) =>
      CancelledError.byUser(extra: {'job_id': jobId});
}
