import '../../core/constants/job_statuses.dart';
import '../../core/db/columns.dart';
import '../../core/errors/ink_error.dart';
import '../../core/interfaces/batch_result_repository.dart';
import '../../core/interfaces/job_queue_service.dart';
import '../../core/interfaces/node_repository.dart';
import '../../core/logging/logger_service.dart';
import '../../core/models/job_status.dart';
import 'models/job_state.dart';
import 'providers/jobs_registry.dart';

/// 新提交和续轮共用同一条任务卡片、通知和结果清理路径。
class GenerationJobTracker {
  GenerationJobTracker({
    required this.nodes,
    required this.batchResults,
    required this.jobsRegistry,
    this.logger,
  });

  final NodeRepository nodes;
  final BatchResultRepository batchResults;
  final JobsRegistry jobsRegistry;
  final LoggerService? logger;
  static const _logModule = 'generation.controller';

  Future<void> track(
    JobHandle handle, {
    required String canvasId,
    required String? projectId,
    required String resultNodeId,
    required String providerId,
    required String sourceNodeId,
    required int batchSize,
  }) async {
    jobsRegistry.upsert(
      JobState.queued(
        jobId: handle.jobId,
        providerId: providerId,
        canvasId: canvasId,
        projectId: projectId,
        sourceNodeId: sourceNodeId,
        resultNodeId: resultNodeId,
      ),
    );
    final sub = handle.status.listen((s) {
      if (s is JobInProgress) {
        jobsRegistry.upsert(
          JobState.running(
            jobId: handle.jobId,
            providerId: providerId,
            canvasId: canvasId,
            projectId: projectId,
            sourceNodeId: sourceNodeId,
            resultNodeId: resultNodeId,
            progress: s.progress,
          ),
        );
      }
    });
    try {
      final status = await handle.done;
      if (status is JobSuccess) {
        final path = await _readArtifactPath(resultNodeId);
        jobsRegistry.upsert(
          JobState.succeeded(
            jobId: handle.jobId,
            providerId: providerId,
            canvasId: canvasId,
            projectId: projectId,
            sourceNodeId: sourceNodeId,
            resultNodeId: resultNodeId,
            artifactPath: path,
          ),
        );
      } else if (status is JobFailure) {
        // 队列已释放，保留现场交给下次启动。
        if (status.error.code == InkErrorCode.cancelledOnExit) return;
        if (status.error is CancelledError) {
          // 取消保留语义：批量下已有 success slot 的结果节点不软删。
          final keep = batchSize > 1 && await _hasSuccessSlot(resultNodeId);
          if (!keep) {
            await nodes.softDelete(resultNodeId);
          }
          jobsRegistry.upsert(
            JobState.cancelled(
              jobId: handle.jobId,
              providerId: providerId,
              canvasId: canvasId,
              projectId: projectId,
              sourceNodeId: sourceNodeId,
              resultNodeId: resultNodeId,
            ),
          );
        } else {
          await nodes.softDelete(resultNodeId);
          logger?.error(
            _logModule,
            'job failed',
            extra: {
              'job_id': handle.jobId,
              'provider_id': providerId,
              'error_code': status.error.code.wire,
            },
            cause: status.error,
          );
          jobsRegistry.upsert(
            JobState.failed(
              jobId: handle.jobId,
              providerId: providerId,
              canvasId: canvasId,
              projectId: projectId,
              sourceNodeId: sourceNodeId,
              resultNodeId: resultNodeId,
              error: status.error,
            ),
          );
        }
      }
    } catch (e, st) {
      logger?.error(
        _logModule,
        'job tracking crashed',
        extra: {'job_id': handle.jobId, 'provider_id': providerId},
        cause: e,
        stackTrace: st,
      );
      // 关池时不再重试写库，空壳由下次启动回收。
      jobsRegistry.upsert(
        JobState.failed(
          jobId: handle.jobId,
          providerId: providerId,
          canvasId: canvasId,
          projectId: projectId,
          sourceNodeId: sourceNodeId,
          resultNodeId: resultNodeId,
          error: UnknownError(cause: e, stackTrace: st),
        ),
      );
    } finally {
      await sub.cancel();
    }
  }

  /// 读 result 节点落盘后的相对路径（image_url / video_url）。
  Future<String> _readArtifactPath(String resultNodeId) async {
    final row = await nodes.findById(resultNodeId);
    final tc = row?[NodeCol.typeConfig];
    if (tc is! Map) return '';
    return (tc['image_url'] ?? tc['video_url'] ?? '').toString();
  }

  /// 取消收敛时判定 result 节点下是否已有 success slot。
  /// 查询失败按「有」处理——宁保留节点，也不误删用户已见的成功产物。
  Future<bool> _hasSuccessSlot(String resultNodeId) async {
    try {
      final slots = await batchResults.listByNode(resultNodeId);
      return slots.any((r) => r[BatchResultCol.status] == SlotStatuses.success);
    } on InkError catch (e) {
      logger?.warn(
        _logModule,
        'batch slot lookup failed; keeping result node (swallowed)',
        extra: {'result_node_id': resultNodeId, 'reason': e.toString()},
      );
      return true;
    }
  }
}
