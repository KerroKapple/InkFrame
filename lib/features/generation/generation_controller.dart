// 先解析输入，再在同一事务中创建产物、任务与批量占位，提交后在后台跟踪。

import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/default_providers.dart';
import '../../core/constants/job_statuses.dart';
import '../../core/constants/secure_storage_keys.dart';
import '../../core/constants/take_keys.dart';
import '../../core/db/columns.dart';
import '../../core/db/row_reader.dart';
import '../../core/di/character_assets.dart';
import '../../core/di/file_resolver.dart';
import '../../core/di/job_queue.dart';
import '../../core/di/logger.dart';
import '../../core/di/providers.dart';
import '../../core/di/repositories.dart';
import '../../core/di/secure_storage.dart';
import '../../core/errors/ink_error.dart';
import '../../core/interfaces/batch_result_repository.dart';
import '../../core/interfaces/canvas_repository.dart';
import '../../core/interfaces/character_asset_service.dart';
import '../../core/interfaces/character_repository.dart';
import '../../core/interfaces/edge_repository.dart';
import '../../core/interfaces/file_resolver_service.dart';
import '../../core/interfaces/job_queue_service.dart';
import '../../core/interfaces/job_repository.dart';
import '../../core/interfaces/node_repository.dart';
import '../../core/interfaces/secure_storage_service.dart';
import '../../core/interfaces/style_lane_repository.dart';
import '../../core/interfaces/unit_of_work.dart';
import '../../core/logging/logger_service.dart';
import '../../core/models/generation_task.dart';
import '../../core/models/job_status.dart';
import '../../core/models/provider_capabilities.dart';
import '../../core/models/shot_language.dart';
import '../../core/interfaces/provider_registry.dart';
import '../canvas/models/character.dart';
import '../canvas/util/result_placement.dart';
import 'models/job_state.dart';
import 'providers/jobs_registry.dart';
import 'services/gen_inputs_snapshot.dart';
import 'services/generation_inputs.dart';
import 'services/prompt_assembler.dart';
import 'services/shot_language_prompt.dart';

final generationControllerProvider = FutureProvider<GenerationController>((
  ref,
) async {
  final nodes = await ref.watch(nodeRepositoryProvider.future);
  final edges = await ref.watch(edgeRepositoryProvider.future);
  final jobs = await ref.watch(jobRepositoryProvider.future);
  final secure = ref.watch(secureStorageServiceProvider);
  final queue = await ref.watch(jobQueueServiceProvider.future);
  final registry = ref.watch(providerRegistryProvider);
  final resolver = ref.watch(fileResolverServiceProvider);
  final canvas = await ref.watch(canvasRepositoryProvider.future);
  final lanes = await ref.watch(styleLaneRepositoryProvider.future);
  final characters = await ref.watch(characterRepositoryProvider.future);
  final characterAssets = ref.watch(characterAssetServiceProvider);
  final batchResults = await ref.watch(batchResultRepositoryProvider.future);
  final uow = await ref.watch(unitOfWorkProvider.future);
  // jobsRegistryProvider 是 keepAlive：用 read 拿实例，controller 持有它，
  // 后台 _track future 全程不再触碰 ref。
  final jobsRegistry = ref.read(jobsRegistryProvider.notifier);
  return GenerationController(
    nodes: nodes,
    edges: edges,
    jobs: jobs,
    secure: secure,
    queue: queue,
    registry: registry,
    resolver: resolver,
    canvas: canvas,
    lanes: lanes,
    characters: characters,
    characterAssets: characterAssets,
    batchResults: batchResults,
    uow: uow,
    jobsRegistry: jobsRegistry,
    logger: ref.watch(loggerProvider),
  );
}, name: 'generationControllerProvider');

/// 生成控制器异常。具体子类见下方——UI 层按类型分流 toast。
sealed class GenerationError implements Exception {
  const GenerationError();
}

class MissingApiKeyError extends GenerationError {
  const MissingApiKeyError(this.providerId);
  final String providerId;
  @override
  String toString() => 'MissingApiKeyError(provider=$providerId)';
}

class InvalidGenerationConfigError extends GenerationError {
  const InvalidGenerationConfigError(this.reason);
  final String reason;
  @override
  String toString() => 'InvalidGenerationConfigError($reason)';
}

class ProviderNotRegisteredError extends GenerationError {
  const ProviderNotRegisteredError(this.providerId);
  final String providerId;
  @override
  String toString() => 'ProviderNotRegisteredError(provider=$providerId)';
}

class GenerationController {
  GenerationController({
    required this.nodes,
    required this.edges,
    required this.jobs,
    required this.secure,
    required this.queue,
    required this.registry,
    required this.resolver,
    required this.canvas,
    required this.lanes,
    required this.characters,
    required this.characterAssets,
    required this.batchResults,
    required this.uow,
    required this.jobsRegistry,
    this.logger,
  });

  final NodeRepository nodes;
  final EdgeRepository edges;
  final JobRepository jobs;
  final SecureStorageService secure;
  final JobQueueService queue;
  final ProviderRegistry registry;
  final FileResolverService resolver;
  final CanvasRepository canvas;
  final StyleLaneRepository lanes;
  final CharacterRepository characters;
  final CharacterAssetService characterAssets;
  final BatchResultRepository batchResults;
  final UnitOfWork uow;
  final JobsRegistry jobsRegistry;
  final LoggerService? logger;

  static const String _logModule = 'generation.controller';

  /// 从 config 节点发起一次生成。fire-and-forget：提交成功即返回 jobId，
  /// 后台 [_track] 推进 JobsRegistry 状态机；终态结果由 registry listener 反映。
  /// [seedOverride]（P4「以该种子重跑」）：这一次用指定的 seed，**不写回节点**——
  /// 用户在检查器里填的 seed 是他自己的设置，重跑某个 slot 不该把它永久改掉。
  Future<String> submitFromConfigNode(String configNodeId, {int? seedOverride}) async {
    Future<T> readInput<T>(
      String operation,
      Future<T> Function() read, {
      Iterable<String> sources = const [],
    }) async {
      try {
        return await read();
      } on InkError catch (e) {
        logger?.warn(
          _logModule,
          'generation input read failed',
          extra: {
            'config_node_id': configNodeId,
            if (sources.length == 1) 'source_node_id': sources.single,
            if (sources.length > 1) 'source_node_ids': sources.toList(),
            'operation': operation,
            'reason': e.toString(),
          },
        );
        rethrow;
      }
    }

    final cfgRow = await readInput('findById', () => nodes.findById(configNodeId));
    if (cfgRow == null) {
      throw const InvalidGenerationConfigError('config node not found');
    }
    if (cfgRow[NodeCol.nodeRole] != 'config') {
      throw const InvalidGenerationConfigError('node is not a config node');
    }
    final nodeType = cfgRow.optString(NodeCol.type) ?? 'image';
    if (nodeType != 'image' && nodeType != 'video') {
      throw const InvalidGenerationConfigError('unsupported node type');
    }
    final typeConfig = _readTypeConfig(cfgRow[NodeCol.typeConfig]);

    final prompt = (typeConfig['prompt'] as String?)?.trim() ?? '';
    if (prompt.isEmpty) {
      throw const InvalidGenerationConfigError('prompt is empty');
    }
    final providerId =
        (typeConfig['provider_id'] as String?) ?? kDefaultImageProviderId;
    if (!registry.contains(providerId)) {
      throw ProviderNotRegisteredError(providerId);
    }
    final resolution =
        _parseResolution(typeConfig['resolution']) ?? Resolution.p1080;
    final aspect = _parseAspect(typeConfig['aspect_ratio']) ?? AspectRatio.r1x1;
    final seed = seedOverride ?? (typeConfig['seed'] is int ? typeConfig['seed'] as int : null);
    final negRaw = typeConfig['negative_prompt'];
    final negativePrompt = (negRaw is String && negRaw.trim().isNotEmpty)
        ? negRaw.trim()
        : null;
    final batchRaw = typeConfig['batch_size'];
    // 批量仅对图片节点生效：视频强制单张（数据层可构造 video+batch_size，此处收口）。
    final batchSize = (nodeType == 'image' && batchRaw is int && batchRaw > 0)
        ? batchRaw
        : 1;

    final apiKey = await secure.retrieve(
      SecureStorageKeys.providerApiKey(providerId),
    );
    if (apiKey == null || apiKey.isEmpty) {
      throw MissingApiKeyError(providerId);
    }

    final canvasId = cfgRow.reqId(NodeCol.canvasId);
    final projectId = cfgRow.optId(NodeCol.projectId);

    final laneId = cfgRow.optId(NodeCol.laneId);
    final ignoreLane = typeConfig['ignore_lane_style'] == true;
    final caps = registry.get(providerId).capabilities;
    final incoming = await readInput('listIncoming', () => edges.listIncoming(configNodeId));
    final data = incoming.where((row) => row[EdgeCol.edgeType] == 'data').toList();
    final canvasRows = await readInput(
      'listByCanvas',
      () => nodes.listByCanvas(canvasId),
      sources: data.map((row) => row.reqId(EdgeCol.sourceNodeId)),
    );
    final characterIds = _readCharacterIds(typeConfig);
    final characterInputs = await _characterInputs(
      ids: characterIds,
      nodeType: nodeType,
      caps: caps,
      projectId: projectId,
    );
    final inputs = resolveGenerationInputs(
      data: data,
      canvasRows: canvasRows,
      canvasId: canvasId,
      projectId: projectId,
      video: nodeType == 'video',
      caps: caps,
      resolver: resolver,
      characterPaths: characterInputs.paths,
      characterIds: characterIds,
      logger: logger,
    );
    final camera = _parseCamera(typeConfig['camera']);
    final shotPrefix = shotLanguagePromptPrefix(
      ShotLanguage.fromTypeConfig(typeConfig),
      camera: camera,
    );
    // 底稿 / 泳道风格只读一次：拼提示词与生成快照同源。
    final styles = await _readStyles(
      canvasId: canvasId,
      laneId: laneId,
      ignoreLaneStyle: ignoreLane,
    );
    final fullPrompt = assemblePrompt(
      baseStylePrefix: styles.basePrefix,
      laneStylePrompt: styles.laneStyle,
      associatedTexts: [...inputs.texts, ...characterInputs.descriptions],
      userPrompt: shotPrefix.isEmpty ? prompt : '$shotPrefix, $prompt',
      baseStyleSuffix: styles.baseSuffix,
      ignoreLaneStyle: ignoreLane,
    );

    final mode = inputs.mode;
    int durationSeconds = 0;
    CameraMovement? cameraEnum;
    if (nodeType == 'video') {
      final durMs = typeConfig['duration_ms'];
      if (durMs is int) durationSeconds = durMs ~/ 1000;
      if (camera != null && caps.supportedCameras.contains(camera)) {
        cameraEnum = camera;
      }
    }

    final resultPosition = _resultPlacement(
      cfgRow: cfgRow,
      canvasRows: canvasRows,
      configNodeId: configNodeId,
    );

    // 生成快照 gen_inputs：读库在事务外先算好，随 result 节点的 create 一起写进事务——
    // 建行失败它一并回滚；产物 url 之后由 persister 用 patchTypeConfig 合并写，不冲掉它。
    final durMsRaw = typeConfig['duration_ms'];
    final Map<String, Object?> genInputs = buildGenInputs(
      configTypeConfig: typeConfig,
      prompt: prompt,
      seed: seed,
      seedOverridden: seedOverride != null,
      providerId: providerId,
      resolution: resolution,
      aspectRatio: aspect,
      durationMs: nodeType == 'video' && durMsRaw is int ? durMsRaw : null,
      negativePrompt: negativePrompt,
      styles: styles,
      ignoreLaneStyle: ignoreLane,
      sources: inputs.sources,
    );

    // 预创建 result 节点 + 建 job 行——单事务原子（任一失败整体回滚，不留半行）。
    final String resultNodeId;
    final String jobId;
    try {
      final created = await uow.run((scope) async {
        final rNode = await scope.nodes.create(
          canvasId: canvasId,
          type: nodeType,
          nodeRole: 'result',
          sourceNodeId: configNodeId,
          // 与配置卡共用泳道坐标。
          laneId: laneId,
          positionX: resultPosition.dx,
          positionY: resultPosition.dy,
          typeConfig: <String, Object?>{TakeKeys.genInputs: genInputs},
        );
        final jId = await scope.jobs.create(
          canvasId: canvasId,
          sourceNodeId: configNodeId,
          resultNodeId: rNode,
          providerId: providerId,
          jobType: nodeType,
          fullPrompt: fullPrompt,
          userPrompt: prompt,
          batchSize: batchSize,
          parameters: <String, Object?>{
            'resolution': resolution.name,
            'aspect_ratio': aspect.name,
            if (durationSeconds > 0) 'duration_seconds': durationSeconds,
            if (cameraEnum != null) 'camera': cameraEnum.name,
            'seed': ?seed,
            'negative_prompt': ?negativePrompt,
            if (batchSize > 1) 'batch_size': batchSize,
            if (inputs.refImagePaths.isNotEmpty)
              'ref_image_paths': inputs.refImagePaths,
            if (inputs.firstFramePath != null)
              'first_frame_path': inputs.firstFramePath,
            if (inputs.lastFramePath != null)
              'last_frame_path': inputs.lastFramePath,
          },
        );
        // 批量：同事务预建 slot 占位行——消费侧网格立即可见 generating。
        // 失败补偿删 job 时 FK CASCADE 自动清 slot。
        if (batchSize > 1) {
          for (var i = 0; i < batchSize; i++) {
            await scope.batchResults.create(
              nodeId: rNode,
              jobId: jId,
              slotIndex: i,
              status: SlotStatuses.generating,
            );
          }
        }
        return (rNode, jId);
      });
      resultNodeId = created.$1;
      jobId = created.$2;
    } on InkError catch (e, st) {
      // 创建事务失败 → 已回滚（无残留行），记日志后照常上抛。
      logger?.error(
        _logModule,
        'create result+job tx rolled back',
        extra: {'config_node_id': configNodeId, 'provider_id': providerId},
        cause: e,
        stackTrace: st,
      );
      rethrow;
    }

    try {
      final task = GenerationTask(
        providerId: providerId,
        jobId: jobId,
        projectId: projectId,
        canvasId: canvasId,
        resultNodeId: resultNodeId,
        mode: mode,
        prompt: fullPrompt,
        negativePrompt: negativePrompt,
        resolution: resolution,
        aspectRatio: aspect,
        durationSeconds: durationSeconds,
        camera: cameraEnum,
        refImagePaths: inputs.refImagePaths,
        firstFramePath: inputs.firstFramePath,
        lastFramePath: inputs.lastFramePath,
        seed: seed,
        batchSize: batchSize,
      );

      final handle = await queue.submit(task);
      logger?.info(
        _logModule,
        'job submitted',
        extra: {'job_id': jobId, 'provider_id': providerId, 'mode': mode.name},
      );
      jobsRegistry.upsert(
        JobState.queued(
          jobId: jobId,
          providerId: providerId,
          canvasId: canvasId,
          projectId: projectId,
          sourceNodeId: configNodeId,
          resultNodeId: resultNodeId,
        ),
      );
      unawaited(
        _track(
          handle,
          canvasId: canvasId,
          projectId: projectId,
          resultNodeId: resultNodeId,
          providerId: providerId,
          sourceNodeId: configNodeId,
          batchSize: batchSize,
        ),
      );
      return jobId;
    } catch (e, st) {
      // node+job 已提交，但 submit / registry 挂了——原子清掉两行，不留孤儿。
      logger?.error(
        _logModule,
        'submit rolled back: orphan result + job cleaned',
        extra: {
          'result_node_id': resultNodeId,
          'job_id': jobId,
          'provider_id': providerId,
        },
        cause: e,
        stackTrace: st,
      );
      // 补偿：清 result + job；DB 抖动给一次重试，仍失败则交给孤儿回收（评审 P1#6）。
      for (var attempt = 1; attempt <= 2; attempt++) {
        try {
          await uow.run((scope) async {
            await scope.jobs.hardDelete(jobId);
            await scope.nodes.softDelete(resultNodeId);
          });
          break;
        } on InkError catch (cleanupErr) {
          logger?.warn(
            _logModule,
            'orphan cleanup attempt failed',
            extra: {
              'attempt': attempt,
              'job_id': jobId,
              'reason': cleanupErr.toString(),
            },
          );
          // 2 次用尽后不再抛——保留原始错误语义（下方 rethrow）。
        }
      }
      rethrow;
    }
  }

  /// 后台跟踪一个已提交 job 的状态流 + 终态，推进 JobsRegistry。
  ///
  /// 不在 submitFromConfigNode 中 await——fire-and-forget。失败时清理孤儿 result；
  /// 取消时批量 job 若已有 success slot 则保留结果节点（用户仍能看到成功产物）。
  Future<void> _track(
    JobHandle handle, {
    required String canvasId,
    // 与 canvasId 一同原样带下来（不在这里重查节点行）：registry 的消费方
    // 要能分辨"这条产物属于哪个项目"，见 JobState 文件头。
    required String? projectId,
    required String resultNodeId,
    required String providerId,
    required String sourceNodeId,
    required int batchSize,
  }) async {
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
      await nodes.softDelete(resultNodeId);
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
    final tc = _readTypeConfig(row?['type_config']);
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

  /// 复用解析输入时读到的节点，取配置卡右侧第一个空位。
  Offset _resultPlacement({
    required Map<String, Object?> cfgRow,
    required List<Map<String, Object?>> canvasRows,
    required String configNodeId,
  }) {
    final configPosition = Offset(
      cfgRow.optDouble(NodeCol.positionX) ?? 0,
      cfgRow.optDouble(NodeCol.positionY) ?? 0,
    );
    final index = nextResultSlot(
      canvasRows,
      configNodeId: configNodeId,
      configPosition: configPosition,
    );
    return resultNodePosition(configPosition: configPosition, index: index);
  }

  /// 角色描述与参考图共用能力判断。视频参考图只看配额。
  Future<({List<String> descriptions, List<String> paths})> _characterInputs({
    required List<String> ids,
    required String nodeType,
    required ProviderCapabilities caps,
    required String? projectId,
  }) async {
    if (projectId == null ||
        ids.isEmpty ||
        caps.maxRefImages <= 0 ||
        (nodeType == 'image' && !caps.modes.contains(GenerationMode.imageToImage))) {
      return (descriptions: const <String>[], paths: const <String>[]);
    }

    final descriptions = <String>[];
    final relPaths = <String>[];
    for (final id in ids) {
      final Map<String, Object?>? row;
      try {
        row = await characters.findById(id);
      } on InkError catch (e) {
        logger?.warn(
          _logModule,
          'character lookup failed (swallowed)',
          extra: {'character_id': id, 'reason': e.toString()},
        );
        continue;
      }
      if (row == null) continue;
      final character = Character.fromRow(row);
      final description = character.description.trim();
      if (description.isNotEmpty) descriptions.add(description);
      relPaths.addAll(character.referenceImagePaths);
    }
    final paths = relPaths.isEmpty
        ? const <String>[]
        : await characterAssets.resolveExisting(projectId: projectId, relativePaths: relPaths);
    return (descriptions: descriptions, paths: paths);
  }

  List<String> _readCharacterIds(Map<String, Object?> typeConfig) {
    final raw = typeConfig['character_ids'];
    if (raw is List) {
      return raw
          .map((e) => e.toString())
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }

  static CameraMovement? _parseCamera(Object? raw) {
    if (raw is! String) return null;
    for (final CameraMovement c in CameraMovement.values) {
      if (c.name == raw) return c;
    }
    return null;
  }

  /// 画布底稿风格前 / 后缀 + 泳道风格（ignore 或无泳道时为空串）。任一查询失败降级为空串
  /// 并 warn，不阻断生成。拼提示词与生成快照共用这一次读库的结果。
  Future<({String basePrefix, String baseSuffix, String laneStyle})> _readStyles({
    required String canvasId,
    required String? laneId,
    required bool ignoreLaneStyle,
  }) async {
    var basePrefix = '';
    var baseSuffix = '';
    try {
      final c = await canvas.findById(canvasId);
      basePrefix = c?.optString(CanvasCol.baseStylePrefix) ?? '';
      baseSuffix = c?.optString(CanvasCol.baseStyleSuffix) ?? '';
    } on InkError catch (e) {
      logger?.warn(
        _logModule,
        'base style lookup failed; degraded to empty (swallowed)',
        extra: {'canvas_id': canvasId, 'reason': e.toString()},
      );
    }
    var laneStyle = '';
    if (!ignoreLaneStyle && laneId != null) {
      try {
        final l = await lanes.findById(laneId);
        laneStyle = l?.optString(StyleLaneCol.stylePrompt) ?? '';
      } on InkError catch (e) {
        logger?.warn(
          _logModule,
          'lane style lookup failed; degraded to empty (swallowed)',
          extra: {'lane_id': laneId, 'reason': e.toString()},
        );
      }
    }
    return (basePrefix: basePrefix, baseSuffix: baseSuffix, laneStyle: laneStyle);
  }

  Map<String, Object?> _readTypeConfig(Object? raw) {
    if (raw is Map<String, Object?>) return raw;
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return const <String, Object?>{};
  }

  Resolution? _parseResolution(Object? raw) {
    if (raw is String) {
      for (final r in Resolution.values) {
        if (r.name == raw) return r;
      }
    }
    return null;
  }

  AspectRatio? _parseAspect(Object? raw) {
    if (raw is String) {
      for (final a in AspectRatio.values) {
        if (a.name == raw) return a;
      }
    }
    return null;
  }
}
