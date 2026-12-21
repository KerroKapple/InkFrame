// 节点 → 产物的查找（EX-1′ 首建，SB-6 序列预览消费）。
//
// 画布上一个 config/shot 节点可以被重跑很多次，每次落一个 result 节点。
// 「这一镜现在是哪张图/哪段视频」= 该节点的**当前 take** = 固定的 ?? 最新的：
// 配置节点 type_config.pinned_result_id 指向的产物还在候选里就用它，否则用名下
// **最新**的那个 result（[currentResultFor]）。全仓「这一镜用哪张」只认这一个判官——
// 序列播放 / 交付计划、导出默认勾选、画廊血缘、⌘K 镜头组、左栏大纲、新建菜单都走它。
// 固定的产物被软删后 listByCanvas 不再返回它，判据自然回落最新；撤销删除后又找得到、
// 自然回来——所以删产物时不清 pinned_result_id。
//
// 关键陷阱：`NodeRepository.listByCanvas` 的 ORDER BY 是
// `z_index ASC, created_at ASC`，**主序是 z_index**——用户把某个节点拖到最上层
// 就会改变它在列表里的位置。所以「取最新」绝不能取候选里的列表序末位，必须
// 按 created_at 比。判据与数据入边共用 core 的 currentTakeFor。

import '../../../core/graph/input_resolver.dart';
import '../models/canvas_node.dart';
import '../models/canvas_node_take.dart';

/// 保留原节点，供画布筛选和返回。
class CanvasInputNode extends InputNode {
  CanvasInputNode(this.node)
      : super(
          id: node.id,
          isResult: node.role == NodeRole.result,
          sourceNodeId: node.sourceNodeId,
          createdAt: node.createdAt,
          pinnedResultId: node.pinnedResultId,
          imageUrl: node.imageUrl,
          videoUrl: node.videoUrl,
          text: _textOf(node),
        );

  final CanvasNode node;

  static String? _textOf(CanvasNode node) {
    if (node.type != CanvasNodeType.text) return null;
    final text = node.textContent?.trim();
    return text == null || text.isEmpty ? node.label.trim() : text;
  }
}

// 只为本组建视图，避免逐镜查找时反复解析整张画布的 type_config。
Iterable<CanvasInputNode> _viewsFor(String id, List<CanvasNode> nodes) => nodes
    .where((n) => n.id == id || n.sourceNodeId == id)
    .map(CanvasInputNode.new);

/// 取 [sourceNodeId] 名下的全部 result 产物，**新→旧**排序。
///
/// 候选条件：`sourceNodeId` 匹配 + `role == result` + 产物 url 非空
/// （图片看 image_url、视频看 video_url，两者都空视为「生成中/失败」的占位节点）。
/// [accept] 可再收窄（EX-1′ 只要 video）。
///
/// 时间戳缺失的排在有时间戳的之后，组内按**候选列表逆序**——本地乐观新增
/// 的节点尚未落库、天然没有 created_at，这条路径要能出确定结果。
List<CanvasNode> resultsFor({
  required String sourceNodeId,
  required List<CanvasNode> nodes,
  bool Function(CanvasNode node)? accept,
}) =>
    takesFor<CanvasInputNode>(
      sourceNodeId: sourceNodeId,
      nodes: _viewsFor(sourceNodeId, nodes),
      accept: accept == null ? null : (n) => accept(n.node),
    ).map((n) => n.node).toList();

/// 取 [sourceNodeId] 的**当前 take**：固定的（仍在 [resultsFor] 的候选里）?? 最新的；
/// 没有产物则 null。没有固定时就是 [resultsFor] 的头一个。
///
/// 固定的必须满足 [resultsFor] 的全部候选条件（role == result、sourceNodeId 相符、
/// 产物 url 非空、过 [accept]）——固定 id 指向别的配置的产物 / 配置节点 / 生成中或
/// 失败的占位 / 被 [accept] 刷掉的产物、或已被软删（不在 [nodes] 里）时一律回落最新，
/// 绝不返回「错误的那张」。
///
/// [pinnedResultId] 不给时，在 [nodes] 里按 id == [sourceNodeId] 找配置节点读它的
/// 固定 id；调用方手里的 [nodes] 不含配置节点（分桶 / 只给候选）时必须显式传。
/// 显式传了就不再去 [nodes] 里找。
CanvasNode? currentResultFor({
  required String sourceNodeId,
  required List<CanvasNode> nodes,
  bool Function(CanvasNode node)? accept,
  String? pinnedResultId,
}) =>
    currentTakeFor<CanvasInputNode>(
      sourceNodeId: sourceNodeId,
      nodes: _viewsFor(sourceNodeId, nodes),
      accept: accept == null ? null : (n) => accept(n.node),
      pinnedResultId: pinnedResultId,
    )?.node;
