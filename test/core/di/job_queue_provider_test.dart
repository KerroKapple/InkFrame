import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/core/di/job_queue.dart';
import 'package:inkframe/core/di/logger.dart';
import 'package:inkframe/core/di/providers.dart';
import 'package:inkframe/core/di/repositories.dart';
import 'package:inkframe/core/di/secure_storage.dart';
import 'package:inkframe/core/di/thumbnail.dart';
import 'package:inkframe/core/di/video_download.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/interfaces/file_resolver_service.dart';
import 'package:inkframe/core/interfaces/job_repository.dart';
import 'package:inkframe/core/interfaces/node_repository.dart';
import 'package:inkframe/core/interfaces/secure_storage_service.dart';
import 'package:inkframe/core/interfaces/video_download_service.dart';
import 'package:inkframe/core/models/job_status.dart';
import 'package:inkframe/core/paths/app_paths.dart';
import 'package:inkframe/features/generation/models/job_state.dart';
import 'package:inkframe/features/generation/providers/jobs_registry.dart';
import 'package:inkframe/features/generation/providers/resume_remote_jobs.dart';
import 'package:inkframe/providers/provider_registry.dart';
import 'package:inkframe/services/file_resolver_service.dart';
import 'package:inkframe/services/job_queue_service.dart';

import '../../_harness/fake_batch_result.dart';
import '../../_harness/fake_providers.dart';
import '../../helpers/recording_logger.dart';

class _NoopSecure implements SecureStorageService {
  @override
  Future<void> store(String k, String v) async {}
  @override
  Future<String?> retrieve(String k) async => null;
  @override
  Future<void> delete(String k) async {}
  @override
  Future<bool> exists(String k) async => false;
}

/// 记录启动回收与续轮状态，意外调用直接报错。
class _FakeJobRepo implements JobRepository {
  final List<({List<String> from, String to})> bulkCalls =
      <({List<String> from, String to})>[];

  final candidates = <ResumableJob>[];
  final statuses = <String, String>{};

  @override
  Future<int> transitionStatus({
    required String id,
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const {},
  }) async {
    statuses[id] = toStatus;
    return 1;
  }

  @override
  Future<List<ResumableJob>> listResumable() async => candidates;

  @override
  Future<int> bulkTransition({
    List<String> excludeJobIds = const [],
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  }) async {
    bulkCalls.add((from: fromStatuses, to: toStatus));
    return 1; // 模拟清理了 1 个孤儿
  }

  // init() 的 housekeeping 路径（ME-32）也会触达——no-op 即可。
  @override
  Future<int> purgeExpired({required Duration retention}) async => 0;

  @override
  Future<int> purgePerCanvasCap({required int cap}) async => 0;

  @override
  dynamic noSuchMethod(Invocation i) =>
      throw UnimplementedError(i.memberName.toString());
}

class _FakeNodeRepo implements NodeRepository {
  int convergeCalls = 0;
  final deleted = <String>[];
  final configs = <String, Map<String, Object?>>{};

  @override
  Future<int> softDelete(String id) async {
    deleted.add(id);
    return 1;
  }

  @override
  Future<int> patchTypeConfig(String id, Map<String, Object?> patch) async {
    configs.putIfAbsent(id, () => {}).addAll(patch);
    return 1;
  }

  @override
  Future<Map<String, Object?>?> findById(String id) async =>
      {'type_config': configs[id]};

  // LB-14：init() 应在孤儿回收后调用一次空 result 壳收敛。
  @override
  Future<int> softDeleteEmptyOrphanResults() async {
    convergeCalls += 1;
    return 0;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _FakeResolver implements FileResolverService {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Downloader implements VideoDownloadService {
  @override
  Future<File> download({required String url, required File destination}) async {
    await destination.parent.create(recursive: true);
    return destination.writeAsBytes([1, 2, 3]);
  }
}

void main() {
  test('启动和重建各续轮一次，视频落盘、失败和退出共用任务跟踪', () async {
    final tmp = await Directory.systemTemp.createTemp('resume_');
    addTearDown(() => tmp.delete(recursive: true));
    final jobs = _FakeJobRepo();
    final nodes = _FakeNodeRepo();
    final gate = Completer<JobStatus>();
    var firstPoll = true;
    var waitingPolls = 0;
    final restarted = Completer<void>();
    final provider = FakeProvider(
      capabilities: fakeVideoCapabilities().copyWith(pollInterval: Duration.zero),
      onPoll: (id) async {
        if (firstPoll) {
          firstPoll = false;
          return const JobStatus.inProgress(progress: 0.5);
        }
        if (id == 'paid-ok') return const JobStatus.success(remoteUrls: ['video']);
        if (id == 'paid-fail') return const JobStatus.failure(error: LocalIOError());
        if (id == 'paid-waiting' && ++waitingPolls == 2) restarted.complete();
        return gate.future;
      },
    );
    ResumableJob job(String id) => ResumableJob(
      jobId: id,
      providerId: 'fake-video',
      projectId: 'p',
      canvasId: 'c',
      sourceNodeId: 's',
      resultNodeId: 'r-$id',
      remoteTaskId: 'paid-$id',
      isVideo: true,
      batchSize: 1,
    );
    jobs.candidates.addAll([job('ok'), job('fail'), job('waiting'), job('old')]);
    final container = ProviderContainer(overrides: [
      providerRegistryProvider.overrideWithValue(
        CachingProviderRegistry({'fake-video': () => provider}),
      ),
      jobRepositoryProvider.overrideWith((ref) async => jobs),
      nodeRepositoryProvider.overrideWith((ref) async => nodes),
      batchResultRepositoryProvider.overrideWith((ref) async => FakeBatchResultRepo()),
      fileResolverServiceProvider.overrideWithValue(
        DefaultFileResolverService(DefaultAppPaths.forRoot(tmp)),
      ),
      videoDownloadServiceProvider.overrideWithValue(_Downloader()),
      thumbnailServiceProvider.overrideWithValue(null),
      loggerProvider.overrideWithValue(RecordingLogger()),
    ]);
    addTearDown(container.dispose);
    var sawProgress = false;
    final settled = Completer<void>();
    container.listen(jobsRegistryProvider, (_, states) {
      if (states.isNotEmpty && states.first.progressValue == 0.5) sawProgress = true;
      if (!settled.isCompleted && states.where((s) => s.isTerminal).length == 2) {
        settled.complete();
      }
    });
    container.listen(resumeRemoteJobsProvider, (_, _) {});
    await container.read(resumeRemoteJobsProvider.future);
    await settled.future.timeout(const Duration(seconds: 5));
    final states = container.read(jobsRegistryProvider);
    expect(sawProgress, isTrue);
    final success = states.first as JobSucceeded;
    expect(success.artifactPath, 'videos/ok.mp4');
    expect(success.projectId, 'p');
    expect(states[1], isA<JobFailed>());
    expect(nodes.deleted, ['r-fail']);
    expect(await File('${tmp.path}/projects/p/canvases/c/videos/ok.mp4').readAsBytes(),
        [1, 2, 3]);
    container.invalidate(resumeRemoteJobsProvider);
    await container.read(resumeRemoteJobsProvider.future);
    expect(provider.polledIds, ['paid-ok', 'paid-ok', 'paid-fail', 'paid-waiting']);
    expect(container.read(jobsRegistryProvider).last.jobId, 'old');
    jobs.candidates
      ..clear()
      ..add(job('waiting'));
    // 模拟还原后的仓储重建，不主动读取队列或触发器。
    container.invalidate(jobRepositoryProvider);
    await restarted.future.timeout(const Duration(seconds: 5));
    expect(provider.polledIds, [
      'paid-ok', 'paid-ok', 'paid-fail', 'paid-waiting', 'paid-waiting',
    ]);
    expect(container.read(jobsRegistryProvider).where((s) => s.isActive).single.jobId,
        'waiting');
    expect(provider.submitCallCount, 0);
    expect(jobs.bulkCalls, hasLength(2));
    (await container.read(jobQueueServiceProvider.future)).dispose();
    gate.complete(const JobStatus.failure(error: LocalIOError()));
    await Future<void>.delayed(Duration.zero);
    expect(nodes.deleted, ['r-fail']);
    expect(jobs.statuses, {'ok': 'success', 'fail': 'error'});
  });

  test('jobQueueServiceProvider 注入 repo 且解析时跑 init() 清理孤儿', () async {
    final fakeRepo = _FakeJobRepo();
    final fakeNode = _FakeNodeRepo();
    final fakeBatch = FakeBatchResultRepo();
    await fakeBatch.create(
      nodeId: 'n1',
      jobId: 'j1',
      slotIndex: 0,
      status: 'generating',
    );
    final container = ProviderContainer(
      overrides: <Override>[
        secureStorageServiceProvider.overrideWithValue(_NoopSecure()),
        jobRepositoryProvider.overrideWith((ref) async => fakeRepo),
        nodeRepositoryProvider.overrideWith((ref) async => fakeNode),
        batchResultRepositoryProvider.overrideWith((ref) async => fakeBatch),
        fileResolverServiceProvider.overrideWithValue(_FakeResolver()),
        thumbnailServiceProvider.overrideWithValue(null),
        loggerProvider.overrideWithValue(RecordingLogger()),
      ],
    );
    addTearDown(container.dispose);

    final service = await container.read(jobQueueServiceProvider.future);
    expect(service, isA<InMemoryJobQueueService>());
    // init() 应批量把 pending/submitted/polling 孤儿转 cancelled —— 证明 repo 已被真正注入。
    expect(fakeRepo.bulkCalls, hasLength(1));
    expect(fakeRepo.bulkCalls.single.to, 'cancelled');
    expect(
      fakeRepo.bulkCalls.single.from,
      containsAll(<String>['pending', 'submitted', 'polling']),
    );
    // 孤儿 slot 同步收敛 —— 证明 batch repo 已被真正注入。
    final slot = fakeBatch.rows.values.single;
    expect(slot['status'], 'cancelled');
    expect(slot['error_code'], 'cancelled_on_exit');
    // LB-14：init() 全链路应调用一次空 result 壳收敛 —— 证明 nodeRepo 已穿到
    // JobStatePersister.init()。
    expect(fakeNode.convergeCalls, 1);
  });
}
