// JobMediaPersister 实现（LB-03 从 JobQueue 抽出）：inlineBytes / remoteUrls 落盘
// + 批量 slot 收敛。任一媒体依赖注入即用 [JobMediaPersisterImpl]（各方法按自身
// 依赖独立守卫跳过，保持拆分前的 per-dep 独立性）；全部未注入（纯内存）时用
// [NullJobMediaPersister]（null-object，全 no-op），编排器对 _media 恒非空、不判空。
import 'dart:io';

import '../../core/constants/job_statuses.dart';
import '../../core/db/columns.dart';
import '../../core/errors/ink_error.dart';
import '../../core/interfaces/batch_result_repository.dart';
import '../../core/interfaces/file_resolver_service.dart';
import '../../core/interfaces/job_media_persister.dart';
import '../../core/interfaces/node_repository.dart';
import '../../core/interfaces/thumbnail_service.dart';
import '../../core/interfaces/video_download_service.dart';
import '../../core/logging/logger_service.dart';
import '../../core/media/png_dimensions.dart';
import '../../core/models/generation_task.dart';
import '../../core/models/provider_capabilities.dart';
import 'job_queue_util.dart';

/// 真实落盘器。所有媒体依赖均可空——每个方法只守卫自己实际用到的依赖：
///   - persistInlineBytes：fileResolver + nodeRepo
///   - persistRemoteUrls：fileResolver + nodeRepo + downloader
///   - convergeSlots / convergeSlotsAfterTerminal / _persistBatch：batchResults
/// 缺失即该路 no-op（返回 null / 直接 return），与拆分前逐依赖跳过语义逐字节一致。
class JobMediaPersisterImpl implements JobMediaPersister {
  JobMediaPersisterImpl({
    FileResolverService? fileResolver,
    NodeRepository? nodeRepo,
    BatchResultRepository? batchResults,
    VideoDownloadService? downloader,
    ThumbnailService? thumbnail,
    LoggerService? logger,
  })  : _fileResolver = fileResolver,
        _nodeRepo = nodeRepo,
        _batchResults = batchResults,
        _downloader = downloader,
        _thumbnail = thumbnail,
        _logger = logger;

  final FileResolverService? _fileResolver;
  final NodeRepository? _nodeRepo;
  final BatchResultRepository? _batchResults;
  final VideoDownloadService? _downloader;
  final ThumbnailService? _thumbnail;
  final LoggerService? _logger;

  // ---- slot 收敛 ----------------------------------------------------------

  @override
  Future<void> convergeSlotsAfterTerminal(
    GenerationTask task,
    int? rows,
    CancelSignal running,
    InkError error,
  ) {
    if (task.batchSize <= 1 || running.suspended) return Future.value();
    // 取消语境由 [lostToCancel]（running.cancelled + 竞态裁决）显式判定，
    // 绝不单凭 affectedRows==0 反推——二次失败写库同样是 0 行，但对外终态
    // 仍是原错误，slot 必须收敛 error。
    final cancelWon = lostToCancel(rows: rows, cancelled: running.cancelled);
    return convergeSlots(
      task.jobId,
      toStatus: cancelWon ? SlotStatuses.cancelled : SlotStatuses.error,
      errorCode:
          cancelWon ? InkErrorCode.cancelledByUser.wire : error.code.wire,
    );
  }

  @override
  Future<void> convergeSlots(
    String jobId, {
    required String toStatus,
    String? errorCode,
  }) async {
    // 终态 slot 收敛统一入口：绝不抛出。收敛链上的抛出会跳过 emit、
    // 让 handle 永挂——失败仅记日志，init() 的孤儿 slot 回收兜底。
    final repo = _batchResults;
    if (repo == null) return;
    try {
      await repo.finalizePendingByJob(
        jobId,
        toStatus: toStatus,
        errorCode: errorCode,
      );
    } on InkError catch (e) {
      _logger?.warn(
          kJobQueueLogModule, 'slot convergence failed (swallowed)', extra: {
        'job_id': jobId,
        'to_status': toStatus,
        'error_code': e.code.wire,
      });
    }
  }

  /// XM-2：成功 slot 顺带落图片元数据。[size] 解析不出（非 PNG / 头部残缺）
  /// 或 [seed] 为空时**省略该键**，让列停在 NULL——写 0 会被下游当成真实尺寸。
  Map<String, Object?> _slotSuccessPatch(
    String relPath, {
    PngSize? size,
    int? seed,
  }) =>
      <String, Object?>{
        BatchResultCol.status: SlotStatuses.success,
        BatchResultCol.outputUrl: relPath,
        BatchResultCol.errorCode: null,
        BatchResultCol.errorMessage: null,
        if (size != null) BatchResultCol.width: size.width,
        if (size != null) BatchResultCol.height: size.height,
        BatchResultCol.seed: ?seed,
        BatchResultCol.completedAt: DateTime.now().toUtc().toIso8601String(),
      };

  /// XM-2：图片主图的 type_config 元数据补丁（与 XM-1 视频侧同键同语义）。
  /// 拿不到就不写键——patchTypeConfig 是合并语义，省略即保持原样。
  Map<String, Object?> _imageMetaPatch(PngSize? size, int? seed) =>
      <String, Object?>{
        if (size != null) 'width': size.width,
        if (size != null) 'height': size.height,
        'seed': ?seed,
      };

  /// 回读已落盘文件的开头若干字节解析 PNG 尺寸（远端下载路径拿不到 bytes）。
  /// 只读 [kPngHeaderProbeBytes] 字节，不把整张图读进内存；任何 IO 失败都吞掉
  /// ——元数据是锦上添花，绝不能让它把一次成功的生成拖成失败。
  Future<PngSize?> _probePngHeader(File file, String jobId) async {
    try {
      final head = <int>[];
      await for (final chunk in file.openRead(0, kPngHeaderProbeBytes)) {
        head.addAll(chunk);
      }
      return pngDimensions(head);
    } on FileSystemException catch (e) {
      _logger?.warn(kJobQueueLogModule, 'png header probe failed (swallowed)',
          extra: {'job_id': jobId, 'message': e.message});
      return null;
    }
  }

  Map<String, Object?> _slotErrorPatch(InkError error) => <String, Object?>{
        BatchResultCol.status: SlotStatuses.error,
        BatchResultCol.errorCode: error.code.wire,
        BatchResultCol.errorMessage: truncate(error.toString(), 2000),
        BatchResultCol.completedAt: DateTime.now().toUtc().toIso8601String(),
      };

  // ---- inlineBytes 落盘 ----------------------------------------------------

  /// b3：把同步 Provider 返回的 inline bytes 写到 canvas/images/，
  /// 更新 node.type_config.image_url。
  ///
  /// 依赖（fileResolver/nodeRepo）未注入 = 单测/纯内存模式：跳过落盘（返回 null）。
  /// 依赖已注入但关键 ID 缺失 = 生产故障：返回 LocalIOError（转 failure，不静默丢产物）。
  @override
  Future<InkError?> persistInlineBytes(
    GenerationTask task,
    List<dynamic> bytesList,
    CancelSignal running,
  ) async {
    final projectId = task.projectId;
    final canvasId = task.canvasId;
    final resultNodeId = task.resultNodeId;
    final fileResolver = _fileResolver;
    final nodeRepo = _nodeRepo;
    // 依赖未注入 = 纯内存/单测模式：跳过落盘（非故障）。
    if (fileResolver == null || nodeRepo == null) {
      return null;
    }
    // 依赖已注入但关键 ID 缺失 = 生产故障：必须失败，绝不静默丢产物当成功。
    if (projectId == null || canvasId == null || resultNodeId == null) {
      return LocalIOError(
        extra: <String, Object?>{
          'job_id': task.jobId,
          'reason': 'missing_result_ids',
        },
      );
    }
    // 批量：逐张写盘 + 逐 slot 落终态（部分成功语义）。
    if (task.batchSize > 1) {
      return _persistBatch(
        task,
        running,
        projectId: projectId,
        canvasId: canvasId,
        resultNodeId: resultNodeId,
        fileResolver: fileResolver,
        nodeRepo: nodeRepo,
        count: bytesList.length,
        write: (i, file) async {
          await file.parent.create(recursive: true);
          final bytes = bytesList[i] as List<int>;
          await file.writeAsBytes(bytes);
          return pngDimensions(bytes);
        },
      );
    }
    try {
      final relativePaths = <String>[];
      PngSize? firstSize;
      for (var i = 0; i < bytesList.length; i++) {
        final bytes = bytesList[i] as List<int>;
        final relPath = 'images/${task.jobId}-$i.png';
        final file = fileResolver.resolve(
          projectId: projectId,
          canvasId: canvasId,
          relativePath: relPath,
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes);
        // XM-2：bytes 就在手上，解析尺寸零额外 IO。只需首张——主图口径。
        if (i == 0) firstSize = pngDimensions(bytes);
        relativePaths.add(relPath);
      }
      // 多张时只取首张做主图（PRD §4.4：image_url 单值；批量在 batch_results 表）。
      if (running.suspended) return null;
      await nodeRepo.patchTypeConfig(resultNodeId, {
        'image_url': relativePaths.first,
        ..._imageMetaPatch(firstSize, task.seed),
      });
      return null;
    } on FileSystemException catch (e) {
      return LocalIOError(
        cause: e,
        extra: {
          'job_id': task.jobId,
          'reason': 'write_inline_bytes_failed',
          'message': e.message,
        },
      );
    } on PathSecurityError catch (e) {
      return LocalIOError(
        cause: e,
        extra: {
          'job_id': task.jobId,
          'reason': 'unsafe_path',
        },
      );
    }
  }

  // ---- remoteUrls 下载落盘 -------------------------------------------------

  /// T5-S3：把 Provider 返回的 remoteUrls 下载到本地，
  /// 并更新 node.type_config 里 video_url / image_url（可选 thumbnail_url）。
  ///
  /// 失败映射：
  ///   - [VideoDownloadError] → [DownloadError]（可重试，extra 带 http_status / url）
  ///   - [FileSystemException] → [LocalIOError]
  ///   - [PathSecurityError]   → [LocalIOError]
  ///
  /// 依赖未注入 = 单测/纯内存模式：跳过下载落盘（返回 null）。
  /// 依赖已注入但关键 ID 缺失 = 生产故障：返回 LocalIOError（转 failure）。
  /// batch_size=1 只取 remoteUrls.first；batchSize>1 走批量分支（逐 slot 落终态）。
  @override
  Future<InkError?> persistRemoteUrls(
    GenerationTask task,
    List<String> remoteUrls,
    CancelSignal running,
  ) async {
    final projectId = task.projectId;
    final canvasId = task.canvasId;
    final resultNodeId = task.resultNodeId;
    final fileResolver = _fileResolver;
    final nodeRepo = _nodeRepo;
    final downloader = _downloader;
    // 依赖未注入 = 纯内存/单测模式：跳过下载落盘（非故障）。
    if (fileResolver == null || nodeRepo == null || downloader == null) {
      return null;
    }
    // 依赖已注入但关键 ID 缺失 = 生产故障：失败，不静默丢产物。
    if (projectId == null || canvasId == null || resultNodeId == null) {
      return LocalIOError(
        extra: <String, Object?>{
          'job_id': task.jobId,
          'reason': 'missing_result_ids',
        },
      );
    }

    // 批量（视频恒 batchSize=1，不走此分支）：逐 URL 下载 + 逐 slot 落终态。
    if (task.batchSize > 1) {
      return _persistBatch(
        task,
        running,
        projectId: projectId,
        canvasId: canvasId,
        resultNodeId: resultNodeId,
        fileResolver: fileResolver,
        nodeRepo: nodeRepo,
        count: remoteUrls.length,
        write: (i, file) async {
          await downloader.download(url: remoteUrls[i], destination: file);
          if (running.suspended) return null;
          return _probePngHeader(file, task.jobId);
        },
      );
    }

    final isVideo = task.mode == GenerationMode.textToVideo ||
        task.mode == GenerationMode.imageToVideo;
    final subdir = isVideo ? 'videos' : 'images';
    final ext = isVideo ? 'mp4' : 'png';
    final urlKey = isVideo ? 'video_url' : 'image_url';
    final url = remoteUrls.first;
    final relPath = '$subdir/${task.jobId}.$ext';

    try {
      final file = fileResolver.resolve(
        projectId: projectId,
        canvasId: canvasId,
        relativePath: relPath,
      );
      await downloader.download(url: url, destination: file);
      if (running.suspended) return null;

      final patch = <String, Object?>{urlKey: relPath};

      // XM-2：图片走远端下载时 bytes 不经手，回读文件头 33 字节补尺寸。
      // 视频的 width/height 由 XM-1 的抽帧探针给（见下方），此处不重复。
      if (!isVideo) {
        patch.addAll(
          _imageMetaPatch(await _probePngHeader(file, task.jobId), task.seed),
        );
      }

      // 视频可选：抽首帧（S4 换真实现；S3 provider 返回 null 时跳过）。
      final thumbnail = _thumbnail;
      if (isVideo && thumbnail != null) {
        try {
          final thumbRel = 'videos/${task.jobId}.jpg';
          final thumbFile = fileResolver.resolve(
            projectId: projectId,
            canvasId: canvasId,
            relativePath: thumbRel,
          );
          final probe = await thumbnail.extractFirstFrame(
            videoPath: file.path,
            destination: thumbFile,
          );
          patch['thumbnail_url'] = thumbRel;
          // XM-1：探针元数据落 type_config——仅非空且 >0 才写（防 0/null 垃圾键）。
          final durationMs = probe.durationMs;
          if (durationMs != null && durationMs > 0) {
            patch['duration_ms'] = durationMs;
          }
          final width = probe.width;
          if (width != null && width > 0) patch['width'] = width;
          final height = probe.height;
          if (height != null && height > 0) patch['height'] = height;
        } on ThumbnailError catch (e) {
          // 抽帧失败不阻断视频可用，仅没有 thumbnail_url。
          _logger?.warn(kJobQueueLogModule,
              'thumbnail extraction failed (swallowed)',
              extra: {'job_id': task.jobId, 'reason': e.toString()});
        } on FileSystemException catch (e) {
          // 同上。
          _logger?.warn(kJobQueueLogModule, 'thumbnail io failed (swallowed)',
              extra: {'job_id': task.jobId, 'reason': e.message});
        } on PathSecurityError {
          // 同上。
          _logger?.warn(kJobQueueLogModule, 'thumbnail unsafe path (swallowed)',
              extra: {'job_id': task.jobId});
        }
      }

      if (running.suspended) return null;
      await nodeRepo.patchTypeConfig(resultNodeId, patch);
      return null;
    } on VideoDownloadError catch (e) {
      // ME-05：产物下载失败是 DownloadError 域（downloadFailed，可重试），
      // 误归 providerServer 会把"取文件失败"错报成"生成服务 5xx"。
      return DownloadError(
        cause: e,
        extra: {
          'job_id': task.jobId,
          'reason': 'remote_url_download_failed',
          'url': e.url,
          'http_status': e.httpStatus,
        },
      );
    } on FileSystemException catch (e) {
      return LocalIOError(
        cause: e,
        extra: {
          'job_id': task.jobId,
          'reason': 'write_remote_file_failed',
          'message': e.message,
        },
      );
    } on PathSecurityError catch (e) {
      return LocalIOError(
        cause: e,
        extra: {
          'job_id': task.jobId,
          'reason': 'unsafe_path',
        },
      );
    }
  }

  /// 逐槽落盘，重试时按原索引补缺。首张成功图作主图。
  Future<InkError?> _persistBatch(
    GenerationTask task,
    CancelSignal running, {
    required String projectId,
    required String canvasId,
    required String resultNodeId,
    required FileResolverService fileResolver,
    required NodeRepository nodeRepo,
    required int count,
    required Future<PngSize?> Function(int, File) write,
  }) async {
    String? firstSuccessRel;
    PngSize? firstSuccessSize;
    InkError? lastError;
    final repo = _batchResults;
    for (var i = 0; i < task.batchSize; i++) {
      if (running.suspended) return null;
      if (running.cancelled) break;
      final slot = await repo?.findBySlot(resultNodeId, i);
      final id = slot?[BatchResultCol.id]?.toString();
      final succeeded = slot?[BatchResultCol.status] == SlotStatuses.success;
      final saved = slot?[BatchResultCol.outputUrl];
      final relPath = 'images/${task.jobId}-$i.png';
      InkError? slotError;
      PngSize? size;
      try {
        if (succeeded && saved is String && saved.isNotEmpty) {
          final existing = fileResolver.resolve(
            projectId: projectId,
            canvasId: canvasId,
            relativePath: saved,
          );
          if (await existing.exists()) {
            if (firstSuccessRel == null) {
              firstSuccessRel = saved;
              firstSuccessSize = await _probePngHeader(existing, task.jobId);
            }
            continue;
          }
        }
        if (i >= count) continue;
        if (running.suspended) return null;
        if (running.cancelled) break;
        final file = fileResolver.resolve(
          projectId: projectId,
          canvasId: canvasId,
          relativePath: relPath,
        );
        size = await write(i, file);
      } on VideoDownloadError catch (e) {
        slotError = DownloadError(
          cause: e,
          extra: {
            'job_id': task.jobId,
            'slot_index': i,
            'reason': 'remote_url_download_failed',
            'url': e.url,
            'http_status': e.httpStatus,
          },
        );
      } on FileSystemException catch (e) {
        slotError = LocalIOError(
          cause: e,
          extra: {
            'job_id': task.jobId,
            'slot_index': i,
            'reason': 'write_batch_file_failed',
            'message': e.message,
          },
        );
      } on PathSecurityError catch (e) {
        slotError = LocalIOError(
          cause: e,
          extra: {
            'job_id': task.jobId,
            'slot_index': i,
            'reason': 'unsafe_path',
          },
        );
      }
      if (running.suspended) return null;
      if (slotError == null) {
        if (id != null) {
          await repo?.update(
            id,
            _slotSuccessPatch(relPath, size: size, seed: task.seed),
          );
        }
        if (firstSuccessRel == null) {
          firstSuccessRel = relPath;
          firstSuccessSize = size;
        }
      } else {
        lastError = slotError;
        _logger?.warn(kJobQueueLogModule, 'batch slot failed', extra: {
          'job_id': task.jobId,
          'slot_index': i,
          'error_code': slotError.code.wire,
        });
        // 可续轮的槽位留在 generating，补取失败也不能降级已成功的槽位。
        if (!running.canResume && !succeeded && id != null) {
          await repo?.update(id, _slotErrorPatch(slotError));
        }
      }
    }
    if (running.suspended) return null;
    if (running.cancelled) {
      // 取消中断：未完成 slot 收敛 cancelled；job 对外终态由 cancel 竞态裁决收口。
      await convergeSlots(
        task.jobId,
        toStatus: SlotStatuses.cancelled,
        errorCode: InkErrorCode.cancelledByUser.wire,
      );
    } else if (running.canResume && lastError != null) {
      return lastError;
    }
    if (firstSuccessRel == null) {
      return lastError ??
          ProviderError(
            code: InkErrorCode.providerInvalidResponse,
            extra: <String, Object?>{
              'job_id': task.jobId,
              'reason': 'batch_no_outputs',
            },
          );
    }
    if (running.suspended) return null;
    await nodeRepo.patchTypeConfig(resultNodeId, {
      'image_url': firstSuccessRel,
      ..._imageMetaPatch(firstSuccessSize, task.seed),
    });
    if (!running.suspended && !running.cancelled && count < task.batchSize) {
      // 服务商返回张数不足，只收敛仍在生成的槽位。
      await convergeSlots(
        task.jobId,
        toStatus: SlotStatuses.error,
        errorCode: InkErrorCode.providerInvalidResponse.wire,
      );
    }
    return null;
  }
}

/// null-object：所有媒体依赖均未注入（纯内存模式）时注入，全 no-op。
/// 编排器因此对 _media 恒非空、无需判空分支。
class NullJobMediaPersister implements JobMediaPersister {
  const NullJobMediaPersister();

  @override
  Future<InkError?> persistInlineBytes(
    GenerationTask task,
    List<dynamic> bytesList,
    CancelSignal running,
  ) async =>
      null;

  @override
  Future<InkError?> persistRemoteUrls(
    GenerationTask task,
    List<String> remoteUrls,
    CancelSignal running,
  ) async =>
      null;

  @override
  Future<void> convergeSlots(
    String jobId, {
    required String toStatus,
    String? errorCode,
  }) async {}

  @override
  Future<void> convergeSlotsAfterTerminal(
    GenerationTask task,
    int? rows,
    CancelSignal running,
    InkError error,
  ) async {}
}
