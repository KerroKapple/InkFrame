// EX-1′：导出对话框默认序 = narrative 链序。
//
// 为什么不能直接把 video result 节点丢给 orderByNarrativeChain：result 节点
// 挂在 config 节点下（sourceNodeId），**自己不在 narrative 链上**——按 result
// 集合建链会一条边都找不到，排序直接退化成 position.x。正确路径是先按链排
// config/shot 节点，再经 artifacts util 映射到各自最新产物。

import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/models/canvas_node_take.dart';
import 'package:inkframe/features/export/util/export_order.dart';
import 'package:inkframe/features/export/util/export_take_selection.dart';
import 'package:inkframe/features/storyboard/util/shot_sources.dart';

CanvasNode _shot(String id, {double x = 0}) => CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.shot,
      canvasId: 'c1',
      projectId: 'p1',
      position: Offset(x, 0),
    );

CanvasNode _video(
  String id, {
  required String? source,
  double x = 0,
  DateTime? createdAt,
}) =>
    CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.video,
      role: NodeRole.result,
      canvasId: 'c1',
      projectId: 'p1',
      sourceNodeId: source,
      createdAt: createdAt,
      position: Offset(x, 0),
      typeConfig: <String, Object?>{'video_url': '$id.mp4'},
    );

CanvasEdge _narr(String id, String s, String t) => CanvasEdge(
      id: id,
      canvasId: 'c1',
      sourceNodeId: s,
      targetNodeId: t,
      edgeType: EdgeType.narrative,
    );

List<String> _ids(List<CanvasNode> ns) => ns.map((n) => n.id).toList();

CanvasNode _image(String id, String source, int year) => CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.image,
      role: NodeRole.result,
      canvasId: 'c1',
      sourceNodeId: source,
      createdAt: DateTime.utc(year),
      typeConfig: <String, Object?>{'image_url': '$id.png'},
    );

CanvasEdge _frame(String source, String target) => CanvasEdge(
      id: '$source-$target',
      canvasId: 'c1',
      sourceNodeId: source,
      targetNodeId: target,
      edgeType: EdgeType.data,
      role: EdgeRole.firstFrame,
    );

void main() {
  group('orderVideoNodesForExport', () {
    test('IN-1 IN-2 借图的镜位先排选中视频全组，再排备选；移动卡片不改序和默认勾选', () {
      final nodes = [
        _shot('s1'),
        _shot('s2'),
        _shot('end').copyWith(type: CanvasNodeType.video),
        _video('end1', source: 'end', createdAt: DateTime.utc(2030)),
        _shot('c').copyWith(type: CanvasNodeType.image),
        _image('old', 'c', 2024),
        _image('now', 'c', 2025),
        _shot('v').copyWith(
          type: CanvasNodeType.video,
          typeConfig: const {'pinned_result_id': 'pin'},
        ),
        _video('pin', source: 'v', createdAt: DateTime.utc(2025)),
        _video('latest', source: 'v', createdAt: DateTime.utc(2026)),
        _shot('alt').copyWith(type: CanvasNodeType.video),
        _video('alt1', source: 'alt', createdAt: DateTime.utc(2023)),
        _video('alt2', source: 'alt', createdAt: DateTime.utc(2024)),
        _shot('other').copyWith(type: CanvasNodeType.video),
        _video('other1', source: 'other', createdAt: DateTime.utc(2027)),
        _shot('loose').copyWith(type: CanvasNodeType.video),
        _video('loose1', source: 'loose'),
        _video('orphan', source: 'gone'),
      ];
      final edges = [
        // 深度优先先走到 end，借图的 s1 在 c 之前。
        _narr('e1', 's1', 's2'),
        _narr('e2', 's2', 'end'),
        _narr('e3', 's1', 'c'),
        _frame('c', 'end'),
        _frame('old', 'other'),
        _frame('c', 'alt'),
        _frame('now', 'v'),
        _frame('c', 'v'),
        _frame('c', 'loose').copyWith(role: EdgeRole.lastFrame),
      ];
      for (final direction in [1.0, -1.0]) {
        final moved = [
          for (final (i, node) in nodes.indexed)
            node.copyWith(position: Offset(direction * i, 0)),
        ];
        final order = resolveVideoExportOrder(allNodes: moved, edges: edges);
        final ordered = order.videoNodes;
        expect(order.alternateSourceIds, {'alt', 'other'});
        expect(_ids(ordered), [
          'latest', 'pin', 'alt2', 'alt1', 'other1', 'end1', 'loose1', 'orphan',
        ]);
        expect(_ids(ordered), unorderedEquals(_ids(exportableVideoNodes(nodes))));
        expect(
          currentTakeNodeIds(
            order.candidatesInCanvasOrder,
            pinnedBySource: pinnedResultIdsBySource(moved),
            alternateSourceIds: order.alternateSourceIds,
          ),
          {'pin', 'end1', 'loose1', 'orphan'},
        );
      }
    });

    test('IN-3 前镜的备选若被后镜选中，跟随后镜且只导出一次', () {
      final nodes = [
        _shot('c').copyWith(type: CanvasNodeType.image),
        _image('c1', 'c', 2024),
        _shot('middle'),
        _video('between', source: 'middle'),
        _shot('d').copyWith(type: CanvasNodeType.image),
        _image('d1', 'd', 2024),
        _shot('v').copyWith(type: CanvasNodeType.video),
        _video('first', source: 'v', createdAt: DateTime.utc(2025)),
        _shot('shared').copyWith(type: CanvasNodeType.video),
        _video('last', source: 'shared', createdAt: DateTime.utc(2024)),
      ];
      final edges = [
        _narr('a', 'c', 'middle'),
        _narr('b', 'middle', 'd'),
        _frame('c', 'shared'),
        _frame('c', 'v'),
        _frame('d', 'shared'),
        _frame('d', 'v'),
      ];
      final order = resolveVideoExportOrder(allNodes: nodes, edges: edges);
      expect(_ids(order.videoNodes), ['first', 'between', 'last']);
      expect(order.alternateSourceIds, isEmpty);
      expect(
        currentTakeNodeIds(
          order.candidatesInCanvasOrder,
          alternateSourceIds: order.alternateSourceIds,
        ),
        {'first', 'between', 'last'},
      );
    });

    test('IN-4 IN-5 默认勾选与链上播放产物、链外当前 take 和孤儿的并集一致', () {
      final nodes = [
        _shot('key').copyWith(type: CanvasNodeType.image),
        _image('oldStill', 'key', 2024),
        _image('still', 'key', 2025),
        _shot('alt').copyWith(type: CanvasNodeType.video),
        _video('alt1', source: 'alt'),
        _shot('main').copyWith(type: CanvasNodeType.video),
        _video('main1', source: 'main'),
        _video('main2', source: 'main'),
        _shot('chain').copyWith(type: CanvasNodeType.video),
        _video('old', source: 'chain', createdAt: DateTime.utc(2024)),
        _video('new', source: 'chain', createdAt: DateTime.utc(2025)),
        _shot('loose').copyWith(type: CanvasNodeType.video),
        _video('loose1', source: 'loose', createdAt: DateTime.utc(2024)),
        _video('loose2', source: 'loose', createdAt: DateTime.utc(2025)),
        _video('orphan', source: null),
      ];
      final edges = [
        _narr('n', 'key', 'chain'),
        _frame('oldStill', 'alt'),
        _frame('still', 'main'),
      ];
      final shots = resolveShotSources(nodes: nodes, edges: edges).shots;
      expect(shots['key']!.firstFrameConfigIds, ['main', 'alt']);
      expect(shots['key']!.artifact!.id, 'main2');
      final order = resolveVideoExportOrder(allNodes: nodes, edges: edges);
      expect(
        currentTakeNodeIds(
          order.candidatesInCanvasOrder,
          alternateSourceIds: order.alternateSourceIds,
        ),
        {
          shots['key']!.artifact!.id,
          shots['chain']!.artifact!.id,
          'loose2',
          'orphan',
        },
      );
    });

    test('无 narrative 边 → 退回 position.x 升序（与旧行为一致）', () {
      final nodes = [
        _shot('s1'),
        _video('v2', source: 's1', x: 900),
        _video('v1', source: 's1', x: 100),
      ];
      expect(_ids(orderVideoNodesForExport(allNodes: nodes, edges: const [])),
          ['v1', 'v2']);
    });

    test('有链时按链序,压过 position.x', () {
      // 三镜的产物在画布上刻意左右颠倒摆放：链序 s1→s2→s3,x 却是 3、2、1。
      final nodes = [
        _shot('s1', x: 0),
        _shot('s2', x: 300),
        _shot('s3', x: 600),
        _video('v1', source: 's1', x: 900),
        _video('v2', source: 's2', x: 500),
        _video('v3', source: 's3', x: 100),
      ];
      final edges = [_narr('e1', 's1', 's2'), _narr('e2', 's2', 's3')];

      expect(_ids(orderVideoNodesForExport(allNodes: nodes, edges: edges)),
          ['v1', 'v2', 'v3']);
    });

    test('一个 shot 多次重跑 → take 成组跟在该镜位置,新的在前', () {
      // 候选集不收窄（旧 take 照样列出；默认勾不勾是另一件事,见
      // export_take_selection_test.dart）,这里只保证它们挨着自己那一镜、
      // 且最新的排前面——而不是散落到列表末尾。
      final nodes = [
        _shot('s1'),
        _shot('s2', x: 300),
        _video('v1', source: 's1'),
        _video('v2old', source: 's2', createdAt: DateTime.utc(2026, 1, 1)),
        _video('v2new', source: 's2', createdAt: DateTime.utc(2026, 8, 7)),
      ];
      final edges = [_narr('e1', 's1', 's2')];

      final out = _ids(orderVideoNodesForExport(allNodes: nodes, edges: edges));
      expect(out, ['v1', 'v2new', 'v2old']);
    });

    test('链外的孤立产物排在链上产物之后,内部按 position.x', () {
      final nodes = [
        _shot('s1'),
        _shot('s2', x: 300),
        _video('chain1', source: 's1', x: 999),
        _video('chain2', source: 's2', x: 998),
        _video('loose2', source: 'nobody', x: 50),
        _video('loose1', source: 'nobody2', x: 10),
      ];
      final edges = [_narr('e1', 's1', 's2')];

      expect(_ids(orderVideoNodesForExport(allNodes: nodes, edges: edges)),
          ['chain1', 'chain2', 'loose1', 'loose2']);
    });

    test('只出可导出的 video result——config / image / 无 url 一律不进', () {
      final nodes = [
        _shot('s1'),
        _video('ok', source: 's1'),
        const CanvasNode(
          id: 'img',
          label: 'img',
          type: CanvasNodeType.image,
          role: NodeRole.result,
          canvasId: 'c1',
          projectId: 'p1',
          sourceNodeId: 's1',
          typeConfig: <String, Object?>{'image_url': 'a.png'},
        ),
        const CanvasNode(
          id: 'nourl',
          label: 'nourl',
          type: CanvasNodeType.video,
          role: NodeRole.result,
          canvasId: 'c1',
          projectId: 'p1',
          sourceNodeId: 's1',
          typeConfig: <String, Object?>{},
        ),
        const CanvasNode(
          id: 'nocanvas',
          label: 'nocanvas',
          type: CanvasNodeType.video,
          role: NodeRole.result,
          projectId: 'p1',
          sourceNodeId: 's1',
          typeConfig: <String, Object?>{'video_url': 'x.mp4'},
        ),
      ];
      expect(_ids(orderVideoNodesForExport(allNodes: nodes, edges: const [])),
          ['ok']);
    });

    test('不重复输出：一个产物即便被多条路径够到也只出现一次', () {
      final nodes = [
        _shot('s1'),
        _shot('s2', x: 300),
        _video('shared', source: 's1'),
      ];
      // s1→s2 与 s2→s1 构成环,遍历会两次经过 s1 附近。
      final edges = [_narr('e1', 's1', 's2'), _narr('e2', 's2', 's1')];

      final out = _ids(orderVideoNodesForExport(allNodes: nodes, edges: edges));
      expect(out, ['shared']);
    });

    test('空输入 → 空输出', () {
      expect(orderVideoNodesForExport(allNodes: const [], edges: const []),
          isEmpty);
    });
  });
}
