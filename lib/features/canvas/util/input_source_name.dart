import '../models/canvas_node.dart';

/// 无标题的产物沿用配置卡的名称和类型。
CanvasNode? inputNameNode(
  CanvasNode? source,
  Map<String, CanvasNode> byId, {
  CanvasNode? result,
}) {
  final config = byId[(result ?? source)?.sourceNodeId];
  for (final node in [source, config, result]) {
    if (node == null) continue;
    final label = node.label.trim();
    if (label.isNotEmpty) return label == node.label ? node : node.copyWith(label: label);
  }
  final fallback = config ?? source ?? result;
  return fallback == null || fallback.label.isEmpty ? fallback : fallback.copyWith(label: '');
}
