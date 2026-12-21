import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/job_queue.dart';
import '../../../core/di/logger.dart';
import '../../../core/di/repositories.dart';
import '../generation_job_tracker.dart';
import 'jobs_registry.dart';

/// 跟随队列重建。只等入队，轮询和落盘在后台继续。
final resumeRemoteJobsProvider = FutureProvider<void>((ref) async {
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final queue = await ref.watch(jobQueueServiceProvider.future);
  if (disposed) return;

  final registry = ref.read(jobsRegistryProvider.notifier);
  registry.attachQueue(queue);
  // 队列初始化已等过这两个仓储。
  final tracker = GenerationJobTracker(
    nodes: ref.read(nodeRepositoryProvider).requireValue,
    batchResults: ref.read(batchResultRepositoryProvider).requireValue,
    jobsRegistry: registry,
    logger: ref.read(loggerProvider),
  );
  for (final (job, handle) in queue.resume()) {
    unawaited(tracker.track(
      handle,
      canvasId: job.canvasId,
      projectId: job.projectId,
      resultNodeId: job.resultNodeId,
      providerId: job.providerId,
      sourceNodeId: job.sourceNodeId,
      batchSize: job.batchSize,
    ));
  }
}, name: 'resumeRemoteJobsProvider');
