// 每一镜放哪个产物的唯一判据，序列（sequence_builder）与导出顺序（export_order）共用。
//
// 折叠：「用本镜备注生成图像」建出 shot ──narrative──> image config ──> result，配置也在链上；照单成镜会
// 每镜重复一遍，所以把产物借给前面 shot 的配置不再单独成镜。
// 首帧：从关键帧拉出的视频配置只有一条 first_frame 数据边、不在链上；它有成片时替换这一镜的静帧。
import '../../canvas/models/canvas_edge.dart';
import '../../canvas/models/canvas_node.dart';
import '../../canvas/models/canvas_node_take.dart';
import '../../canvas/util/narrative_order.dart';
import '../../canvas/util/node_artifacts.dart';

/// 首帧视频配置按优先级排列，首项提供播放产物。
typedef ShotSource = ({
  CanvasNode node,
  CanvasNode? artifact,
  Set<String> memberConfigIds,
  List<String> firstFrameConfigIds,
});

/// 预览和导出共用折叠后的镜位。保留原序供导出补齐其他 take。
({List<CanvasNode> order, Map<String, ShotSource> shots}) resolveShotSources({
  required List<CanvasNode> nodes,
  required List<CanvasEdge> edges,
}) {
  final byId = {for (final node in nodes) node.id: node};
  final results = <String, List<CanvasNode>>{};
  for (final node in nodes) {
    final owner = node.sourceNodeId;
    if (node.role == NodeRole.result && owner != null) {
      (results[owner] ??= []).add(node);
    }
  }

  CanvasNode? current(CanvasNode config, {bool videoOnly = false}) =>
      currentResultFor(
        sourceNodeId: config.id,
        nodes: results[config.id] ?? const [],
        pinnedResultId: config.pinnedResultId,
        accept: videoOnly
            ? (CanvasNode n) => n.type == CanvasNodeType.video && n.videoUrl != null
            : null,
      );

  final onChain = <String>{};
  final successors = <String, List<CanvasEdge>>{};
  final frames = <String, List<CanvasEdge>>{};
  for (final edge in edges) {
    final from = byId[edge.sourceNodeId];
    final to = byId[edge.targetNodeId];
    if (from == null || to == null) continue;
    if (edge.edgeType == EdgeType.narrative) {
      onChain
        ..add(from.id)
        ..add(to.id);
      (successors[from.id] ??= []).add(edge);
    } else if (edge.edgeType == EdgeType.data &&
        edge.role == EdgeRole.firstFrame &&
        to.role == NodeRole.config &&
        to.type == CanvasNodeType.video &&
        (to.canvasId == null || to.canvasId == edge.canvasId) &&
        (from.canvasId == null || from.canvasId == edge.canvasId)) {
      final owner = from.role == NodeRole.result ? from.sourceNodeId : from.id;
      if (owner != null) (frames[owner] ??= []).add(edge);
    }
  }
  for (final out in successors.values) {
    out.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    });
  }

  final consumed = <String>{};
  List<MapEntry<String, CanvasNode>> firstFrameVideos(CanvasNode image) {
    final owner = image.sourceNodeId;
    final candidates = <String, CanvasNode>{};
    final preferred = <String>{};
    for (final edge in frames[owner] ?? const <CanvasEdge>[]) {
      final id = edge.targetNodeId;
      if (onChain.contains(id) || consumed.contains(id)) continue;
      final video = candidates[id] ?? current(byId[id]!, videoOnly: true);
      if (video == null) continue;
      candidates[id] = video;
      // 同一配置有多条边时，保留最高优先级。
      if (edge.sourceNodeId == owner || edge.sourceNodeId == image.id) {
        preferred.add(id);
      }
    }
    return candidates.entries.toList()
      ..sort((a, b) {
        if (preferred.contains(a.key) != preferred.contains(b.key)) {
          return preferred.contains(a.key) ? -1 : 1;
        }
        final left = a.value.createdAt;
        final right = b.value.createdAt;
        if (left != null && right != null) {
          final byTime = right.compareTo(left);
          if (byTime != 0) return byTime;
        } else if (left != right) {
          return left == null ? 1 : -1;
        }
        return a.key.compareTo(b.key);
      });
  }

  final order = orderByNarrativeChain(nodes: nodes, edges: edges);
  final shots = <String, ShotSource>{};
  for (final node in order) {
    if (node.role == NodeRole.result || consumed.contains(node.id)) continue;
    var artifact = current(node);
    // 无产物时，借第一个尚未被借走的叙事后继产物。
    if (artifact == null) {
      for (final edge in successors[node.id] ?? const <CanvasEdge>[]) {
        final next = byId[edge.targetNodeId]!;
        if (next.role == NodeRole.result || consumed.contains(next.id)) continue;
        artifact = current(next);
        if (artifact == null) continue;
        consumed.add(next.id);
        break;
      }
    }

    var members = const <String>{};
    var videoIds = const <String>[];
    if (onChain.contains(node.id) &&
        artifact != null &&
        artifact.imageUrl != null &&
        artifact.videoUrl == null) {
      final candidates = firstFrameVideos(artifact);
      if (candidates.isNotEmpty) {
        videoIds = [for (final video in candidates) video.key];
        members = Set<String>.unmodifiable({artifact.sourceNodeId!, videoIds.first});
        artifact = candidates.first.value;
        consumed.add(videoIds.first);
        // 纯环按位置兜底时，视频可能先于关键帧出现。
        shots.remove(videoIds.first);
      }
    }
    shots[node.id] = (
      node: node,
      artifact: artifact,
      memberConfigIds: members,
      firstFrameConfigIds: videoIds,
    );
  }
  return (order: order, shots: shots);
}
