import '../../canvas/models/canvas_edge.dart';
import '../../canvas/models/canvas_node.dart';
import '../models/sequence_shot.dart';
import 'shot_sources.dart';

/// 沿叙事链播放，借出产物的配置和选中的首帧视频不再单独成镜。
List<SequenceShot> buildSequence({
  required List<CanvasNode> nodes,
  required List<CanvasEdge> edges,
}) {
  final sources = resolveShotSources(nodes: nodes, edges: edges);
  final out = <SequenceShot>[];
  for (final source in sources.shots.values) {
    final notes = _notesOf(source.node);
    if (source.artifact == null && notes == null) continue;
    out.add(_shotFor(source, notes));
  }
  return out;
}

SequenceShot _shotFor(ShotSource source, String? notes) {
  final node = source.node;
  final artifact = source.artifact;
  final shotDurationMs = _positiveInt(node.typeConfig['duration_ms']);

  if (artifact == null) {
    return SequenceShot(
      nodeId: node.id,
      kind: SequenceArtifactKind.none,
      durationMs: shotDurationMs ?? kDefaultShotDurationMs,
      label: node.label,
      notes: notes,
    );
  }

  final videoUrl = artifact.videoUrl;
  if (videoUrl != null) {
    // 视频优先用产物自己的真实时长（XM-1 探测回填），其次是 shot 的预期时长。
    // 这里只是兜底——真正的推进以播放进度为准。
    final realMs = _positiveInt(artifact.typeConfig['duration_ms']);
    return SequenceShot(
      nodeId: node.id,
      kind: SequenceArtifactKind.video,
      durationMs: realMs ?? shotDurationMs ?? kDefaultShotDurationMs,
      label: node.label,
      notes: notes,
      relativePath: videoUrl,
      canvasId: artifact.canvasId,
      thumbnailRelativePath: artifact.thumbnailUrl,
      artifactNodeId: artifact.id,
      memberConfigIds: source.memberConfigIds,
      width: _positiveInt(artifact.typeConfig['width']),
      height: _positiveInt(artifact.typeConfig['height']),
    );
  }

  return SequenceShot(
    nodeId: node.id,
    kind: SequenceArtifactKind.image,
    durationMs: shotDurationMs ?? kDefaultShotDurationMs,
    label: node.label,
    notes: notes,
    relativePath: artifact.imageUrl,
    canvasId: artifact.canvasId,
    thumbnailRelativePath: artifact.thumbnailUrl ?? artifact.imageUrl,
    artifactNodeId: artifact.id,
    width: _positiveInt(artifact.typeConfig['width']),
    height: _positiveInt(artifact.typeConfig['height']),
  );
}

/// shot 节点看 shot_notes；config 节点退而用 prompt（用户看得懂的都行）。
String? _notesOf(CanvasNode node) {
  final n = node.typeConfig['shot_notes'];
  if (n is String && n.trim().isNotEmpty) return n;
  final p = node.typeConfig['prompt'];
  if (p is String && p.trim().isNotEmpty) return p;
  return null;
}

/// 非正数与非 int 一律当缺失——0 或负的时长会让那一镜永远停不下来。
int? _positiveInt(Object? raw) => raw is int && raw > 0 ? raw : null;
