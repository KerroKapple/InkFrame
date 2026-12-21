// SB-6 播放清单构建。
//
// 最要紧的一条是「折叠」：`_generateImageFromNotes` 建出来的真实拓扑是
// shot ──narrative──> image config ──sourceNodeId──> image result，
// 即 config 节点也在链上。不折叠的话一条 3 镜分镜会播成 6 条（每镜先占位
// 再出图）。这是当前把图接进分镜链的唯一入口，所以它不是边角情况。

import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/storyboard/models/sequence_shot.dart';
import 'package:inkframe/features/storyboard/util/sequence_builder.dart';

CanvasNode _shot(
  String id, {
  String? notes,
  int? durationMs,
  double x = 0,
  String? pinned,
}) =>
    CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.shot,
      canvasId: 'c1',
      position: Offset(x, 0),
      typeConfig: <String, Object?>{
        'shot_notes': ?notes,
        'duration_ms': ?durationMs,
        'pinned_result_id': ?pinned,
      },
    );

CanvasNode _imageConfig(String id, {String? prompt, String? pinned}) => CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.image,
      canvasId: 'c1',
      typeConfig: <String, Object?>{'prompt': ?prompt, 'pinned_result_id': ?pinned},
    );

CanvasNode _imageResult(
  String id, {
  required String source,
  String? url,
  DateTime? createdAt,
}) =>
    CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.image,
      role: NodeRole.result,
      canvasId: 'c1',
      sourceNodeId: source,
      createdAt: createdAt,
      typeConfig: <String, Object?>{'image_url': url ?? '$id.png'},
    );

CanvasNode _videoConfig(String id, {String? pinned}) => CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.video,
      canvasId: 'c1',
      typeConfig: <String, Object?>{'pinned_result_id': ?pinned},
    );

CanvasEdge _frame(String from, String to, {EdgeRole role = EdgeRole.firstFrame}) =>
    CanvasEdge(
      id: '$from-$to',
      canvasId: 'c1',
      sourceNodeId: from,
      targetNodeId: to,
      edgeType: EdgeType.data,
      role: role,
    );

CanvasNode _videoResult(
  String id, {
  required String source,
  int? durationMs,
  DateTime? createdAt,
}) =>
    CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.video,
      role: NodeRole.result,
      canvasId: 'c1',
      sourceNodeId: source,
      createdAt: createdAt,
      typeConfig: <String, Object?>{
        'video_url': '$id.mp4',
        'duration_ms': ?durationMs,
      },
    );

CanvasEdge _narr(String id, String s, String t, {int sortOrder = 0}) =>
    CanvasEdge(
      id: id,
      canvasId: 'c1',
      sourceNodeId: s,
      targetNodeId: t,
      edgeType: EdgeType.narrative,
      sortOrder: sortOrder,
    );

List<String> _ids(List<SequenceShot> s) => s.map((e) => e.nodeId).toList();

void main() {
  group('首帧视频', () {
    final still = [
      _imageConfig('c', pinned: 'old'),
      _imageResult('old', source: 'c', createdAt: DateTime.utc(2024)),
      _imageResult('new', source: 'c', createdAt: DateTime.utc(2025)),
    ];

    for (final from in ['c', 'old', 'new']) {
      test('借图后从 $from 接视频，只播固定的成片一次', () {
        final seq = buildSequence(
          nodes: [
            _shot('s', notes: 'dawn', durationMs: 5000),
            ...still,
            _videoConfig('v', pinned: 'pin'),
            _videoResult('pin', source: 'v', durationMs: 8123, createdAt: DateTime.utc(2024)),
            _videoResult('latest', source: 'v', createdAt: DateTime.utc(2025)),
          ],
          edges: [_narr('e', 's', 'c'), _frame(from, 'v')],
        );
        expect(_ids(seq), ['s']);
        expect(seq.single.kind, SequenceArtifactKind.video);
        expect(seq.single.artifactNodeId, 'pin');
        expect(seq.single.relativePath, 'pin.mp4');
        expect(seq.single.durationMs, 8123);
        expect(seq.single.notes, 'dawn');
      });
    }

    test('自有图按当前首帧、当前视频时间、配置 id 依次择优', () {
      final nodes = [
        ...still,
        _shot('end', notes: 'end'),
        _videoConfig('other'),
        _videoResult('recent', source: 'other', createdAt: DateTime.utc(2026)),
        _videoConfig('p', pinned: 'pin'),
        _videoResult('pin', source: 'p', createdAt: DateTime.utc(2023)),
        _videoResult('unused', source: 'p', createdAt: DateTime.utc(2027)),
        _videoConfig('b'),
        _videoResult('b1', source: 'b', createdAt: DateTime.utc(2025)),
        _videoConfig('a'),
        _videoResult('z1', source: 'a', createdAt: DateTime.utc(2025)),
      ];
      final edges = [
        _narr('e', 'c', 'end'),
        _frame('new', 'other'),
        _frame('c', 'p'),
        _frame('c', 'b'),
        _frame('old', 'a'),
        _frame('new', 'a'),
      ];
      for (final order in [edges, edges.reversed.toList()]) {
        final seq = buildSequence(nodes: nodes, edges: order);
        expect(seq.first.nodeId, 'c');
        expect(seq.first.artifactNodeId, 'z1');
        expect(_ids(seq), isNot(contains('a')));
      }
    });

    test('链上视频自成一镜，两个关键帧争用的链外视频归前镜', () {
      final seq = buildSequence(
        nodes: [
          ...still,
          _imageConfig('d'),
          _imageResult('d1', source: 'd'),
          _videoConfig('v'),
          _videoResult('clip', source: 'v', createdAt: DateTime.utc(2024)),
          _videoConfig('own'),
          _videoResult('own1', source: 'own', createdAt: DateTime.utc(2025)),
        ],
        edges: [
          _narr('e1', 'c', 'd'),
          _narr('e2', 'd', 'own'),
          _frame('c', 'own'),
          _frame('d', 'v'),
          _frame('c', 'v'),
        ],
      );
      expect(_ids(seq), ['c', 'd', 'own']);
      expect(seq.map((s) => s.artifactNodeId), ['clip', 'd1', 'own1']);
    });

    test('纯环按位置兜底时，先遇到的视频也只播一次，有时间戳的优先', () {
      final seq = buildSequence(
        nodes: [
          ...still,
          _shot('end', x: 100),
          _videoResult('end1', source: 'end'),
          _videoConfig('v').copyWith(position: const Offset(-100, 0)),
          _videoResult('clip', source: 'v', createdAt: DateTime.utc(2024)),
          _videoConfig('a').copyWith(position: const Offset(200, 0)),
          _videoResult('undated', source: 'a'),
        ],
        edges: [
          _narr('e1', 'c', 'end'),
          _narr('e2', 'end', 'c'),
          _frame('c', 'a'),
          _frame('c', 'v'),
        ],
      );
      expect(_ids(seq), ['c', 'end', 'a']);
      expect(seq.map((s) => s.artifactNodeId), ['clip', 'end1', 'undated']);
    });

    test('未完成、跨画布、非首帧和间接连接都不抢镜，已有视频不替换', () {
      final nodes = [
        ...still,
        _shot('video'),
        _videoResult('original', source: 'video'),
        _videoConfig('busy'),
        _videoResult('pending', source: 'busy').copyWith(typeConfig: const {}),
        _imageConfig('middle'),
        _imageResult('mid', source: 'middle'),
        _videoConfig('foreign').copyWith(canvasId: 'c2'),
        _videoResult('far', source: 'foreign').copyWith(canvasId: 'c2'),
        _videoConfig('wrong'),
        _videoResult('wrong1', source: 'wrong', createdAt: DateTime.utc(2027)),
        _videoConfig('v'),
        _videoResult('clip', source: 'v'),
      ];
      final edges = [
        _narr('e', 'video', 'c'),
        _frame('video', 'v'),
        _frame('c', 'busy'),
        _frame('c', 'missing'),
        _frame('c', 'foreign'),
        _frame('c', 'wrong', role: EdgeRole.reference),
        _frame('old', 'wrong', role: EdgeRole.lastFrame),
        const CanvasEdge(
          id: 'generation',
          canvasId: 'c1',
          sourceNodeId: 'c',
          targetNodeId: 'wrong',
          edgeType: EdgeType.generationSource,
          role: EdgeRole.firstFrame,
        ),
        _frame('c', 'middle'),
        _frame('mid', 'wrong'),
      ];
      expect(buildSequence(nodes: nodes, edges: edges).take(2).map((s) => s.artifactNodeId),
          ['original', 'old']);
      final seq = buildSequence(nodes: nodes, edges: [...edges, _frame('new', 'v')]);
      expect(seq.take(2).map((s) => s.artifactNodeId), ['original', 'clip']);
      expect(seq.singleWhere((s) => s.nodeId == 'middle').artifactNodeId, 'mid');
      expect(_ids(seq), isNot(contains('v')));
    });
  });

  group('buildSequence', () {
    test('空输入 → 空清单', () {
      expect(buildSequence(nodes: const [], edges: const []), isEmpty);
    });

    test('真实拓扑折叠：shot→config→result 每镜只出一条,产物挂在 shot 上', () {
      // 这正是「用本镜备注生成图像」建出来的形状。
      final nodes = [
        _shot('s1', notes: 'dawn ridge'),
        _shot('s2', notes: 'rope bridge', x: 300),
        _imageConfig('cfg1', prompt: 'dawn ridge'),
        _imageConfig('cfg2', prompt: 'rope bridge'),
        _imageResult('r1', source: 'cfg1'),
        _imageResult('r2', source: 'cfg2'),
      ];
      final edges = [
        _narr('e1', 's1', 's2', sortOrder: 0),
        _narr('e2', 's1', 'cfg1', sortOrder: 1),
        _narr('e3', 's2', 'cfg2', sortOrder: 1),
      ];

      final seq = buildSequence(nodes: nodes, edges: edges);

      expect(_ids(seq), ['s1', 's2'], reason: 'config 节点被折叠,不单独成镜');
      expect(seq[0].kind, SequenceArtifactKind.image);
      expect(seq[0].relativePath, 'r1.png');
      expect(seq[1].relativePath, 'r2.png');
    });

    test('直接挂在 shot 上的产物同样识别（无中间 config 节点）', () {
      final nodes = [
        _shot('s1', notes: 'x'),
        _imageResult('r1', source: 's1'),
      ];
      final seq = buildSequence(nodes: nodes, edges: const []);
      expect(_ids(seq), ['s1']);
      expect(seq.single.relativePath, 'r1.png');
    });

    test('无产物的镜显 notes 占位,并照样计时', () {
      final nodes = [_shot('s1', notes: 'not generated yet')];
      final seq = buildSequence(nodes: nodes, edges: const []);

      expect(seq.single.kind, SequenceArtifactKind.none);
      expect(seq.single.notes, 'not generated yet');
      expect(seq.single.durationMs, kDefaultShotDurationMs);
    });

    test('既无产物也无 notes 的节点被跳过', () {
      final nodes = [_shot('s1'), _shot('s2', notes: 'has notes', x: 300)];
      expect(_ids(buildSequence(nodes: nodes, edges: const [])), ['s2']);
    });

    test('result 节点不独立成镜', () {
      // 孤儿 result（source 指向已删节点）也不该冒出来当一镜。
      final nodes = [
        _shot('s1', notes: 'x'),
        _imageResult('orphan', source: 'gone'),
      ];
      expect(_ids(buildSequence(nodes: nodes, edges: const [])), ['s1']);
    });

    test('时长：shot 的 duration_ms 优先于默认值', () {
      final nodes = [_shot('s1', notes: 'x', durationMs: 5000)];
      expect(buildSequence(nodes: nodes, edges: const []).single.durationMs,
          5000);
    });

    test('时长：视频产物的真实时长压过 shot 的预期时长', () {
      final nodes = [
        _shot('s1', notes: 'x', durationMs: 5000),
        _videoResult('v1', source: 's1', durationMs: 8123),
      ];
      final shot = buildSequence(nodes: nodes, edges: const []).single;
      expect(shot.kind, SequenceArtifactKind.video);
      expect(shot.durationMs, 8123);
    });

    test('时长：视频缺真实时长 → 退回 shot 预期 → 再退默认', () {
      final withShot = buildSequence(
        nodes: [
          _shot('s1', notes: 'x', durationMs: 5000),
          _videoResult('v1', source: 's1'),
        ],
        edges: const [],
      ).single;
      expect(withShot.durationMs, 5000);

      final bare = buildSequence(
        nodes: [_shot('s2', notes: 'x'), _videoResult('v2', source: 's2')],
        edges: const [],
      ).single;
      expect(bare.durationMs, kDefaultShotDurationMs);
    });

    test('时长：0 / 负数 / 非 int 一律当缺失——否则那一镜永远停不下来', () {
      for (final bad in <Object?>[0, -1, '5000', null]) {
        final node = CanvasNode(
          id: 's1',
          label: 's1',
          type: CanvasNodeType.shot,
          canvasId: 'c1',
          typeConfig: <String, Object?>{
            'shot_notes': 'x',
            'duration_ms': bad,
          },
        );
        expect(
          buildSequence(nodes: [node], edges: const []).single.durationMs,
          kDefaultShotDurationMs,
          reason: 'duration_ms=$bad 应回退默认值',
        );
      }
    });

    test('同一镜多次重跑 → 取最新产物（按 created_at,不是列表序末位）', () {
      final nodes = [
        _shot('s1', notes: 'x'),
        _videoResult('newer',
            source: 's1', createdAt: DateTime.utc(2026, 8, 7)),
        _videoResult('older',
            source: 's1', createdAt: DateTime.utc(2026, 1, 1)),
      ];
      expect(
        buildSequence(nodes: nodes, edges: const []).single.relativePath,
        'newer.mp4',
      );
    });

    test('顺序跟随 narrative 链,与 position.x 无关', () {
      final nodes = [
        _shot('s1', notes: 'a', x: 900),
        _shot('s2', notes: 'b', x: 500),
        _shot('s3', notes: 'c', x: 100),
      ];
      final edges = [_narr('e1', 's1', 's2'), _narr('e2', 's2', 's3')];
      expect(_ids(buildSequence(nodes: nodes, edges: edges)),
          ['s1', 's2', 's3']);
    });

    test('借用只发生一次：两个 shot 不会抢同一个 config 的产物', () {
      final nodes = [
        _shot('s1', notes: 'a'),
        _shot('s2', notes: 'b', x: 300),
        _imageConfig('cfg', prompt: 'shared'),
        _imageResult('r', source: 'cfg'),
      ];
      // 两个 shot 都连向同一个 config。
      final edges = [
        _narr('e1', 's1', 'cfg'),
        _narr('e2', 's2', 'cfg'),
        _narr('e3', 's1', 's2', sortOrder: 5),
      ];

      final seq = buildSequence(nodes: nodes, edges: edges);
      final withArtifact =
          seq.where((s) => s.relativePath != null).toList();
      expect(withArtifact, hasLength(1), reason: '产物只能归一镜');
      expect(seq.every((s) => s.nodeId != 'cfg'), isTrue,
          reason: 'config 被消费后不该再单独成镜');
    });

    test('canvasId 跟着产物走（解析绝对路径要用）', () {
      final nodes = [
        _shot('s1', notes: 'x'),
        _imageResult('r1', source: 's1'),
      ];
      expect(buildSequence(nodes: nodes, edges: const []).single.canvasId,
          'c1');
    });

    test('配置固定了旧 take → 这一镜播旧 take', () {
      final nodes = [
        _shot('s1', notes: 'x', pinned: 'old'),
        _imageResult('new', source: 's1', createdAt: DateTime.utc(2026, 8, 7)),
        _imageResult('old', source: 's1', createdAt: DateTime.utc(2026, 8, 1)),
      ];
      final seq = buildSequence(nodes: nodes, edges: const []);
      expect(seq.single.relativePath, 'old.png');
      expect(seq.single.artifactNodeId, 'old');
    });

    test('借后继配置产物时同样用它的当前 take', () {
      // shot 自己没产物，借链上后继 cfg 的——cfg 固定了旧 take，借来的就是旧 take。
      final nodes = [
        _shot('s1', notes: 'x'),
        _imageConfig('cfg', prompt: 'p', pinned: 'old'),
        _imageResult('new', source: 'cfg', createdAt: DateTime.utc(2026, 8, 7)),
        _imageResult('old', source: 'cfg', createdAt: DateTime.utc(2026, 8, 1)),
      ];
      final edges = [_narr('e1', 's1', 'cfg')];
      final seq = buildSequence(nodes: nodes, edges: edges);
      expect(_ids(seq), ['s1']);
      expect(seq.single.relativePath, 'old.png');
      expect(seq.single.artifactNodeId, 'old');
    });
  });
}
