/// JobQueueService：提交生成任务、调度并发、暴露状态流（PRD §10.7）。
///
/// 实现需保证：
/// - 全局并发上限（来自性能档位 maxConcurrentJobs）
/// - per-provider 并发上限（来自 ProviderCapabilities.maxConcurrentJobs）
/// - 同步 / 异步 Provider 上层无差别消费（按 ADR-0004）
library;

import '../models/generation_task.dart';
import '../models/job_status.dart';
import 'job_repository.dart';

typedef ResumedJob = (ResumableJob, JobHandle);

/// 提交后的任务句柄——拿到即可订阅状态流或等待终态。
abstract class JobHandle {
  /// 业务侧 jobId（与 GenerationTask.jobId 一致）。
  String get jobId;

  /// 状态推送：inProgress(0..1) → success / failure 后流关闭。
  ///
  /// 每次访问返回一条新流：订阅时先重放最近一次状态（last-value cache），
  /// 再接收后续推送；终态后订阅也能收到终态并立即 done。
  Stream<JobStatus> get status;

  /// 终态 Future——success / failure 任一返回，cancelled 也归 failure。
  Future<JobStatus> get done;
}

abstract class JobQueueService {
  /// 此刻退出后无法恢复的活动任务数。
  int get lostOnExitCount;

  /// 提交前回收孤儿，保留可续轮的远端任务。
  Future<void> init();

  /// 将启动时保留的任务入队并交给跟踪器。每个队列只交接一次。
  List<ResumedJob> resume();

  /// 提交生成任务，立即返回 JobHandle。
  ///
  /// 真实 Provider 调用、轮询、状态推进在后台异步执行。
  /// 同 jobId 重复 submit 抛 [StateError]。
  ///
  /// **前置条件**：调用方需先在 jobs 表创建 status 为 pending 的行（PRD §10.3）。
  Future<JobHandle> submit(GenerationTask task);

  /// 取消任务。pending 直接踢出队列；running 调 Provider.cancel（若支持）。
  ///
  /// 不存在的 jobId 静默 no-op（idempotent）。
  Future<void> cancel(String jobId);

  /// 释放所有内部资源（关 stream、停调度器）。
  void dispose();
}
