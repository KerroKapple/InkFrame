// 空白处左拖平移，修饰键加左拖或右拖框选。右键单击与框选共用点击容差。
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/models/style_lane.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_lanes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_selection_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_tool_mode.dart';
import 'package:inkframe/features/canvas/providers/lane_collapse_controller.dart';
import 'package:inkframe/features/canvas/providers/link_mode_controller.dart';
import 'package:inkframe/features/canvas/providers/selected_edge_controller.dart';
import 'package:inkframe/features/canvas/util/canvas_extent.dart';
import 'package:inkframe/features/canvas/util/canvas_zoom.dart';
import 'package:inkframe/features/canvas/util/edge_hit_test.dart';
import 'package:inkframe/features/canvas/util/lane_geometry.dart';
import 'package:inkframe/features/canvas/util/viewport_focus.dart';
import 'package:inkframe/features/canvas/widgets/canvas_shortcuts.dart';
import 'package:inkframe/features/canvas/widgets/canvas_view.dart';
import 'package:inkframe/features/canvas/widgets/create_node_menu.dart';
import 'package:inkframe/features/canvas/widgets/lane_title_bar.dart';
import 'package:inkframe/features/canvas/widgets/marquee_layer.dart';
import 'package:inkframe/features/notifications/providers/toast_service_provider.dart';
import 'package:inkframe/features/shell/models/shell_state.dart';
import 'package:inkframe/features/shell/providers/shell_controller.dart';

import '../../../_harness/fake_canvas.dart';
import '../../../_harness/fake_toast_service.dart';
import '../../../_harness/test_app.dart';

// 卡片（命中矩形一律是 kNodeCardSize 224×191）。初始相机把世界原点放在视口 (0, 64)：
// 都往右下偏 100，左上外 20px 起拖还在视口里。
const CanvasNode _a = CanvasNode(
  id: 'a',
  label: 'Node A',
  type: CanvasNodeType.text,
  canvasId: 'c1',
  position: Offset(100, 100),
);
const CanvasNode _b = CanvasNode(
  id: 'b',
  label: 'Node B',
  type: CanvasNodeType.text,
  canvasId: 'c1',
  position: Offset(400, 100),
);
const CanvasNode _c = CanvasNode(
  id: 'c',
  label: 'Node C',
  type: CanvasNodeType.text,
  canvasId: 'c1',
  position: Offset(400, 500),
);

/// 泳道 L1 里的卡（L1 折叠时看不见）。
const CanvasNode _d = CanvasNode(
  id: 'd',
  label: 'Node D',
  type: CanvasNodeType.text,
  canvasId: 'c1',
  laneId: 'L1',
  position: Offset(700, 100),
);

/// 视口（1200 宽）右外侧的卡：贴边自动平移才框得进来。
const CanvasNode _e = CanvasNode(
  id: 'e',
  label: 'Node E',
  type: CanvasNodeType.text,
  canvasId: 'c1',
  position: Offset(1300, 100),
);

const List<CanvasNode> _abc = <CanvasNode>[_a, _b, _c];

/// 两条横向泳道（从世界原点起，各厚 400）。
const List<StyleLane> _twoLanes = <StyleLane>[
  StyleLane(id: 'L1', canvasId: 'c1', label: 'L1', size: 400),
  StyleLane(id: 'L2', canvasId: 'c1', label: 'L2', size: 400, sortOrder: 1),
];

class _Lanes extends CanvasLanesController {
  _Lanes(this.seed);
  final List<StyleLane> seed;

  @override
  Future<List<StyleLane>> build(String canvasId) async => seed;

  /// 标题栏拖动落下时的重排请求；测试里不写库，只记下来。
  static final List<List<String>> reorderCalls = <List<String>>[];

  @override
  Future<void> reorderLanes(List<String> orderedIds) async {
    reorderCalls.add(orderedIds);
  }
}

class _Edges extends CanvasEdgesController {
  _Edges(this.seed);
  final List<CanvasEdge> seed;

  @override
  Future<List<CanvasEdge>> build(String canvasId) async => seed;
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<CanvasNode> nodes = _abc,
  List<StyleLane> lanes = const <StyleLane>[],
  List<CanvasEdge> edges = const <CanvasEdge>[],
}) async {
  await pumpInkApp(
    tester,
    const Scaffold(body: CanvasShortcuts(isActive: true, child: CanvasView())),
    overrides: <Override>[
      shellControllerProvider.overrideWith(
        () => ShellNavigator(initial: const ShellState(canvasId: 'c1')),
      ),
      canvasNodesControllerProvider.overrideWith(() => FakeNodesController(nodes)),
      canvasEdgesControllerProvider.overrideWith(() => _Edges(edges)),
      canvasLanesControllerProvider.overrideWith(() => _Lanes(lanes)),
      canvasLaneDirectionProvider('c1')
          .overrideWith((_) async => LaneDirection.horizontal),
      fileResolverServiceProvider.overrideWithValue(StubFileResolver()),
      toastServiceProvider.overrideWithValue(RecordingToastService()),
    ],
    surfaceSize: const Size(1200, 800),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(CanvasView)));
}

Matrix4 _camera(WidgetTester tester) => tester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!
    .value
    .clone();

/// 舞台坐标 → 屏幕（全局）坐标：过当前相机。
Offset _stageToScreen(WidgetTester tester, Offset stage) =>
    tester.getTopLeft(find.byType(InteractiveViewer)) +
    MatrixUtils.transformPoint(_camera(tester), stage);

/// 世界坐标 → 屏幕（全局）坐标（无道的卡 / 缩放 1 时与卡片画出来的位置一致）。
Offset _screen(WidgetTester tester, Offset world) =>
    _stageToScreen(tester, world + kStageOrigin);

Set<String> _selection(ProviderContainer c) =>
    c.read(canvasSelectionControllerProvider('c1'));

void _select(ProviderContainer c, Set<String> ids) =>
    c.read(canvasSelectionControllerProvider('c1').notifier).replace(ids);

final Finder _frame = find.byKey(MarqueeLayer.frameKey);
final Finder _grabbing = find.byWidgetPredicate(
  (w) => w is MouseRegion && w.cursor == SystemMouseCursors.grabbing,
);

Finder _inMarquee(String text) =>
    find.descendant(of: find.byType(MarqueeLayer), matching: find.text(text));

/// 先挪 3px，超过视口平移阈值，未到左键拖动阈值。
Offset _nudge(Offset from, Offset to) {
  final Offset d = to - from;
  return from + d / d.distance * 3;
}

/// 鼠标在 [from] 按下（[buttons]），先挪 3px、再经中点到 [to]；[beforeRelease] 在松手前跑，然后松手。
Future<void> _mouseDrag(
  WidgetTester tester,
  Offset from,
  Offset to, {
  int buttons = kPrimaryMouseButton,
  Future<void> Function()? beforeRelease,
}) async {
  final TestGesture g = await tester.startGesture(
    from,
    kind: PointerDeviceKind.mouse,
    buttons: buttons,
  );
  await g.moveTo(_nudge(from, to));
  await g.moveTo(Offset.lerp(from, to, 0.5)!);
  await g.moveTo(to);
  await tester.pump();
  if (beforeRelease != null) await beforeRelease();
  await g.up();
  await g.removePointer();
  await tester.pumpAndSettle();
}

/// 按下后拖到 [to]，不松手。
Future<TestGesture> _mouseHold(
  WidgetTester tester,
  Offset from,
  Offset to, {
  int buttons = kSecondaryMouseButton,
}) async {
  final TestGesture g = await tester.startGesture(
    from,
    kind: PointerDeviceKind.mouse,
    buttons: buttons,
  );
  addTearDown(g.removePointer);
  await g.moveTo(_nudge(from, to));
  await g.moveTo(to);
  await tester.pump();
  return g;
}

void main() {
  testWidgets('IN-1 IN-2 放大后左拖空白：相机跟随全部屏幕位移，保留选中', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'c'});
    final InteractiveViewer viewer = tester.widget(find.byType(InteractiveViewer));
    viewer.transformationController!.value = zoomedTransform(
      current: _camera(tester),
      factor: 2,
      viewportSize: tester.getSize(find.byType(InteractiveViewer)),
    );
    await tester.pump();
    final Offset from = _screen(tester, const Offset(700, 350));
    const Offset delta = Offset(-80, 60);

    await _mouseDrag(tester, from, from + delta, beforeRelease: () async {
      expect(_grabbing, findsOneWidget);
      expect(_frame, findsNothing);
      expect(_selection(c), <String>{'c'});
      expect(_screen(tester, const Offset(700, 350)), from + delta);
    });

    expect(_grabbing, findsNothing);
    expect(_selection(c), <String>{'c'});
    expect(_screen(tester, const Offset(700, 350)), from + delta);
  });

  testWidgets('IN-1 IN-3 左键按下后才按 Shift 仍平移，取消时恢复光标', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'c'});
    const Offset point = Offset(80, 80);
    final Offset from = _screen(tester, point);
    final TestGesture g = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
    addTearDown(g.removePointer);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await g.moveBy(const Offset(70, 70));
    await tester.pump();
    expect(_screen(tester, point), from + const Offset(70, 70));
    expect(_grabbing, findsOneWidget);
    expect(_frame, findsNothing);

    await g.cancel();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(_grabbing, findsNothing);
    expect(_selection(c), <String>{'c'});
  });

  testWidgets('IN-4 右拖空白框住 a、b：替换选中，相机不动，不开菜单', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'c'});
    final Matrix4 before = _camera(tester);

    await _mouseDrag(
      tester,
      _screen(tester, const Offset(80, 80)), // a 左上外 20px
      _screen(tester, const Offset(450, 150)), // b 右下内侧
      buttons: kSecondaryMouseButton,
    );

    expect(_selection(c), <String>{'a', 'b'});
    expect(_camera(tester), before);
    expect(find.byKey(CanvasMenuKeys.blankMenu), findsNothing);
  });

  testWidgets('IN-4 右拖中出框与「已选 2」；松手框消失、选中保留', (tester) async {
    final ProviderContainer c = await _pump(tester);
    final TestGesture g = await _mouseHold(
      tester,
      _screen(tester, const Offset(80, 80)),
      _screen(tester, const Offset(450, 150)),
    );

    expect(_frame, findsOneWidget);
    expect(_inMarquee('2 selected'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(MarqueeLayer.chipKey), matching: find.text('2 selected')),
      findsOneWidget,
    );

    await g.up();
    await tester.pump();
    expect(_frame, findsNothing);
    expect(find.byKey(MarqueeLayer.chipKey), findsNothing);
    expect(_selection(c), <String>{'a', 'b'});
  });

  testWidgets('IN-4 右拖只碰到一角也选中（Q1-A）', (tester) async {
    final ProviderContainer c = await _pump(tester);
    // b = (400..624, 100..291)：框只压住它右下角 4×6 那一小块。
    await _mouseDrag(
      tester,
      _screen(tester, const Offset(700, 330)),
      _screen(tester, const Offset(620, 285)),
      buttons: kSecondaryMouseButton,
    );
    expect(_selection(c), <String>{'b'});
  });

  testWidgets('IN-3 Shift + 左拖加选', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'c'});
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await _mouseDrag(
      tester,
      _screen(tester, const Offset(80, 80)),
      _screen(tester, const Offset(150, 150)),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

    expect(_selection(c), <String>{'a', 'c'});
  });

  testWidgets('IN-3 IN-4 Windows：Ctrl + 左拖或右拖都反选', (tester) async {
    final ProviderContainer c = await _pump(tester);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      for (final int buttons in <int>[kPrimaryMouseButton, kSecondaryMouseButton]) {
        _select(c, <String>{'a', 'b'});
        await tester.pump();
        // 框住 b、c（不碰 a）。
        await _mouseDrag(
          tester,
          _screen(tester, const Offset(650, 250)),
          _screen(tester, const Offset(450, 520)),
          buttons: buttons,
        );
        expect(_selection(c), <String>{'a', 'c'});
        expect(find.byKey(CanvasMenuKeys.blankMenu), findsNothing);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('IN-1 IN-3 mac：⌘ + 左拖反选，Ctrl + 左拖平移', (tester) async {
    final ProviderContainer c = await _pump(tester);
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      _select(c, <String>{'a', 'b'});
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await _mouseDrag(
        tester,
        _screen(tester, const Offset(650, 250)),
        _screen(tester, const Offset(450, 520)),
      );
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      expect(_selection(c), <String>{'a', 'c'}, reason: 'mac 上 ⌘ 拖框是反选');

      _select(c, <String>{'a', 'b'});
      await tester.pump();
      final Matrix4 before = _camera(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await _mouseDrag(
        tester,
        _screen(tester, const Offset(650, 250)),
        _screen(tester, const Offset(450, 520)),
      );
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(_selection(c), <String>{'a', 'b'});
      expect(_camera(tester), isNot(before));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('IN-4 右拖到一半按下 Shift：不动指针也立即变加选', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'c'});
    await tester.pump();

    final TestGesture g = await _mouseHold(
      tester,
      _screen(tester, const Offset(80, 80)),
      _screen(tester, const Offset(150, 150)),
    );
    expect(_selection(c), <String>{'a'}, reason: '前提：不按键 = 替换');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(_selection(c), <String>{'a', 'c'}, reason: '按下 Shift 当场变加选，指针没动');
    expect(_inMarquee('2 selected'), findsOneWidget);

    await g.up();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(_selection(c), <String>{'a', 'c'});
  });

  testWidgets('IN-9 右拖中按 Esc 恢复选中，再按 Esc 才清空', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'c'});
    await tester.pump();

    final TestGesture g = await _mouseHold(
      tester,
      _screen(tester, const Offset(80, 80)),
      _screen(tester, const Offset(150, 150)),
    );
    expect(_selection(c), <String>{'a'}, reason: '前提：框盖住 a');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(_selection(c), <String>{'c'}, reason: 'Esc 恢复按下前的选中');
    expect(_frame, findsNothing);

    // 收框之后指针还按着：继续拖不重新起框，松手也不算点。
    await g.moveTo(_screen(tester, const Offset(450, 150)));
    await tester.pump();
    expect(_frame, findsNothing);
    expect(_selection(c), <String>{'c'});
    await g.up();
    await tester.pumpAndSettle();
    expect(_selection(c), <String>{'c'}, reason: '松手不算点空白，不清空');
    expect(find.byKey(CanvasMenuKeys.blankMenu), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(_selection(c), isEmpty, reason: '再按一次 Esc 才清空选中');
  });

  testWidgets('IN-9 右拖中指针被取消：与 Esc 一样恢复按下前的选中', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'c'});
    await tester.pump();

    final TestGesture g = await _mouseHold(
      tester,
      _screen(tester, const Offset(80, 80)),
      _screen(tester, const Offset(150, 150)),
    );
    expect(_selection(c), <String>{'a'});

    await g.cancel();
    await tester.pump();
    expect(_selection(c), <String>{'c'});
    expect(_frame, findsNothing);
  });

  testWidgets('IN-2 左键移动 3px，松手时才清空选中', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'a'});
    await tester.pump();
    final Matrix4 before = _camera(tester);

    final TestGesture g = await tester.startGesture(
      _screen(tester, const Offset(900, 600)),
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(g.removePointer);
    await g.moveBy(const Offset(3, 0));
    await tester.pump();
    expect(_frame, findsNothing);
    expect(_selection(c), <String>{'a'});
    expect(_camera(tester), before);

    await g.up();
    await tester.pumpAndSettle();
    expect(_selection(c), isEmpty);
    expect(_camera(tester), before);
  });

  testWidgets('IN-3 Shift + 左拖移动 5px 就起框，松开 Shift 仍在框选', (tester) async {
    await _pump(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    final TestGesture g = await tester.startGesture(
      _screen(tester, const Offset(900, 600)),
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(g.removePointer);
    await g.moveBy(const Offset(5, 0));
    await tester.pump();
    expect(_frame, findsOneWidget);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(_frame, findsOneWidget);

    await g.up();
    await tester.pumpAndSettle();
    expect(_frame, findsNothing);
  });

  testWidgets('IN-4 右键抬起时才报出挪动：完整框选，不开菜单', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'a'});
    await tester.pump();

    await tester.sendEventToBinding(PointerDownEvent(
      pointer: 71,
      device: 71,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
      position: _screen(tester, const Offset(700, 330)),
    ));
    await tester.sendEventToBinding(PointerUpEvent(
      pointer: 71,
      device: 71,
      kind: PointerDeviceKind.mouse,
      position: _screen(tester, const Offset(620, 285)),
    ));
    await tester.pumpAndSettle();

    expect(_selection(c), <String>{'b'}, reason: '框压住 b 的右下角；按点算的话会清空');
    expect(find.byKey(CanvasMenuKeys.blankMenu), findsNothing);
    expect(_frame, findsNothing);
  });

  testWidgets('IN-2 连线上左拖保留选中，单击才选中连线', (tester) async {
    final ProviderContainer c = await _pump(
      tester,
      edges: const <CanvasEdge>[
        CanvasEdge(
          id: 'e1',
          canvasId: 'c1',
          sourceNodeId: 'a',
          targetNodeId: 'b',
          edgeType: EdgeType.data,
        ),
      ],
    );
    _select(c, <String>{'c'});
    final Offset world = edgeMidpoint(source: _a, target: _b);
    final Offset start = _screen(tester, world);
    await _mouseDrag(tester, start, start + const Offset(50, 20));
    expect(_selection(c), <String>{'c'});
    expect(c.read(selectedEdgeControllerProvider('c1')), isNull);

    final Offset mid = _screen(tester, world);
    final TestGesture g = await tester.startGesture(mid, kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(1, 0));
    await g.up();
    await g.removePointer();
    await tester.pumpAndSettle();

    expect(c.read(selectedEdgeControllerProvider('c1')), 'e1');
  });

  for (final (drag, buttons, shift) in const [
    ('左拖', kPrimaryMouseButton, false),
    ('Shift + 左拖', kPrimaryMouseButton, true),
    ('右拖', kSecondaryMouseButton, false),
  ]) {
    testWidgets('IN-7 连线模式下 $drag 空白交给视口，退出后再由舞台接手', (tester) async {
      final ProviderContainer c = await _pump(tester);
      _select(c, <String>{'b'});
      c.read(linkModeControllerProvider('c1').notifier).start('a');
      await tester.pump();
      final Matrix4 before = _camera(tester);
      const Offset from = Offset(900, 600);
      const Offset to = Offset(980, 650);
      if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await _mouseDrag(
        tester,
        from,
        to,
        buttons: buttons,
        beforeRelease: () async {
          expect(_frame, findsNothing);
          expect(_grabbing, findsNothing);
        },
      );
      expect(_camera(tester), isNot(before));
      expect(_selection(c), <String>{'b'});
      expect(find.byKey(CanvasMenuKeys.blankMenu), findsNothing);

      c.read(linkModeControllerProvider('c1').notifier).cancel();
      await tester.pump();
      final bool pan = !shift && buttons == kPrimaryMouseButton;
      await _mouseDrag(
        tester,
        from,
        to,
        buttons: buttons,
        beforeRelease: () async {
          expect(pan ? _grabbing : _frame, findsOneWidget);
        },
      );
      if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    });
  }

  testWidgets('IN-4 右拖框不中折叠道里的卡', (tester) async {
    final ProviderContainer c = await _pump(
      tester,
      nodes: const <CanvasNode>[_a, _b, _c, _d],
      lanes: _twoLanes,
    );
    final List<({String id, double size})> slices = <({String id, double size})>[
      for (final StyleLane l in _twoLanes) (id: l.id, size: l.size),
    ];

    // d 在 L1 里：L1 是第一条道、从世界原点起，折叠前后它的渲染矩形都一样（缩放 1 时分道位移为 0）。
    Rect dRect(Set<String> collapsed) => nodeStageRect(
          node: _d,
          lanes: collapseLaneSlices(slices, collapsed),
          direction: LaneDirection.horizontal,
          transform: _camera(tester),
        );

    // 对照：没折叠时，同一个框框得中 d——框的几何是对的。
    final Rect open = dRect(const <String>{});
    await _mouseDrag(
      tester,
      _stageToScreen(tester, open.bottomRight + const Offset(30, 60)),
      _stageToScreen(tester, open.center),
      buttons: kSecondaryMouseButton,
    );
    expect(_selection(c), <String>{'d'}, reason: '前提：没折叠时框得中 d');

    c.read(laneCollapseProvider('c1').notifier).toggle('L1');
    await tester.pumpAndSettle();
    final Rect folded = dRect(const <String>{'L1'});
    await _mouseDrag(
      tester,
      _stageToScreen(tester, folded.bottomRight + const Offset(30, 60)),
      _stageToScreen(tester, folded.center),
      buttons: kSecondaryMouseButton,
    );
    expect(_selection(c), isNot(contains('d')), reason: '折叠道里的卡看不见，框不中');
  });

  testWidgets('IN-1 IN-4 IN-6 泳道底色左拖平移、右拖框选，标题栏仍能拖动', (tester) async {
    _Lanes.reorderCalls.clear();
    await _pump(tester, nodes: const <CanvasNode>[_a, _b, _c, _d], lanes: _twoLanes);

    // L1 的底色（世界 y 0..400），不压卡片、不压标题栏。
    const Offset point = Offset(1000, 250);
    final Offset from = _screen(tester, point);
    const Offset delta = Offset(-60, 40);
    await _mouseDrag(tester, from, from + delta);
    expect(_screen(tester, point), from + delta);

    await _mouseDrag(
      tester,
      _screen(tester, point),
      _screen(tester, const Offset(1060, 320)),
      buttons: kSecondaryMouseButton,
      beforeRelease: () async => expect(_frame, findsOneWidget, reason: '底色算空白：起框'),
    );
    expect(_frame, findsNothing);

    final Offset bar = tester.getCenter(find.byType(LaneTitleBar).first);
    await _mouseDrag(
      tester,
      bar,
      bar + const Offset(0, 80),
      beforeRelease: () async => expect(_frame, findsNothing, reason: '标题栏上起拖是拖泳道'),
    );
    expect(_frame, findsNothing);
    expect(_Lanes.reorderCalls, isNotEmpty, reason: '标题栏拖动落下走泳道重排');
  });

  testWidgets('IN-8 平移工具 / 按住空格时左键拖空白：仍是平移', (tester) async {
    final ProviderContainer c = await _pump(tester);

    c.read(canvasToolModeProvider('c1').notifier).pan();
    await tester.pump();
    Matrix4 before = _camera(tester);
    await _mouseDrag(
      tester,
      _screen(tester, const Offset(900, 600)),
      _screen(tester, const Offset(980, 650)),
      beforeRelease: () async => expect(_frame, findsNothing),
    );
    expect(_camera(tester), isNot(before), reason: '平移工具：拖的是画布');

    c.read(canvasToolModeProvider('c1').notifier).select();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    before = _camera(tester);
    await _mouseDrag(
      tester,
      _screen(tester, const Offset(900, 600)),
      _screen(tester, const Offset(980, 650)),
      beforeRelease: () async => expect(_frame, findsNothing),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(_camera(tester), isNot(before), reason: '按住空格：拖的是画布');
  });

  testWidgets('IN-4 IN-5 右拖刚超过点击容差就起框，回到原处也不开菜单', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'a'});
    final Matrix4 before = _camera(tester);
    final TestGesture g = await tester.startGesture(
      _screen(tester, const Offset(900, 600)),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    addTearDown(g.removePointer);
    final double slop = computePanSlop(PointerDeviceKind.mouse, null);
    await g.moveBy(Offset(slop, 0));
    await tester.pump();
    expect(_frame, findsNothing);
    expect(_selection(c), <String>{'a'});
    await g.moveBy(const Offset(0.5, 0));
    await tester.pump();
    expect(_frame, findsOneWidget);
    expect(_selection(c), isEmpty);
    await g.moveBy(Offset(-slop - 0.5, 0));
    await g.up();
    await tester.pumpAndSettle();
    expect(_camera(tester), before);
    expect(find.byKey(CanvasMenuKeys.blankMenu), findsNothing);
    expect(_frame, findsNothing);
  });

  testWidgets('IN-6 中键拖空白：相机平移、选中不变、不开菜单', (tester) async {
    final ProviderContainer c = await _pump(tester);
    _select(c, <String>{'a'});
    await tester.pump();
    final Matrix4 before = _camera(tester);

    await _mouseDrag(
      tester,
      _screen(tester, const Offset(900, 600)),
      _screen(tester, const Offset(980, 650)),
      buttons: kMiddleMouseButton,
      beforeRelease: () async => expect(_frame, findsNothing),
    );

    expect(_camera(tester), isNot(before), reason: '中键拖 = 平移');
    expect(_selection(c), <String>{'a'});
    expect(find.byKey(CanvasMenuKeys.blankMenu), findsNothing);
    expect(find.byKey(CanvasMenuKeys.createMenu), findsNothing);
  });

  testWidgets('触摸单指拖空白：仍平移（不起框）', (tester) async {
    await _pump(tester);
    final Matrix4 before = _camera(tester);
    final Offset from = _screen(tester, const Offset(900, 600));

    final TestGesture g = await tester.startGesture(from);
    await g.moveBy(const Offset(3, 0));
    await g.moveBy(const Offset(40, 20));
    await g.moveBy(const Offset(40, 20));
    await tester.pump();
    expect(_frame, findsNothing);
    await g.up();
    await tester.pumpAndSettle();

    expect(_camera(tester), isNot(before), reason: '触摸拖空白 = 平移');
    expect(_frame, findsNothing);
  });

  testWidgets('IN-9 Shift + 左拖贴边自动平移，框进视口外的卡 e', (tester) async {
    final ProviderContainer c = await _pump(tester, nodes: const <CanvasNode>[_a, _b, _c, _e]);
    final double txBefore = _camera(tester).getTranslation().x;

    final Offset from = _screen(tester, const Offset(700, 350));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    final TestGesture g = await _mouseHold(
      tester,
      from,
      _screen(tester, const Offset(1000, 200)),
      buttons: kPrimaryMouseButton,
    );
    // 视口 1200 宽：停在 x = 1196（离右缘 4）。
    final Offset edge = Offset(1196, _screen(tester, const Offset(0, 200)).dy);
    await g.moveTo(edge);
    await tester.pump();
    expect(_selection(c), isNot(contains('e')), reason: '前提：e 还在视口外、没被框到');

    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(_camera(tester).getTranslation().x, lessThan(txBefore), reason: '内容往左挪（相机往右看）');
    expect(_selection(c), contains('e'), reason: '框的当前角跟着指针换算进了新露出来的区域');

    await g.up();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
  });

  testWidgets('IN-6 双击空白仍开新建菜单', (tester) async {
    await _pump(tester);
    final Offset p = _screen(tester, const Offset(900, 600));
    final TestGesture mouse = await tester.startGesture(p, kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.up();
    await tester.pump(const Duration(milliseconds: 50));
    await mouse.down(p);
    await mouse.up();
    await tester.pumpAndSettle();

    expect(find.byKey(CanvasMenuKeys.createMenu), findsOneWidget);
  });
}
