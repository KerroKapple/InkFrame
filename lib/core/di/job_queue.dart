import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../interfaces/job_queue_service.dart';
import '../../services/job_queue_service.dart';
import 'file_resolver.dart';
import 'logger.dart';
import 'providers.dart';
import 'repositories.dart';
import 'thumbnail.dart';
import 'video_download.dart';

/// app-scoped 单例：JobQueueService 横跨所有项目和画布（PRD §10.7）。
///
/// 仓储随迁移池重建。先筛选续轮任务并回收孤儿，再开放提交。
final jobQueueServiceProvider = FutureProvider<JobQueueService>((ref) async {
  final registry = ref.watch(providerRegistryProvider);
  final downloader = ref.watch(videoDownloadServiceProvider);
  final thumbnail = ref.watch(thumbnailServiceProvider);
  final repo = await ref.watch(jobRepositoryProvider.future);
  final nodeRepo = await ref.watch(nodeRepositoryProvider.future);
  final batchResults = await ref.watch(batchResultRepositoryProvider.future);
  final fileResolver = ref.watch(fileResolverServiceProvider);
  final service = InMemoryJobQueueService(
    registry: registry,
    repo: repo,
    fileResolver: fileResolver,
    nodeRepo: nodeRepo,
    batchResultRepo: batchResults,
    videoDownloader: downloader,
    thumbnailService: thumbnail,
    logger: ref.watch(loggerProvider),
  );
  ref.onDispose(service.dispose);
  await service.init();
  return service;
});

/// 退出时不拉起队列，也不等待初始化。
int countJobsLostOnExit(ProviderContainer container) {
  if (!container.exists(jobQueueServiceProvider)) return 0;
  final queue = container.read(jobQueueServiceProvider).valueOrNull;
  return queue?.lostOnExitCount ?? 0;
}
