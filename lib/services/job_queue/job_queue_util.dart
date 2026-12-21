// JobQueue 共享内件（LB-03）：日志 module 常量、纯裁决谓词、运行态值对象。
import 'dart:async';
import 'dart:math';

import '../../core/errors/ink_error.dart';
import '../../core/interfaces/generation_provider.dart';
import '../../core/interfaces/job_media_persister.dart';
import '../../core/interfaces/job_repository.dart';
import '../../core/models/generation_task.dart';
import '../../core/models/provider_capabilities.dart';
import 'job_handle_impl.dart';

/// 队列日志 module 名（内部标识，非 i18n）。
const String kJobQueueLogModule = 'jobqueue';

/// 错误消息落库截断上限守卫。
String truncate(String s, int max) => s.length <= max ? s : s.substring(0, max);

/// 终态写库被 cancel 抢先的单一真相源：running 已取消 且 affectedRows 为
/// 0（被抢写）/ null（纯内存无行数）。orchestrator 的 _lostToCancel 与
/// media persister 的 slot 收敛共用同一谓词，杜绝二处漂移。
bool lostToCancel({required int? rows, required bool cancelled}) =>
    cancelled && (rows == null || rows == 0);

bool isRemoteJobId(String? id) => id != null && !id.startsWith('local://');

bool canDeferFetch(InkError error) =>
    error.retryable ||
    error.code == InkErrorCode.invalidKey ||
    error.code == InkErrorCode.localIOError ||
    error.code == InkErrorCode.pollTimeout;

/// 轮询和重新取下载链接共享退避与截止时间。
class PollBackoff {
  PollBackoff(
    this._interval,
    this.maximum,
    this.multiplier,
    this.random,
    Duration timeout,
  ) : deadline = DateTime.now().add(timeout);

  Duration _interval;
  final Duration maximum;
  final double multiplier;
  final Random random;
  final DateTime deadline;

  bool get expired => !DateTime.now().isBefore(deadline);

  Future<void> wait(RunningJob running) {
    // ±20% 抖动；取消和退出可唤醒等待。
    final jitter = 1.0 + (random.nextDouble() - 0.5) * 0.4;
    final nextMs = (_interval.inMilliseconds * multiplier * jitter).round();
    _interval = Duration(milliseconds: nextMs.clamp(0, maximum.inMilliseconds));
    final remaining = deadline.difference(DateTime.now());
    if (_interval < remaining) return running.sleep(_interval);
    // Timer 按毫秒截断，不能在截止前提前唤醒再发一次请求。
    return running.sleep(Duration(milliseconds: remaining.inMilliseconds + 1));
  }
}

class PendingJob {
  PendingJob(this.task, this.handle, this.remoteId);
  final String? remoteId;
  final GenerationTask task;
  final JobHandleImpl handle;
  bool cancelled = false;
}

void validateBatchOutput(GenerationTask task, bool hasInline, List<String> urls) {
  if (task.batchSize > 1 && !hasInline && urls.isEmpty) {
    throw ProviderError(
      code: InkErrorCode.providerInvalidResponse,
      extra: {
        'provider_id': task.providerId,
        'job_id': task.jobId,
        'reason': 'batch_zero_outputs',
      },
    );
  }
}

/// 运行中的任务：provider 句柄 + 取消位 + 可中断退避睡眠句柄。
class RunningJob implements CancelSignal {
  RunningJob({required this.provider, required this.handle});
  final Submittable provider;
  final JobHandleImpl handle;
  String? providerJobId;
  @override
  bool get canResume => isRemoteJobId(providerJobId);
  @override
  bool cancelled = false;
  @override
  bool suspended = false;

  Future<void> sleep(Duration duration) {
    if (suspended || cancelled) return Future.value();
    final completer = Completer<void>();
    sleeper = completer;
    final timer = Timer(duration, wake);
    return completer.future.whenComplete(() {
      timer.cancel();
      sleeper = null;
    });
  }

  /// 当前退避睡眠的句柄；cancel/dispose 经 [wake] 提前唤醒。
  Completer<void>? sleeper;

  void wake() {
    final s = sleeper;
    if (s != null && !s.isCompleted) s.complete();
  }
}

// 续轮不提交。提示词、分辨率和比例仅填构造必需的占位值。
GenerationTask pollingTask(ResumableJob job) => GenerationTask(
      jobId: job.jobId,
      providerId: job.providerId,
      projectId: job.projectId,
      canvasId: job.canvasId,
      resultNodeId: job.resultNodeId,
      batchSize: job.batchSize,
      seed: job.seed,
      mode: job.isVideo ? GenerationMode.textToVideo : GenerationMode.textToImage,
      prompt: '',
      resolution: Resolution.p1080,
      aspectRatio: AspectRatio.r1x1,
    );
