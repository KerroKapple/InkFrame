// 画廊的派生信息（纯函数，全部从 GalleryGraph 上算）：
//   - galleryItemKey：产物的稳定 key（选中集 / 网格 key 共用）
//   - GalleryItemMeta：名称 / providerId / 是否在叙事链上 / 序列序号 / 提示词 / 运镜 / 关键帧来源
//   - GalleryLineageRow：血缘 · 当前线（分镜文本 → 关键帧来源 → 当前项），被弃分支只折成 +N
//
// 「当前线」「已入序列」不是存储字段，是从叙事链推出来的（用户拍板 2026-09-22）。
import 'package:flutter/foundation.dart';

import '../../canvas/models/canvas_edge.dart';
import '../../../core/models/shot_language.dart';
import '../../canvas/models/canvas_node.dart';
import '../../canvas/models/canvas_node_take.dart';
import '../../canvas/util/node_artifacts.dart';
import '../../storyboard/models/sequence_shot.dart';
import '../../storyboard/util/sequence_builder.dart';
import '../models/gallery_graph.dart';
import '../models/gallery_item.dart';

String galleryItemKey(GalleryItem item) =>
    '${item.canvasId}|${item.relativePath}|${item.slotIndex}';

/// 一条关键帧 / 参考输入：角色 + 上游 config 节点显示名。
@immutable
class GalleryKeyframeRef {
  const GalleryKeyframeRef({required this.role, required this.sourceLabel});
  final EdgeRole role;
  final String sourceLabel;
}

@immutable
class GalleryItemMeta {
  const GalleryItemMeta({
    required this.label,
    this.providerId,
    this.onNarrativeChain = false,
    this.sequenceIndex,
    this.prompt,
    this.cameraName,
    this.shotLanguage = ShotLanguage.empty,
    this.keyframes = const <GalleryKeyframeRef>[],
    this.baseStylePrefix = '',
    this.configNodeId,
  });

  static const GalleryItemMeta empty = GalleryItemMeta(label: '');

  /// 源 config 节点的 label；批量 slot 追加「 #n」。为空时由界面回落到类型名。
  final String label;
  final String? providerId;
  final bool onNarrativeChain;
  /// 在序列播放清单里的序号（1 起）；不在序列里为 null。
  final int? sequenceIndex;
  final String? prompt;
  final String? cameraName;
  /// P3 镜头语言四字段（源 config 的 type_config）；全空时界面不出「镜头语言」行。
  final ShotLanguage shotLanguage;
  final List<GalleryKeyframeRef> keyframes;
  final String baseStylePrefix;
  final String? configNodeId;
}

enum GalleryLineageKind { shotText, input, current }

@immutable
class GalleryLineageRow {
  const GalleryLineageRow({
    required this.kind,
    required this.name,
    this.role,
    this.thumbRelativePath,
    this.thumbCanvasId,
    this.resultCount = 0,
    this.sequenceIndex,
  });

  final GalleryLineageKind kind;
  final String name;
  /// [kind] == input 时的边角色。
  final EdgeRole? role;
  final String? thumbRelativePath;
  final String? thumbCanvasId;
  /// 该 config 一共有多少个成功产物；> 1 时显示「从 N 个结果中选定」，其余折成「+N-1 分支」。
  final int resultCount;
  final int? sequenceIndex;

  int get branches => resultCount > 1 ? resultCount - 1 : 0;
}

/// 项目内所有画布的派生索引：叙事链成员 + 序列清单（一次算，按画布缓存）。
@immutable
class GalleryIndex {
  const GalleryIndex._(this._chain, this._sequence);

  factory GalleryIndex.build(GalleryGraph graph) {
    final Map<String, Set<String>> chain = <String, Set<String>>{};
    final Map<String, List<SequenceShot>> sequence = <String, List<SequenceShot>>{};
    for (final GalleryCanvasInfo c in graph.canvases) {
      final List<CanvasNode> nodes = graph.nodesOf(c.id);
      final List<CanvasEdge> edges = graph.edgesOf(c.id);
      final Set<String> ids = <String>{for (final CanvasNode n in nodes) n.id};
      final Set<String> members = <String>{};
      for (final CanvasEdge e in edges) {
        if (e.edgeType != EdgeType.narrative) continue;
        if (!ids.contains(e.sourceNodeId) || !ids.contains(e.targetNodeId)) continue;
        members..add(e.sourceNodeId)..add(e.targetNodeId);
      }
      chain[c.id] = members;
      // buildSequence 会把走不到的有产物节点追加在链尾（预览要能播）；「已入序列」
      // 只认真正在叙事链上的那些镜——否则每个产物都算已入序列，这个标记就没意义了。
      sequence[c.id] = <SequenceShot>[
        for (final SequenceShot s in buildSequence(nodes: nodes, edges: edges))
          if (members.contains(s.nodeId)) s,
      ];
      // 镜头用到的首帧视频没有叙事边，也算已入链（与 SequenceLens.unchainedCount 同口径）。
      for (final SequenceShot s in sequence[c.id]!) {
        members.addAll(s.memberConfigIds);
      }
    }
    return GalleryIndex._(chain, sequence);
  }

  final Map<String, Set<String>> _chain;
  final Map<String, List<SequenceShot>> _sequence;

  bool onChain(String canvasId, String configNodeId) =>
      _chain[canvasId]?.contains(configNodeId) ?? false;

  int? sequenceIndexOf(String canvasId, String relativePath) {
    final List<SequenceShot>? shots = _sequence[canvasId];
    if (shots == null) return null;
    for (int i = 0; i < shots.length; i++) {
      if (shots[i].relativePath == relativePath) return i + 1;
    }
    return null;
  }
}

/// 产物的 config 节点：result 节点走 sourceNodeId，批量 slot 的 nodeId 本身就是 config。
CanvasNode? galleryConfigNodeOf(GalleryGraph graph, GalleryItem item) {
  final Map<String, CanvasNode> byId = <String, CanvasNode>{
    for (final CanvasNode n in graph.nodesOf(item.canvasId)) n.id: n,
  };
  final CanvasNode? node = byId[item.nodeId];
  if (node == null) return null;
  if (node.role == NodeRole.result) {
    final String? src = node.sourceNodeId;
    return src == null ? null : byId[src];
  }
  return node;
}

GalleryItemMeta galleryMetaFor(GalleryGraph graph, GalleryIndex index, GalleryItem item) {
  final CanvasNode? config = galleryConfigNodeOf(graph, item);
  if (config == null) return GalleryItemMeta.empty;
  final Map<String, CanvasNode> byId = <String, CanvasNode>{
    for (final CanvasNode n in graph.nodesOf(item.canvasId)) n.id: n,
  };
  final List<GalleryKeyframeRef> keyframes = <GalleryKeyframeRef>[
    for (final CanvasEdge e in _inputsOf(graph, item.canvasId, config.id))
      if (byId[e.sourceNodeId] != null)
        GalleryKeyframeRef(role: e.role, sourceLabel: byId[e.sourceNodeId]!.label),
  ];
  return GalleryItemMeta(
    label: item.slotIndex == null ? config.label : '${config.label} #${item.slotIndex! + 1}',
    providerId: _providerIdOf(config),
    onNarrativeChain: index.onChain(item.canvasId, config.id),
    sequenceIndex: index.sequenceIndexOf(item.canvasId, item.relativePath),
    prompt: config.promptText,
    cameraName: config.cameraName,
    shotLanguage: config.shotLanguage,
    keyframes: keyframes,
    baseStylePrefix: graph.canvas(item.canvasId)?.baseStylePrefix ?? '',
    configNodeId: config.id,
  );
}

/// 血缘 · 当前线：分镜文本 → 各关键帧 / 参考输入 → 当前项。
List<GalleryLineageRow> galleryLineageFor(
  GalleryGraph graph,
  GalleryIndex index,
  GalleryItem item,
) {
  final CanvasNode? config = galleryConfigNodeOf(graph, item);
  if (config == null) return const <GalleryLineageRow>[];
  final List<CanvasNode> nodes = graph.nodesOf(item.canvasId);
  final Map<String, CanvasNode> byId = <String, CanvasNode>{for (final CanvasNode n in nodes) n.id: n};
  final List<GalleryLineageRow> rows = <GalleryLineageRow>[];

  // 1. 叙事前驱（分镜文本）。
  final List<CanvasNode> preds = <CanvasNode>[
    for (final CanvasEdge e in graph.edgesOf(item.canvasId))
      if (e.edgeType == EdgeType.narrative && e.targetNodeId == config.id && byId[e.sourceNodeId] != null)
        byId[e.sourceNodeId]!,
  ]..sort((a, b) => a.id.compareTo(b.id));
  for (final CanvasNode p in preds) {
    rows.add(GalleryLineageRow(kind: GalleryLineageKind.shotText, name: p.label));
  }

  // 2. 关键帧 / 参考输入：上游 config 选定的那份产物。
  for (final CanvasEdge e in _inputsOf(graph, item.canvasId, config.id)) {
    final CanvasNode? u = byId[e.sourceNodeId];
    if (u == null) continue;
    final _Chosen chosen = _chosenArtifactOf(graph, nodes, u);
    rows.add(GalleryLineageRow(
      kind: GalleryLineageKind.input,
      role: e.role,
      name: chosen.label,
      thumbRelativePath: chosen.thumbPath,
      thumbCanvasId: item.canvasId,
      resultCount: chosen.count,
    ));
  }

  // 3. 当前项：同 config 的其余产物折成分支。
  final GalleryItemMeta meta = galleryMetaFor(graph, index, item);
  rows.add(GalleryLineageRow(
    kind: GalleryLineageKind.current,
    name: meta.label,
    thumbRelativePath: item.thumbnailRelativePath ?? (item.kind == GalleryItemKind.image ? item.relativePath : null),
    thumbCanvasId: item.canvasId,
    resultCount: _artifactCountOf(graph, nodes, config),
    sequenceIndex: meta.sequenceIndex,
  ));
  return rows;
}

// ── 内部 ─────────────────────────────────────────────────────────────────────

String? _providerIdOf(CanvasNode config) {
  final Object? v = config.typeConfig['provider_id'];
  return v is String && v.isNotEmpty ? v : null;
}

/// 进入 config 的 data 边，按角色（起始帧 → 结束帧 → 参考）再 sortOrder 排。
List<CanvasEdge> _inputsOf(GalleryGraph graph, String canvasId, String configId) {
  int rank(EdgeRole r) => switch (r) {
        EdgeRole.firstFrame => 0,
        EdgeRole.lastFrame => 1,
        EdgeRole.reference => 2,
      };
  final List<CanvasEdge> l = <CanvasEdge>[
    for (final CanvasEdge e in graph.edgesOf(canvasId))
      if (e.edgeType == EdgeType.data && e.targetNodeId == configId) e,
  ];
  l.sort((a, b) {
    final int r = rank(a.role).compareTo(rank(b.role));
    if (r != 0) return r;
    final int s = a.sortOrder.compareTo(b.sortOrder);
    return s != 0 ? s : a.id.compareTo(b.id);
  });
  return l;
}

/// 一个 config 名下的全部批量 slot。
///
/// **batch_results.node_id 存的是 result 节点 id，不是 config 节点 id**
/// （见 GenerationController 预建 slot 那段：`batchResults.create(nodeId: rNode, …)`）。
/// 所以要先经 result 节点中转一层——直接 `graph.slotsOf(config.id)` 永远是空，
/// 「转正后画廊跟着变」那条线会静默失效（P4 修）。
/// 注意不能借 [resultsFor]：它要求产物 url 非空，而批量的 result 节点在转正之前
/// 正是「有行、无 url」的容器，会被整个跳过。
/// 这个 config 名下的全部 result 容器，**新→旧**。
///
/// 不能借 [resultsFor]：它要求产物 url 非空，而批量的 result 节点在转正之前正是
/// 「有行、无 url」的容器，会被整个跳过。排序规则照抄它（created_at 降序，缺戳的
/// 垫底并整体反转）——列表原序是 `z_index ASC, created_at ASC`，主序是 z_index，
/// 用户把某个 result 节点拖到最上层就会改变它在列表里的位置。
List<CanvasNode> _resultContainersOf(List<CanvasNode> nodes, CanvasNode config) {
  final List<CanvasNode> stamped = <CanvasNode>[];
  final List<CanvasNode> unstamped = <CanvasNode>[];
  for (final CanvasNode n in nodes) {
    if (n.role != NodeRole.result || n.sourceNodeId != config.id) continue;
    (n.createdAt == null ? unstamped : stamped).add(n);
  }
  stamped.sort((CanvasNode a, CanvasNode b) => b.createdAt!.compareTo(a.createdAt!));
  return <CanvasNode>[...stamped, ...unstamped.reversed];
}

List<GalleryBatchSlot> _slotsOfConfig(
  GalleryGraph graph,
  List<CanvasNode> nodes,
  CanvasNode config,
) =>
    <GalleryBatchSlot>[
      for (final CanvasNode n in _resultContainersOf(nodes, config)) ...graph.slotsOf(n.id),
    ];

/// 这个 config 一共产出多少份产物。
///
/// 批量的 result 节点是个容器（转正后才持有某一张），它本身不算一份——否则
/// 4 张的批量会数成 1 + 4 = 5。所以：**带 slot 的 result 节点按它的 slot 数计，
/// 不带 slot 的按 1 计**。
int _artifactCountOf(GalleryGraph graph, List<CanvasNode> nodes, CanvasNode config) {
  int n = 0;
  for (final CanvasNode r in nodes) {
    if (r.role != NodeRole.result || r.sourceNodeId != config.id) continue;
    final int slots = graph.slotsOf(r.id).length;
    // 带 slot 的 result 节点是容器，本身不算一份；不带 slot 的按有没有 url 计。
    n += slots > 0 ? slots : ((r.imageUrl != null || r.videoUrl != null) ? 1 : 0);
  }
  return n;
}

class _Chosen {
  const _Chosen({required this.label, required this.thumbPath, required this.count});
  final String label;
  final String? thumbPath;
  final int count;
}

/// 上游 config「选定」的产物：先看固定，再看 promoted slot（名后缀 #n），否则当前 take。
///
/// 1. 配置节点固定了某个 take（`pinned_result_id`）且它仍是活的产物（[currentResultFor]
///    认它：在 [_resultContainersOf] 的容器里、有产物 url）→ 选它：它自己的 slot 里有
///    promoted 就写「名 #n」、缩略用那格的 outputUrl，否则写名、缩略用它的 thumbnail / image。
/// 2. 没固定 / 固定的已不在：promoted 在 DB 上没有唯一约束，单选语义由
///    BatchResultsController.promote 维持——但它只清**同一个 result 节点**内的旧标记。同一
///    config 重跑过就会有两个容器，两边各自转正就有两行 promoted。所以这里取的是**最新容器**
///    上的那一个：跟「否则用当前 take（此时就是最新的）」同一口径，也跟检查器里挂着「当前」
///    徽标的那一格一致。
_Chosen _chosenArtifactOf(GalleryGraph graph, List<CanvasNode> nodes, CanvasNode u) {
  final int count = _artifactCountOf(graph, nodes, u);
  final String? pin = u.pinnedResultId;
  final CanvasNode? current = currentResultFor(sourceNodeId: u.id, nodes: nodes, pinnedResultId: pin);
  if (pin != null && current != null && current.id == pin) {
    for (final GalleryBatchSlot s in graph.slotsOf(current.id)) {
      if (s.promoted) {
        return _Chosen(label: '${u.label} #${s.slotIndex + 1}', thumbPath: s.outputUrl, count: count);
      }
    }
    return _Chosen(label: u.label, thumbPath: current.thumbnailUrl ?? current.imageUrl, count: count);
  }
  for (final GalleryBatchSlot s in _slotsOfConfig(graph, nodes, u)) {
    if (s.promoted) {
      return _Chosen(label: '${u.label} #${s.slotIndex + 1}', thumbPath: s.outputUrl, count: count);
    }
  }
  return _Chosen(
    label: u.label,
    thumbPath: current?.thumbnailUrl ?? current?.imageUrl,
    count: count,
  );
}
