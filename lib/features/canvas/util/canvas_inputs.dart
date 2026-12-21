import '../../../core/graph/input_resolver.dart';
import '../../../core/models/provider_capabilities.dart';
import '../models/canvas_node.dart';
import 'node_artifacts.dart';

/// 检查器和生成按同一顺序、同一组输入口解析。
List<InputResolution> resolveCanvasInputs({
  required Iterable<({String sourceNodeId, Object? wireRole})> incoming,
  required Iterable<CanvasNode> nodes,
  required ProviderCapabilities? caps,
}) => InputResolver.resolve(
  incoming: incoming.map((edge) => (
    sourceNodeId: edge.sourceNodeId,
    role: InputRole.values.firstWhere(
      (role) => role.wire == edge.wireRole,
      orElse: () => InputRole.reference,
    ),
  )),
  nodes: nodes.map(CanvasInputNode.new),
  supportedRoles: {
    if ((caps?.maxRefImages ?? 0) > 0) InputRole.reference,
    if (caps?.supportsFirstFrame ?? false) InputRole.firstFrame,
    if (caps?.supportsLastFrame ?? false) InputRole.lastFrame,
  },
);
