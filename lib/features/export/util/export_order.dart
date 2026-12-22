// EX-1′：导出对话框的默认排序 = narrative 链序。
//
// 旧行为是按 position.x 升序（"分镜从左到右"）。那在用户规规矩矩横排时对，
// 一旦画布纵向分支或重排就错——而叙事顺序早就用 narrative 边显式表达了。
//
// 为什么不能把 video result 节点直接丢给 orderByNarrativeChain：result 节点挂
// 在 config/shot 节点下（sourceNodeId），**自己不在 narrative 链上**。按 result
// 集合建链一条边都找不到，排序会静默退化成 position.x——看起来"能跑"，实际
// 这张卡等于没做。正确路径是先按链排 config/shot 节点，再经 artifacts util
// 映射到各自最新产物。

import '../../canvas/models/canvas_edge.dart';
import '../../canvas/models/canvas_node.dart';
import '../../canvas/util/node_artifacts.dart';
import '../../storyboard/util/shot_sources.dart';

/// 顶栏入口 / 命令面板 / 对话框共用的过滤：role==result、type==video、
/// videoUrl 非空、canvasId 非空——与 `ExportController.export` 的输入条件一致，
/// 消除「列表可见但导出时静默丢弃」的错位。
List<CanvasNode> exportableVideoNodes(List<CanvasNode> nodes) => <CanvasNode>[
      for (final n in nodes)
        if (n.role == NodeRole.result &&
            n.type == CanvasNodeType.video &&
            n.videoUrl != null &&
            n.canvasId != null)
          n,
    ];

/// 按 narrative 链序给可导出的 video result 节点排序。
///
/// - 链上每个节点吐出它名下**全部** video 产物，新→旧成组
/// - 首帧视频随镜头成组，选中组在前，备选组紧随
/// - 链外的产物（源节点不在链上、或源节点已删）按 position.x 追加在后面
/// - 画布没有任何 narrative 边时，结果等价于旧的 position.x 升序
///
/// **只排序，不收窄候选集**：同一镜重跑多次产生的旧 take 照样列出。它们默认
/// 不勾选（BOARD 194 起默认勾选 = 每镜当前 take〔固定的 ?? 最新〕，见
/// `export_take_selection.dart`），但仍留在列表里可手动勾回——「哪些行可选」
/// 和「哪些行默认勾上」是两件事，这里只管前者加排序。
List<CanvasNode> orderVideoNodesForExport({
  required List<CanvasNode> allNodes,
  required List<CanvasEdge> edges,
}) =>
    resolveVideoExportOrder(allNodes: allNodes, edges: edges).videoNodes;

/// [orderVideoNodesForExport] 的完整结果，导出对话框三样都要：
/// - `videoNodes`：展示序（即 [orderVideoNodesForExport] 的返回值）；
/// - `candidatesInCanvasOrder`：同一批产物的画布原序，判「每镜当前 take」用它——缺 created_at 时按候选
///   列表逆序判新旧，展示序已重排过；
/// - `alternateSourceIds`：本镜备选的配置 id——某镜 `firstFrameConfigIds` 里非首项、且没被别的镜选中的
///   配置（被后镜选中的算后镜的首选，照常勾），默认整组不勾。
({
  List<CanvasNode> videoNodes,
  List<CanvasNode> candidatesInCanvasOrder,
  Set<String> alternateSourceIds,
}) resolveVideoExportOrder({
  required List<CanvasNode> allNodes,
  required List<CanvasEdge> edges,
}) {
  final exportable = exportableVideoNodes(allNodes);
  if (exportable.isEmpty) {
    return (
      videoNodes: exportable,
      candidatesInCanvasOrder: exportable,
      alternateSourceIds: const <String>{},
    );
  }

  final sources = resolveShotSources(nodes: allNodes, edges: edges);
  final grouped = <String>{};
  final chosen = <String>{};
  for (final shot in sources.shots.values) {
    final ids = shot.firstFrameConfigIds;
    if (ids.isEmpty) continue;
    grouped.addAll(ids);
    chosen.add(ids.first);
  }
  final alternateSourceIds = grouped.difference(chosen);

  final ordered = <CanvasNode>[];
  final taken = <String>{};
  void addTakes(String sourceId) {
    for (final artifact in resultsFor(sourceNodeId: sourceId, nodes: exportable)) {
      if (!taken.add(artifact.id)) continue;
      ordered.add(artifact);
    }
  }

  for (final node in sources.order) {
    if (!grouped.contains(node.id)) addTakes(node.id);
    final ids = sources.shots[node.id]?.firstFrameConfigIds;
    if (ids == null || ids.isEmpty) continue;
    addTakes(ids.first);
    // 备选若被后镜选中，留在后镜的镜位。
    for (final id in ids.skip(1)) {
      if (alternateSourceIds.contains(id)) addTakes(id);
    }
  }

  // 够不到的产物不能丢——少一条就是导出少一镜。按 position.x 追加。
  final rest = [
    for (final n in exportable)
      if (!taken.contains(n.id)) n,
  ]..sort((a, b) {
      final byX = a.position.dx.compareTo(b.position.dx);
      return byX != 0 ? byX : a.id.compareTo(b.id);
    });

  ordered.addAll(rest);
  return (
    videoNodes: ordered,
    candidatesInCanvasOrder: exportable,
    alternateSourceIds: alternateSourceIds,
  );
}
