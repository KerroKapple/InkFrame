// JobQueueService 批量/变体生产侧（M2 P0）：
//   - batchSize>1 逐 URL 下载到 images/{jobId}-{i}.png，逐 slot 落终态
//   - 远端下载失败保留生成中的槽位，重启后补齐
//   - URL 数 < batchSize → 缺失 slot 收敛 error
//   - 取消：已成功 slot 保留，generating slot → cancelled，job 对外 cancelled
//   - init() 孤儿回收：generating slot → cancelled(cancelled_on_exit)
//   - batchSize==1 主路径：不触碰 slot 表，命名仍 {jobId}.png

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/interfaces/generation_provider.dart';
import 'package:inkframe/core/interfaces/job_repository.dart';
import 'package:inkframe/core/interfaces/node_repository.dart';
import 'package:inkframe/core/interfaces/video_download_service.dart';
import 'package:inkframe/core/models/cost_model.dart';
import 'package:inkframe/core/models/generation_task.dart';
import 'package:inkframe/core/models/job_status.dart';
import 'package:inkframe/core/interfaces/file_resolver_service.dart';
import 'package:inkframe/core/models/key_validation_result.dart';
import 'package:inkframe/core/models/provider_capabilities.dart';
import 'package:inkframe/core/paths/app_paths.dart';
import 'package:inkframe/features/generation/generation_job_tracker.dart';
import 'package:inkframe/features/generation/models/job_state.dart';
import 'package:inkframe/features/generation/providers/jobs_registry.dart';
import 'package:inkframe/providers/provider_registry.dart';
import 'package:inkframe/services/file_resolver_service.dart';
import 'package:inkframe/services/job_queue_service.dart';

import '../_harness/fake_batch_result.dart';

// ---------- fakes -------------------------------------------------------

class _FakeProvider implements Submittable, Pollable, KeyValidatable {
  _FakeProvider({
    required this.providerId,
    required this.pollSequence,
    this.pollError,
  }) : _capabilities = ProviderCapabilities(
          providerId: providerId,
          region: ProviderRegion.global,
          modes: const [GenerationMode.textToImage],
          supportedRatios: const [AspectRatio.r1x1],
          supportedResolutions: const [Resolution.p1080],
          supportedDurations: const [5],
          supportedCameras: const [CameraMovement.static_],
          maxBatchSize: 4,
          maxRefImages: 0,
          refImagesIncludeKeyframes: false,
          supportsFirstFrame: false,
          supportsLastFrame: false,
          supportsNegativePrompt: false,
          supportsSeed: false,
          supportsSound: false,
          supportsBatch: true,
          supportsCancellation: false,
          supportsPolling: true,
          costModel: const CostModel.perCall(usdPerCall: 0.1),
          maxConcurrentJobs: 2,
          qps: 1,
          burst: 1,
        );
  final String providerId;
  final List<JobStatus> pollSequence;
  final ProviderCapabilities _capabilities;
  int _pollCalls = 0;
  final InkError? pollError;
  final polled = <String>[];
  int submissions = 0;

  @override
  ProviderCapabilities get capabilities => _capabilities;

  @override
  Future<JobId> submit(GenerationTask task) async {
    submissions++;
    return 'fake-${task.jobId}';
  }

  @override
  Future<JobStatus> poll(JobId id) async {
    polled.add(id);
    if (pollError != null) throw pollError!;
    final idx = _pollCalls.clamp(0, pollSequence.length - 1);
    _pollCalls++;
    return pollSequence[idx];
  }

  @override
  Future<KeyValidationResult> validateApiKey(String key) async =>
      const KeyValidationResult.valid();
}

class _FakeJobRepo implements JobRepository {
  final Map<String, Map<String, Object?>> rows = {};
  void seed(String id, {String status = 'pending'}) {
    rows[id] = {'id': id, 'status': status};
  }

  @override
  Future<int> transitionStatus({
    required String id,
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  }) async {
    final row = rows[id];
    if (row == null) return 0;
    final cur = row['status'] as String?;
    if (cur == null || !fromStatuses.contains(cur)) return 0;
    row['status'] = toStatus;
    row.addAll(extra);
    return 1;
  }

  final candidates = <ResumableJob>[];

  @override
  Future<List<ResumableJob>> listResumable() async => candidates;

  @override
  Future<int> bulkTransition({
    List<String> excludeJobIds = const [],
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  }) async {
    var n = 0;
    for (final row in rows.values) {
      if (!excludeJobIds.contains(row['id']) && fromStatuses.contains(row['status'])) {
        row['status'] = toStatus;
        row.addAll(extra);
        n++;
      }
    }
    return n;
  }

  @override
  Future<int> update(String id, Map<String, Object?> patch) async {
    rows[id]?.addAll(patch);
    return 1;
  }

  @override
  Future<int> purgeExpired({required Duration retention}) async => 0;
  @override
  Future<int> purgePerCanvasCap({required int cap}) async => 0;
  @override
  Future<String> create({
    required String canvasId,
    required String sourceNodeId,
    String? resultNodeId,
    required String providerId,
    required String jobType,
    required String fullPrompt,
    required String userPrompt,
    Map<String, Object?> parameters = const <String, Object?>{},
    int batchSize = 1,
    int maxRetries = 3,
    DateTime? timeoutAt,
  }) =>
      throw UnimplementedError();
  @override
  Future<int> hardDelete(String id) => throw UnimplementedError();
}

class _Registry extends JobsRegistry {
  late JobState last;

  @override
  void upsert(JobState job) => last = job;
}

class _FakeNodeRepo implements NodeRepository {
  final deleted = <String>[];
  final Map<String, List<Map<String, Object?>>> patches = {};

  @override
  Future<int> patchTypeConfig(String id, Map<String, Object?> patch) async {
    patches.putIfAbsent(id, () => []).add(Map<String, Object?>.from(patch));
    return 1;
  }

  @override
  Future<String> create({
    required String canvasId,
    required String type,
    required String nodeRole,
    String label = '',
    String? sourceNodeId,
    String? laneId,
    double positionX = 0,
    double positionY = 0,
    double width = 240,
    double height = 240,
    int zIndex = 0,
    Map<String, Object?> typeConfig = const <String, Object?>{},
  }) =>
      throw UnimplementedError();
  @override
  Future<Map<String, Object?>?> findById(String id) async =>
      {'type_config': patches[id]?.last};
  @override
  Future<List<Map<String, Object?>>> listByCanvas(String canvasId) =>
      throw UnimplementedError();
  @override
  Future<List<Map<String, Object?>>> listOrphanResults(String canvasId) =>
      throw UnimplementedError();
  @override
  Future<int> softDeleteEmptyOrphanResults() async => 0;

  @override
  Future<List<String>> listAllMediaUrls() async => const <String>[];
  @override
  Future<int> update(String id, Map<String, Object?> patch) =>
      throw UnimplementedError();
  @override
  Future<int> softDelete(String id) async {
    deleted.add(id);
    return 1;
  }
  @override
  Future<int> restore(String id) => throw UnimplementedError();
  @override
  Future<int> hardDelete(String id) => throw UnimplementedError();
}

/// URL 含 'bad' 时抛 404，其余落盘成功。
class _SelectiveDownloader implements VideoDownloadService {
  final List<String> succeeded = [];
  final attempts = <String>[];
  void Function()? onSecond;

  @override
  Future<File> download({
    required String url,
    required File destination,
  }) async {
    attempts.add(url);
    if (attempts.length == 2) onSecond?.call();
    if (url == 'disk') throw const FileSystemException('disk full');
    if (url.contains('bad')) {
      throw VideoDownloadError(url: url, httpStatus: 404);
    }
    succeeded.add(url);
    await destination.parent.create(recursive: true);
    await destination.writeAsBytes(const [1, 2, 3], flush: true);
    return destination;
  }
}

/// 首张下载成功后触发 [afterFirst]（用于循环中 cancel），并统计调用次数。
class _CancelAfterFirstDownloader implements VideoDownloadService {
  Future<void> Function()? afterFirst;
  int calls = 0;

  @override
  Future<File> download({
    required String url,
    required File destination,
  }) async {
    calls++;
    await destination.parent.create(recursive: true);
    await destination.writeAsBytes(const [1, 2, 3], flush: true);
    if (calls == 1) {
      await afterFirst?.call();
    }
    return destination;
  }
}

// ---------- helpers -----------------------------------------------------

const _kNode = 'node-1';

InMemoryJobQueueService _build({
  required ProviderRegistry registry,
  required _FakeJobRepo repo,
  required _FakeNodeRepo nodeRepo,
  required FileResolverService fileResolver,
  required FakeBatchResultRepo batchRepo,
  VideoDownloadService? downloader,
  Duration timeout = const Duration(seconds: 5),
}) =>
    InMemoryJobQueueService(
      registry: registry,
      repo: repo,
      nodeRepo: nodeRepo,
      fileResolver: fileResolver,
      batchResultRepo: batchRepo,
      videoDownloader: downloader,
      globalConcurrency: 2,
      pollInitialInterval: const Duration(milliseconds: 1),
      pollMaxInterval: const Duration(milliseconds: 5),
      pollBackoffMultiplier: 1.0,
      pollTimeout: timeout,
    );

GenerationTask _task({
  required String jobId,
  int batchSize = 3,
  String providerId = 'fake',
}) =>
    GenerationTask(
      providerId: providerId,
      jobId: jobId,
      projectId: 'proj-1',
      canvasId: 'canvas-1',
      resultNodeId: _kNode,
      mode: GenerationMode.textToImage,
      prompt: 'x',
      resolution: Resolution.p1080,
      aspectRatio: AspectRatio.r1x1,
      batchSize: batchSize,
    );

Future<void> _seedSlots(
  FakeBatchResultRepo repo,
  String jobId,
  int count, {
  String status = 'generating',
}) async {
  for (var i = 0; i < count; i++) {
    await repo.create(
      nodeId: _kNode,
      jobId: jobId,
      slotIndex: i,
      status: status,
    );
  }
}

Map<String, Object?> _slot(FakeBatchResultRepo repo, int index) =>
    repo.rows.values.firstWhere((r) => r['slot_index'] == index);

void main() {
  group('InMemoryJobQueueService 批量 slot 落库', () {
    late Directory tmp;
    late FileResolverService fileResolver;
    late _FakeJobRepo repo;
    late _FakeNodeRepo nodeRepo;
    late FakeBatchResultRepo batchRepo;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('ink_jq_batch_');
      fileResolver = DefaultFileResolverService(DefaultAppPaths.forRoot(tmp));
      repo = _FakeJobRepo();
      nodeRepo = _FakeNodeRepo();
      batchRepo = FakeBatchResultRepo();
    });

    tearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });

    test('多 URL 全成功：逐 slot success + 命名 -i + 主图=首张 + job success', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: [
          'https://fake/0.png',
          'https://fake/1.png',
          'https://fake/2.png',
        ]),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jb1');
      await _seedSlots(batchRepo, 'jb1', 3);
      final downloader = _SelectiveDownloader();

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: downloader,
      );
      final h = await svc.submit(_task(jobId: 'jb1'));
      final terminal = await h.done;

      expect(terminal, isA<JobSuccess>());
      expect(repo.rows['jb1']!['status'], 'success');
      for (var i = 0; i < 3; i++) {
        final s = _slot(batchRepo, i);
        expect(s['status'], 'success', reason: 'slot $i');
        expect(s['output_url'], 'images/jb1-$i.png');
        expect(s['completed_at'], isNotNull);
        final f = File(
          '${tmp.path}/projects/proj-1/canvases/canvas-1/images/jb1-$i.png',
        );
        expect(f.existsSync(), isTrue, reason: 'file $i');
      }
      // 首张成功图作主图（维持现有主图渲染）。
      expect(nodeRepo.patches[_kNode]!.first['image_url'], 'images/jb1-0.png');
      svc.dispose();
    });

    InMemoryJobQueueService launch(
      _FakeProvider provider,
      _SelectiveDownloader downloader, {
      Duration timeout = const Duration(seconds: 5),
    }) {
      final queue = _build(
        registry: CachingProviderRegistry({'fake': () => provider}),
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: downloader,
        timeout: timeout,
      );
      addTearDown(queue.dispose);
      return queue;
    }

    void recoverPaidRow() {
      final row = repo.rows['paid']!;
      expect(row['status'], anyOf('submitted', 'polling'));
      expect(row['remote_task_id'], 'fake-paid');
      expect(row['completed_at'], isNull);
      expect(row['error_code'], isNull);
      expect(row['error_message'], isNull);
      repo.candidates.add(ResumableJob(
        jobId: 'paid',
        providerId: 'fake',
        remoteTaskId: row['remote_task_id'] as String,
        projectId: 'proj-1',
        canvasId: 'canvas-1',
        sourceNodeId: 's',
        resultNodeId: _kNode,
        batchSize: 2,
        isVideo: false,
      ));
    }

    const fresh = JobStatus.success(remoteUrls: ['fresh0', 'fresh1']);
    for (final cause in const <InkError>[
      ProviderError(code: InkErrorCode.invalidKey),
      ProviderError(code: InkErrorCode.invalidKey, extra: {'reason': 'key_not_configured'}),
      LocalIOError(extra: {'op': 'retrieve'}),
      LocalIOError(extra: {'op': 'write'}),
      NetworkError(code: InkErrorCode.networkTimeout),
      NetworkError(code: InkErrorCode.networkOffline),
      ProviderError(code: InkErrorCode.providerBusy),
      ProviderError(code: InkErrorCode.providerServer),
      ProviderError(code: InkErrorCode.pollTimeout),
      DownloadError(),
    ]) {
      test('远端 ${cause.code.wire} ${cause.extra} 保留任务，下次启动补齐', () async {
        repo.seed('paid');
        await _seedSlots(batchRepo, 'paid', 2);
        final timeout = cause.code == InkErrorCode.pollTimeout;
        final disk = cause.extra['op'] == 'write';
        final fetching = disk || cause is DownloadError;
        final provider = _FakeProvider(
          providerId: 'fake',
          pollError: timeout || fetching ? null : cause,
          pollSequence: [
            if (timeout)
              const JobStatus.inProgress(progress: 0.5)
            else if (disk)
              const JobStatus.success(remoteUrls: ['good', 'disk'])
            else
              const JobStatus.success(remoteUrls: ['good', 'bad']),
          ],
        );
        final downloads = _SelectiveDownloader();
        final first = launch(provider, downloads,
            timeout: fetching
                ? const Duration(seconds: 5)
                : const Duration(milliseconds: 100));
        final handle = await first.submit(_task(jobId: 'paid', batchSize: 2));
        final registry = _Registry();
        await GenerationJobTracker(
          nodes: nodeRepo, batchResults: batchRepo, jobsRegistry: registry,
        ).track(handle, canvasId: 'canvas-1', projectId: 'proj-1',
            resultNodeId: _kNode, providerId: 'fake', sourceNodeId: 's', batchSize: 2);
        final error = (registry.last as JobFailed).error;
        expect(error.code, InkErrorCode.remoteResultPending);
        expect((error.cause as InkError).code, cause.code);
        expect(nodeRepo.deleted, isEmpty);
        expect(nodeRepo.patches, isEmpty);
        if (fetching) {
          expect(downloads.attempts,
              disk ? ['good', 'disk'] : ['good', 'bad', 'bad', 'bad']);
          expect(_slot(batchRepo, 0)['status'], 'success');
        } else {
          expect(_slot(batchRepo, 0)['status'], 'generating');
        }
        expect(_slot(batchRepo, 1)['status'], 'generating');
        expect(_slot(batchRepo, 1)['error_code'], isNull);
        first.dispose();
        recoverPaidRow();

        final next = _FakeProvider(providerId: 'fake', pollSequence: const [fresh]);
        final retry = _SelectiveDownloader();
        final second = launch(next, retry);
        await second.init();
        expect(await second.resume().single.$2.done, isA<JobSuccess>());
        expect(next.submissions, 0);
        expect(next.polled, ['fake-paid']);
        expect(retry.attempts, [if (!fetching) 'fresh0', 'fresh1']);
        expect(nodeRepo.patches[_kNode]!.single['image_url'], 'images/paid-0.png');
        expect(repo.rows['paid']!['status'], 'success');
        expect(repo.rows['paid']!['error_code'], isNull);
        for (final slot in batchRepo.rows.values) {
          expect(slot['status'], 'success');
          expect(slot['error_code'], isNull);
        }
      });
    }

    for (final code in [InkErrorCode.contentPolicy, InkErrorCode.invalidParameter]) {
      test('轮询抛出 ${code.wire} 仍终结任务', () async {
        repo.seed('paid');
        await _seedSlots(batchRepo, 'paid', 2);
        final queue = launch(
          _FakeProvider(providerId: 'fake', pollError: ProviderError(code: code),
              pollSequence: const []),
          _SelectiveDownloader(),
        );
        final handle = await queue.submit(_task(jobId: 'paid', batchSize: 2));
        expect((await handle.done as JobFailure).error.code, code);
        expect(repo.rows['paid']!['status'], 'error');
        expect(repo.rows['paid']!['completed_at'], isNotNull);
        expect(_slot(batchRepo, 0)['error_code'], code.wire);
      });
    }

    test('重新轮询拿新链接，跳过已成功的槽位', () async {
      repo.seed('paid');
      await _seedSlots(batchRepo, 'paid', 2);
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: ['first', 'bad']),
        fresh,
      ]);
      final downloads = _SelectiveDownloader();
      final queue = launch(provider, downloads);
      final handle = await queue.submit(_task(jobId: 'paid', batchSize: 2));
      expect(await handle.done, isA<JobSuccess>());
      expect(downloads.attempts, ['first', 'bad', 'fresh1']);
      expect(provider.polled, ['fake-paid', 'fake-paid']);
      expect(provider.submissions, 1);
      expect(nodeRepo.patches[_kNode]!.single['image_url'], 'images/paid-0.png');
    });

    for (final saved in [false, true]) {
      test('全败只取三轮，保留槽位原状态，已有成功记录但文件缺失=$saved', () async {
        repo.seed('paid');
        await _seedSlots(batchRepo, 'paid', 2);
        if (saved) {
          _slot(batchRepo, 0).addAll({
            'status': 'success',
            'output_url': 'images/paid-0.png',
          });
        }
        final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
          JobStatus.success(remoteUrls: ['bad0', 'bad1']),
        ]);
        final downloads = _SelectiveDownloader();
        final queue = launch(provider, downloads);
        final handle = await queue.submit(_task(jobId: 'paid', batchSize: 2));
        final error = (await handle.done as JobFailure).error;
        expect(error.code, InkErrorCode.remoteResultPending);
        expect(error.cause, isA<DownloadError>());
        expect(downloads.attempts, ['bad0', 'bad1', 'bad0', 'bad1', 'bad0', 'bad1']);
        expect(_slot(batchRepo, 0)['status'], saved ? 'success' : 'generating');
        expect(_slot(batchRepo, 1)['status'], 'generating');
        expect(nodeRepo.patches, isEmpty);
      });
    }

    test('批量中途退出，续轮时任务过期，保留已下载图片和节点并报告失败', () async {
      repo.seed('paid');
      await _seedSlots(batchRepo, 'paid', 2);
      final downloads = _SelectiveDownloader();
      final first = launch(
        _FakeProvider(providerId: 'fake', pollSequence: const [
          JobStatus.success(remoteUrls: ['good', 'bad']),
        ]),
        downloads,
      );
      downloads.onSecond = first.dispose;
      final handle = await first.submit(_task(jobId: 'paid', batchSize: 2));
      expect((await handle.done as JobFailure).error.code, InkErrorCode.cancelledOnExit);
      await pumpEventQueue();
      recoverPaidRow();
      expect(nodeRepo.patches, isEmpty);
      final next = launch(_FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.failure(error: ProviderError(code: InkErrorCode.providerInvalidResponse)),
      ]), downloads);
      await next.init();
      final registry = _Registry();
      await GenerationJobTracker(
        nodes: nodeRepo, batchResults: batchRepo, jobsRegistry: registry,
      ).track(next.resume().single.$2, canvasId: 'canvas-1', projectId: 'proj-1',
          resultNodeId: _kNode, providerId: 'fake', sourceNodeId: 's', batchSize: 2);
      expect((registry.last as JobFailed).error.code, InkErrorCode.providerInvalidResponse);
      expect(repo.rows['paid']!['status'], 'error');
      expect(_slot(batchRepo, 0)['status'], 'success');
      expect(_slot(batchRepo, 1)['status'], 'error');
      expect(nodeRepo.deleted, isEmpty);
      expect(fileResolver.resolve(projectId: 'proj-1', canvasId: 'canvas-1',
          relativePath: 'images/paid-0.png').readAsBytesSync(), [1, 2, 3]);
    });

    test('URL 数 < batchSize → 缺失 slot 收敛 error，job 仍 success', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: ['https://fake/0.png']),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jb4');
      await _seedSlots(batchRepo, 'jb4', 3);

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: _SelectiveDownloader(),
      );
      final h = await svc.submit(_task(jobId: 'jb4'));
      final terminal = await h.done;

      expect(terminal, isA<JobSuccess>());
      expect(_slot(batchRepo, 0)['status'], 'success');
      expect(_slot(batchRepo, 1)['status'], 'error');
      expect(_slot(batchRepo, 1)['error_code'], 'provider_invalid_response');
      expect(_slot(batchRepo, 2)['status'], 'error');
      svc.dispose();
    });

    test('取消：已成功 slot 保留，generating slot → cancelled，job 对外 cancelled',
        () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.inProgress(progress: 0.2),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jc1');
      // slot0 模拟先前已成功；slot1/2 仍 generating。
      await _seedSlots(batchRepo, 'jc1', 1, status: 'success');
      await batchRepo.create(
          nodeId: _kNode, jobId: 'jc1', slotIndex: 1, status: 'generating');
      await batchRepo.create(
          nodeId: _kNode, jobId: 'jc1', slotIndex: 2, status: 'generating');

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: _SelectiveDownloader(),
      );
      final h = await svc.submit(_task(jobId: 'jc1'));
      await h.status.firstWhere((s) => s is JobInProgress);
      await svc.cancel('jc1');
      final terminal = await h.done;

      // 对外仍是 cancelled——不得因有成功 slot 补发 success。
      expect(terminal, isA<JobFailure>());
      expect((terminal as JobFailure).error, isA<CancelledError>());
      expect(repo.rows['jc1']!['status'], 'cancelled');
      expect(_slot(batchRepo, 0)['status'], 'success', reason: '已成功 slot 保留');
      expect(_slot(batchRepo, 1)['status'], 'cancelled');
      expect(_slot(batchRepo, 2)['status'], 'cancelled');
      svc.dispose();
    });

    test('init() 保留续轮槽位和成功槽位，回收无 ID 或服务商缺失的孤儿',
        () async {
      final registry = CachingProviderRegistry({
        'fake': () =>
            _FakeProvider(providerId: 'fake', pollSequence: const []),
      });
      for (final provider in ['fake', 'gone']) {
        repo.seed(provider, status: 'submitted');
        repo.candidates.add(ResumableJob(
          jobId: provider,
          providerId: provider,
          remoteTaskId: 'remote-$provider',
          projectId: 'p',
          canvasId: 'c',
          sourceNodeId: 's',
          resultNodeId: provider,
          batchSize: 2,
          isVideo: false,
        ));
        await batchRepo.create(
          nodeId: provider, jobId: provider, slotIndex: 0, status: 'generating',
        );
      }
      repo.seed('jo1', status: 'polling');
      await _seedSlots(batchRepo, 'jo1', 1, status: 'success');
      await batchRepo.create(
          nodeId: _kNode, jobId: 'jo1', slotIndex: 1, status: 'generating');

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
      );
      await svc.init();

      expect(repo.rows['fake']!['status'], 'submitted');
      expect((await batchRepo.findBySlot('fake', 0))?['status'], 'generating');
      expect(repo.rows['gone']!['error_code'], 'cancelled_on_exit');
      expect((await batchRepo.findBySlot('gone', 0))?['status'], 'cancelled');
      expect(repo.rows['jo1']!['status'], 'cancelled');
      expect((await batchRepo.findBySlot(_kNode, 0))?['status'], 'success');
      expect(_slot(batchRepo, 1)['status'], 'cancelled');
      expect(_slot(batchRepo, 1)['error_code'], 'cancelled_on_exit');
      svc.dispose();
    });

    test('batchSize==1 主路径不变：不触碰 slot 表 + 命名仍 {jobId}.png', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: ['https://fake/one.png']),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('j1');

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: _SelectiveDownloader(),
      );
      final h = await svc.submit(_task(jobId: 'j1', batchSize: 1));
      final terminal = await h.done;

      expect(terminal, isA<JobSuccess>());
      expect(batchRepo.rows, isEmpty, reason: '单张不建/不写 slot 行');
      expect(nodeRepo.patches[_kNode]!.first['image_url'], 'images/j1.png');
      final f = File(
        '${tmp.path}/projects/proj-1/canvases/canvas-1/images/j1.png',
      );
      expect(f.existsSync(), isTrue);
      svc.dispose();
    });

    test('inlineBytes 批量：逐张写盘 + slot success + 主图=首张', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: [
        JobStatus.success(
          remoteUrls: const [],
          inlineBytes: [
            Uint8List.fromList(const [1]),
            Uint8List.fromList(const [2]),
          ],
        ),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jbi');
      await _seedSlots(batchRepo, 'jbi', 2);

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
      );
      final h = await svc.submit(_task(jobId: 'jbi', batchSize: 2));
      final terminal = await h.done;

      expect(terminal, isA<JobSuccess>());
      for (var i = 0; i < 2; i++) {
        expect(_slot(batchRepo, i)['status'], 'success');
        expect(_slot(batchRepo, i)['output_url'], 'images/jbi-$i.png');
        final f = File(
          '${tmp.path}/projects/proj-1/canvases/canvas-1/images/jbi-$i.png',
        );
        expect(f.existsSync(), isTrue, reason: 'file $i');
      }
      expect(nodeRepo.patches[_kNode]!.first['image_url'], 'images/jbi-0.png');
      svc.dispose();
    });

    test('provider 直接失败 → slot 收敛 error（错误码=provider 错误）', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.failure(
          error: ProviderError(code: InkErrorCode.providerServer),
        ),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jf1');
      await _seedSlots(batchRepo, 'jf1', 2);

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: _SelectiveDownloader(),
      );
      final h = await svc.submit(_task(jobId: 'jf1', batchSize: 2));
      final terminal = await h.done;

      expect(terminal, isA<JobFailure>());
      expect(repo.rows['jf1']!['status'], 'error');
      for (var i = 0; i < 2; i++) {
        expect(_slot(batchRepo, i)['status'], 'error');
        expect(_slot(batchRepo, i)['error_code'], 'provider_5xx');
      }
      svc.dispose();
    });

    test('零产出：batchSize=3 + success 但两路产物皆空 → job error + 全 slot error',
        () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: []),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jz1');
      await _seedSlots(batchRepo, 'jz1', 3);

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: _SelectiveDownloader(),
      );
      final h = await svc.submit(_task(jobId: 'jz1'));
      final terminal = await h.done;

      expect(terminal, isA<JobFailure>());
      final err = (terminal as JobFailure).error;
      expect(err, isA<ProviderError>());
      expect(err.code, InkErrorCode.providerInvalidResponse);
      expect(repo.rows['jz1']!['status'], 'error');
      for (var i = 0; i < 3; i++) {
        expect(_slot(batchRepo, i)['status'], 'error', reason: 'slot $i');
        expect(
          _slot(batchRepo, i)['error_code'],
          'provider_invalid_response',
          reason: 'slot $i',
        );
      }
      expect(nodeRepo.patches, isEmpty, reason: '零产出不 patch 主图');
      svc.dispose();
    });

    test('batchSize==1 零产出 success → 维持 success（语义④）', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: []),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jz2');

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: _SelectiveDownloader(),
      );
      final h = await svc.submit(_task(jobId: 'jz2', batchSize: 1));
      final terminal = await h.done;

      expect(terminal, isA<JobSuccess>());
      expect(repo.rows['jz2']!['status'], 'success');
      expect(batchRepo.rows, isEmpty);
      svc.dispose();
    });

    test('下载途中退出不更新结果节点、任务行和槽位', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: ['first', 'second']),
      ]);
      repo.seed('paid');
      await _seedSlots(batchRepo, 'paid', 2);
      final downloader = _CancelAfterFirstDownloader();
      final svc = _build(
        registry: CachingProviderRegistry({'fake': () => provider}),
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: downloader,
      );
      downloader.afterFirst = () async => svc.dispose();
      final handle = await svc.submit(_task(jobId: 'paid', batchSize: 2));
      final terminal = await handle.done;
      expect((terminal as JobFailure).error.code, InkErrorCode.cancelledOnExit);
      await pumpEventQueue();
      expect(downloader.calls, 1);
      expect(repo.rows['paid']!['status'], 'submitted');
      expect(nodeRepo.patches, isEmpty);
      expect(batchRepo.rows.values.map((r) => r['status']), everyElement('generating'));
    });

    test('循环中取消：第 1 张后 cancel → 剩余 slot cancelled、已成功保留、job cancelled',
        () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.success(remoteUrls: [
          'https://fake/0.png',
          'https://fake/1.png',
          'https://fake/2.png',
        ]),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jcl');
      await _seedSlots(batchRepo, 'jcl', 3);
      final downloader = _CancelAfterFirstDownloader();

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: downloader,
      );
      downloader.afterFirst = () => svc.cancel('jcl');
      final h = await svc.submit(_task(jobId: 'jcl'));
      final terminal = await h.done;

      expect(terminal, isA<JobFailure>());
      expect((terminal as JobFailure).error, isA<CancelledError>());
      expect(repo.rows['jcl']!['status'], 'cancelled');
      expect(_slot(batchRepo, 0)['status'], 'success', reason: '已成功 slot 保留');
      expect(_slot(batchRepo, 1)['status'], 'cancelled');
      expect(_slot(batchRepo, 2)['status'], 'cancelled');
      expect(downloader.calls, 1, reason: '取消后不再下载剩余张');
      svc.dispose();
    });

    test('非取消语境的 rows==0 二次失败 → slot 收敛 error 而非 cancelled', () async {
      // job 行已先落终态（fromStatuses 不命中 → 0 行），但并无用户取消——
      // slot 必须收敛 error，不得从 rows==0 反推成 cancel 赢。
      final provider = _FakeProvider(providerId: 'fake', pollSequence: const [
        JobStatus.failure(
          error: ProviderError(code: InkErrorCode.providerServer),
        ),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jr0', status: 'error');
      await _seedSlots(batchRepo, 'jr0', 2);

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: _SelectiveDownloader(),
      );
      final h = await svc.submit(_task(jobId: 'jr0', batchSize: 2));
      final terminal = await h.done;

      expect(terminal, isA<JobFailure>());
      expect((terminal as JobFailure).error, isA<ProviderError>());
      for (var i = 0; i < 2; i++) {
        expect(_slot(batchRepo, i)['status'], 'error', reason: 'slot $i');
        expect(_slot(batchRepo, i)['error_code'], 'provider_5xx',
            reason: 'slot $i');
      }
      svc.dispose();
    });

    test('inline 与 remote 并存（批量）→ 只按 inline 落，remote 不下载、无双写', () async {
      final provider = _FakeProvider(providerId: 'fake', pollSequence: [
        JobStatus.success(
          remoteUrls: const ['https://fake/r0.png', 'https://fake/r1.png'],
          inlineBytes: [
            Uint8List.fromList(const [7]),
            Uint8List.fromList(const [8]),
          ],
        ),
      ]);
      final registry = CachingProviderRegistry({'fake': () => provider});
      repo.seed('jm1');
      await _seedSlots(batchRepo, 'jm1', 2);
      final downloader = _SelectiveDownloader();

      final svc = _build(
        registry: registry,
        repo: repo,
        nodeRepo: nodeRepo,
        fileResolver: fileResolver,
        batchRepo: batchRepo,
        downloader: downloader,
      );
      final h = await svc.submit(_task(jobId: 'jm1', batchSize: 2));
      final terminal = await h.done;

      expect(terminal, isA<JobSuccess>());
      expect(downloader.succeeded, isEmpty, reason: 'inline 优先，remote 跳过');
      for (var i = 0; i < 2; i++) {
        expect(_slot(batchRepo, i)['status'], 'success', reason: 'slot $i');
        expect(_slot(batchRepo, i)['output_url'], 'images/jm1-$i.png');
        final f = File(
          '${tmp.path}/projects/proj-1/canvases/canvas-1/images/jm1-$i.png',
        );
        expect(f.readAsBytesSync(), [7 + i], reason: '文件内容来自 inline，未被覆盖');
      }
      expect(nodeRepo.patches[_kNode], hasLength(1), reason: '主图只 patch 一次');
      expect(nodeRepo.patches[_kNode]!.first['image_url'], 'images/jm1-0.png');
      svc.dispose();
    });
  });
}
