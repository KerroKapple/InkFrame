import '../../../core/db/columns.dart';
import '../../../core/db/row_reader.dart';
import '../../../core/interfaces/unit_of_work.dart';
import '../models/canvas_node.dart';
import 'create_menu_model.dart';

/// 按删除前的画布保留存活目标的图片或视频输入。撤销令牌只记实际软删的边。
Future<Map<String, List<String>>> softDeleteNodesWithEdges(
  RepositoryScope scope,
  Iterable<String> nodeIds,
  List<CanvasNode> nodes,
) async {
  final deleting = nodeIds.toSet();
  final byId = {for (final node in nodes) node.id: node};
  final seen = <String>{};
  final planned = <String, List<String>>{};
  for (final id in deleting) {
    final outgoing = await scope.edges.listOutgoing(id);
    final incoming = await scope.edges.listIncoming(id);
    final source = byId[id];
    // 重复删除时来源可能已不在画布上，仍保留上次留下的输入。
    late final keepsInputs = source == null ||
        source.type == CanvasNodeType.video ||
        sourceCarriesImage(source, nodes);
    final mine = <String>[];
    for (final r in outgoing) {
      final target = r.reqId(EdgeCol.targetNodeId);
      if (r[EdgeCol.edgeType] == 'data' &&
          !deleting.contains(target) &&
          byId.containsKey(target) &&
          keepsInputs) {
        continue;
      }
      final eid = r.reqId(EdgeCol.id);
      if (seen.add(eid)) mine.add(eid);
    }
    for (final r in incoming) {
      final eid = r.reqId(EdgeCol.id);
      if (seen.add(eid)) mine.add(eid);
    }
    planned[id] = mine;
  }
  // 先列完并去重，再删边和节点。
  for (final edgeIds in planned.values) {
    for (final eid in edgeIds) {
      await scope.edges.softDelete(eid);
    }
  }
  for (final id in planned.keys) {
    await scope.nodes.softDelete(id);
  }
  return planned;
}
