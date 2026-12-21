import '../../../core/constants/take_keys.dart';
import '../../../core/models/gen_inputs.dart';
import '../models/canvas_edge.dart';
import '../models/canvas_node.dart';
import 'take_numbers.dart';

typedef ResultInputSource = ({
  EdgeRole role,
  String name,
  CanvasNode? target,
  int? takeNumber,
  bool imageChanged,
});

/// 只按快照找图，画布提供现存节点的名称、编号和定位目标。
List<ResultInputSource> resultInputSources(CanvasNode result, List<CanvasNode> nodes) {
  final snapshot = result.typeConfig[TakeKeys.genInputs];
  if (snapshot is! Map) return const [];
  final sources = snapshot[GenInputsKeys.sources];
  if (sources is! List || sources.isEmpty) return const [];

  late final byId = {for (final node in nodes) node.id: node};
  late final numbers = takeNumbersOn(nodes);
  final rows = <ResultInputSource>[];
  for (final raw in sources) {
    final input = GenInputSource.fromJson(raw);
    if (input == null) continue;
    final path = (input.resolvedPath ?? input.imageUrl)?.replaceAll(r'\', '/');
    if (path == null || path.trim().isEmpty) continue;
    final role = EdgeRole.values.where((r) => CanvasEdgeMapping.roleToDb(r) == input.role).firstOrNull;
    if (role == null) continue;

    // 旧快照只认直接接入的产物，不从配置猜当时的 take。
    final target = byId[input.resolvedResultId ?? input.nodeId];
    if (target != null && (target.role != NodeRole.result || target.type != CanvasNodeType.image)) {
      continue;
    }
    final source = byId[input.sourceNodeId];
    final name = [source?.label, byId[target?.sourceNodeId]?.label, target?.label]
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .firstOrNull;

    // 新快照相对项目，旧快照和节点路径相对画布。
    final image = target?.imageUrl?.replaceAll(r'\', '/');
    final current = image == null || input.resolvedPath == null
        ? image
        : 'canvases/${target?.canvasId ?? result.canvasId}/$image';
    rows.add((
      role: role,
      name: name ?? path.split('/').last,
      target: target,
      takeNumber: target == null ? null : numbers[target.id],
      imageChanged: target != null && current != path,
    ));
  }
  return rows;
}
