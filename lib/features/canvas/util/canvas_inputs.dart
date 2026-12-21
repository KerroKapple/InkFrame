import '../../../core/graph/input_resolver.dart';
import '../../../core/models/provider_capabilities.dart';
import '../models/canvas_edge.dart';
import '../models/canvas_node.dart';
import 'node_artifacts.dart';

typedef CanvasInputEdge = ({String sourceNodeId, Object? wireRole});

CanvasInputEdge canvasInputEdge(CanvasEdge edge) => (
  sourceNodeId: edge.sourceNodeId,
  wireRole: CanvasEdgeMapping.roleToDb(edge.role),
);

InputRole _role(Object? wire) => InputRole.values.firstWhere(
  (role) => role.wire == wire,
  orElse: () => InputRole.reference,
);

/// 选模型只看连线，文本不占图像口。
Set<InputRole> videoImageRoles(Iterable<CanvasInputEdge> incoming, Iterable<CanvasNode> nodes) {
  final textIds = {for (final n in nodes) if (n.type == CanvasNodeType.text) n.id};
  return {
    for (final edge in incoming)
      if (!textIds.contains(edge.sourceNodeId)) _role(edge.wireRole),
  };
}

Set<InputRole> supportedImageRoles(ProviderCapabilities? caps) => {
  if ((caps?.maxRefImages ?? 0) > 0) InputRole.reference,
  if (caps?.supportsFirstFrame ?? false) InputRole.firstFrame,
  if (caps?.supportsLastFrame ?? false) InputRole.lastFrame,
};

/// 检查器和生成按同一顺序、同一组输入口解析。
List<InputResolution> resolveCanvasInputs({
  required Iterable<CanvasInputEdge> incoming,
  required Iterable<CanvasNode> nodes,
  required ProviderCapabilities? caps,
}) => InputResolver.resolve(
  incoming: incoming.map((edge) => (
    sourceNodeId: edge.sourceNodeId,
    role: _role(edge.wireRole),
  )),
  nodes: nodes.map(CanvasInputNode.new),
  supportedRoles: supportedImageRoles(caps),
);
