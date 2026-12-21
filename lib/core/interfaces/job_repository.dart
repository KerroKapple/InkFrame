// 旧的 findById / listByStatus / listByCanvas 没有生产调用方，已退役。
// 只为启动续轮读取在世任务；全库孤儿回收仍走批量更新。
// 调用点由 test/quality/job_repository_reachability_test.dart 守护。
abstract class JobRepository {
  /// 续轮候选，调用方还需确认 Provider 可轮询。
  Future<List<ResumableJob>> listResumable();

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
    DateTime? timeoutAt,
  });

  Future<int> update(String id, Map<String, Object?> patch);

  /// 原子状态跃迁：仅当 current status 在 from 集合内时更新。返回受影响行数（0/1）。
  Future<int> transitionStatus({
    required String id,
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  });

  /// 启动回收按状态批量更新，跳过 [excludeJobIds] 中的续轮任务。
  Future<int> bulkTransition({
    List<String> excludeJobIds = const [],
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  });

  /// 按 PRD §21 retention：清 30 天前终态 job，排除孤儿 result 依赖。
  Future<int> purgeExpired({required Duration retention});

  /// 按 canvas 限额 500——只清终态行（在途 job 不占槽位也不被删），
  /// 排除孤儿 result 依赖。
  Future<int> purgePerCanvasCap({required int cap});

  Future<int> hardDelete(String id);
}

final class ResumableJob {
  const ResumableJob({
    required this.jobId,
    required this.providerId,
    required this.remoteTaskId,
    required this.projectId,
    required this.canvasId,
    required this.sourceNodeId,
    required this.resultNodeId,
    required this.batchSize,
    required this.isVideo,
    this.seed,
  });

  final String jobId;
  final String providerId;
  final String remoteTaskId;
  final String projectId;
  final String canvasId;
  final String sourceNodeId;
  final String resultNodeId;
  final int batchSize;
  final bool isVideo;
  final int? seed;
}
