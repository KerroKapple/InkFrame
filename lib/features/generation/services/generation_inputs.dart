import '../../../core/db/columns.dart';
import '../../../core/db/row_reader.dart';
import '../../../core/errors/ink_error.dart';
import '../../../core/graph/input_resolver.dart';
import '../../../core/interfaces/file_resolver_service.dart';
import '../../../core/logging/logger_service.dart';
import '../../../core/models/provider_capabilities.dart';
import '../../canvas/models/canvas_node.dart';
import '../../canvas/util/canvas_inputs.dart';
import 'gen_inputs_snapshot.dart';

/// 请求和快照共用同一次解析。首尾帧按入边顺序取第一张。
({
  List<String> refImagePaths,
  String? firstFramePath,
  String? lastFramePath,
  GenerationMode mode,
  List<String> texts,
  List<GenInputSource> sources,
}) resolveGenerationInputs({
  required List<Map<String, Object?>> data,
  required List<Map<String, Object?>> canvasRows,
  required String canvasId,
  required String? projectId,
  required bool video,
  required ProviderCapabilities caps,
  required FileResolverService resolver,
  required List<String> characterPaths,
  required List<String> characterIds,
  required LoggerService? logger,
}) {
  final inputs = resolveCanvasInputs(
    incoming: data.map((row) => (
      sourceNodeId: row.reqId(EdgeCol.sourceNodeId),
      wireRole: row[EdgeCol.role],
    )),
    nodes: canvasRows.map(CanvasNodeMapping.fromRow),
    caps: caps,
  );

  final refs = <String>[];
  final frames = <InputRole, ({String path, String source})>{};
  final texts = <({String created, String text})>[];
  final sources = <GenInputSource>[];
  for (final (index, input) in inputs.indexed) {
    final role = input.role;
    final source = input.sourceNodeId;
    switch (input) {
      case UnresolvedInput(:final reason):
        if (reason == UnresolvedReason.slotNotUsed) {
          // 检查器输入行同时标「此模型不使用」。
          logger?.warn(
            'generation.inputs',
            'input not used by this provider',
            extra: {
              'source_node_id': source,
              'role': role.wire,
              'provider_id': caps.providerId,
            },
          );
          continue;
        }
        throw UnresolvedInputError(extra: {'source_node_id': source, 'reason': reason.name});
      case ResolvedText(:final text):
        if (text.isNotEmpty) {
          final created = data[index][EdgeCol.createdAt]?.toString() ?? '';
          texts.add((created: created, text: text));
        }
        sources.add(GenInputSource(
          nodeId: source,
          role: role.wire,
          text: text.isEmpty ? null : text,
        ));
      case ResolvedImage():
        final path = _imagePath(input, resolver, projectId, canvasId);
        if (role == InputRole.reference) {
          refs.add(path);
          if (refs.length > caps.maxRefImages) continue;
        } else {
          final used = frames[role];
          if (used != null) {
            logger?.warn(
              'generation.inputs',
              'duplicate ${role.wire} in-edge; only one can be sent',
              extra: {'used_source_node_id': used.source, 'dropped_source_node_id': source},
            );
            continue;
          }
          frames[role] = (path: path, source: source);
        }
        sources.add(snapshotImageSource(input, canvasId: canvasId));
    }
  }

  // 边连图优先，角色图补足。服务商截尾，快照只记配额内的图。
  final edgeCount = refs.length;
  for (final path in characterPaths) {
    if (!refs.contains(path)) refs.add(path);
  }
  if (refs.length > caps.maxRefImages) {
    logger?.warn(
      'generation.inputs',
      'ref images exceed provider limit; provider truncates the tail',
      extra: {
        'provider_id': caps.providerId,
        'limit': caps.maxRefImages,
        'requested': refs.length,
        'from_edges': edgeCount,
        'character_ids': characterIds,
      },
    );
  }
  // 提示词中的文本按连线创建时间排列，快照保留入边顺序。
  texts.sort((a, b) => a.created.compareTo(b.created));
  final mode = video
      ? (refs.isEmpty && frames.isEmpty ? GenerationMode.textToVideo : GenerationMode.imageToVideo)
      : (refs.isEmpty ? GenerationMode.textToImage : GenerationMode.imageToImage);
  return (
    refImagePaths: List<String>.unmodifiable(refs),
    firstFramePath: frames[InputRole.firstFrame]?.path,
    lastFramePath: frames[InputRole.lastFrame]?.path,
    mode: mode,
    texts: [for (final item in texts) item.text],
    sources: sources,
  );
}

String _imagePath(
  ResolvedImage image,
  FileResolverService resolver,
  String? projectId,
  String canvasId,
) {
  final extra = {'source_node_id': image.sourceNodeId};
  if (projectId == null) throw UnresolvedInputError(extra: extra);
  try {
    return resolver.resolve(
      projectId: projectId,
      canvasId: canvasId,
      relativePath: image.storedPath,
    ).path;
  } on PathSecurityError catch (e) {
    throw UnresolvedInputError(extra: extra, cause: e);
  }
}
