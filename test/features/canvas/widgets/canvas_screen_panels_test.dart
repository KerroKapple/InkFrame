import 'dart:async' show Completer;

import 'package:flutter/services.dart';

import 'package:flutter/widgets.dart' show Matrix4, Offset, Rect, Size, ValueKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_selection_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_transform_controller.dart';
import 'package:inkframe/features/canvas/providers/inspector_tab.dart';
import 'package:inkframe/features/canvas/providers/left_rail_state.dart';
import 'package:inkframe/features/canvas/widgets/canvas_inspector_panel.dart';
import 'package:inkframe/features/canvas/widgets/canvas_screen.dart';
import 'package:inkframe/features/canvas/widgets/canvas_toolbar.dart';
import 'package:inkframe/features/canvas/widgets/canvas_view.dart';
import 'package:inkframe/features/canvas/widgets/inspector_history_panel.dart';
import 'package:inkframe/features/canvas/widgets/left_rail/canvas_left_rail.dart';
import 'package:inkframe/features/canvas/widgets/left_rail/left_rail_panel.dart';
import 'package:inkframe/features/shell/models/shell_state.dart';
import 'package:inkframe/features/shell/providers/shell_controller.dart';
import 'package:inkframe/theme/tokens.dart';

import '../../../_harness/fake_canvas.dart';
import '../../../_harness/shell_app.dart';

class _Nodes extends FakeNodesController {
  _Nodes() : super(twoNodes);

  final firstLoad = Completer<List<CanvasNode>>();

  @override
  Future<List<CanvasNode>> build(String canvasId) async {
    if (canvasId == 'loading') return firstLoad.future;
    return canvasId == 'c1' ? twoNodes : const <CanvasNode>[];
  }

  void emit(AsyncValue<List<CanvasNode>> next) => state = next;
}

final NodeDeletion _firstNode = (node: textNode('n', 'Node', 40, canvasId: 'empty'), edgeIds: <String>[]);

Future<ProviderContainer> _pump(WidgetTester tester, {String id = 'c1'}) async {
  final paths = await setupTempPaths(tester, 'ink_canvas_panels_');
  await pumpInkShell(
    tester,
    paths: paths,
    initial: ShellState(tab: ShellTab.canvas, canvasId: id),
    extraOverrides: <Override>[
      canvasNodesControllerProvider.overrideWith(_Nodes.new),
      fileResolverServiceProvider.overrideWithValue(StubFileResolver()),
    ],
  );
  await tester.pump();
  return readShellContainer(tester);
}

void main() {
  testWidgets('IN-1 IN-2 仅单选现存节点时检查器占宽，多选、节点消失都还给舞台', (tester) async {
    final c = await _pump(tester);
    final selection = c.read(canvasSelectionControllerProvider('c1').notifier);
    final Finder inspector = find.byType(CanvasInspectorPanel);
    double width() => tester.getSize(find.byType(CanvasView)).width;
    final double full = width();
    expect(inspector, findsNothing);

    selection.select('a');
    await tester.pump();
    expect(inspector, findsOneWidget);
    expect(width(), full - CanvasInspectorPanel.width);

    selection.select('b', toggle: true);
    await tester.pump();
    expect(inspector, findsNothing);
    expect(width(), full);

    selection.select('b');
    await tester.pump();
    expect(inspector, findsOneWidget);
    await c.read(canvasNodesControllerProvider('c1').notifier).removeNode('b');
    await tester.pump();
    expect(c.read(canvasSelectionControllerProvider('c1')), <String>{'b'});
    expect(inspector, findsNothing);
    expect(width(), full);
  });

  testWidgets('IN-1 IN-2 取消选中时移除检查器，换选和重新单选时保留历史页', (tester) async {
    final c = await _pump(tester);
    final selection = c.read(canvasSelectionControllerProvider('c1').notifier);
    selection.select('a');
    await tester.pump();
    await tester.tap(find.byKey(CanvasInspectorPanel.tabKey(InspectorTab.history)));
    await tester.pump();
    selection.select('b');
    await tester.pump();
    final Finder history = find.byType(InspectorHistoryPanel);
    expect(tester.widget<InspectorHistoryPanel>(history).node.id, 'b');

    selection.clear();
    await tester.pump();
    await tester.pump();
    expect(find.byType(CanvasInspectorPanel), findsNothing);
    selection.select('a');
    await tester.pump();
    expect(tester.widget<InspectorHistoryPanel>(history).node.id, 'a');
  });

  testWidgets('IN-3 IN-4 打开空画布只留导航条，首个节点展开左栏，删光再收起', (tester) async {
    final c = await _pump(tester, id: 'empty');
    final nodes = c.read(canvasNodesControllerProvider('empty').notifier);
    final Rect rail = tester.getRect(find.byType(CanvasLeftRail));
    double left() => tester.getTopLeft(find.byType(CanvasView)).dx;
    expect(rail.width, CanvasLeftRail.width);
    expect(left(), rail.right);
    expect(find.byType(CanvasInspectorPanel), findsNothing);

    await nodes.restore(_firstNode);
    await tester.pump();
    expect(left(), rail.right + CanvasLeftRailPanel.width);
    await nodes.removeNode('n');
    await tester.pump();
    expect(left(), rail.right);
  });

  testWidgets('IN-3 IN-4 空画布上页键和快捷键可展开，手动收起后首个节点不再展开', (tester) async {
    final c = await _pump(tester, id: 'empty');
    final nodes = c.read(canvasNodesControllerProvider('empty').notifier);
    final Finder page = find.byKey(CanvasLeftRail.keyOf(LeftRailPage.outline.name));
    expect(c.read(leftRailProvider).expanded, isFalse);
    await tester.tap(page);
    await tester.pump();
    expect(c.read(leftRailProvider), const LeftRailState());
    await tester.tap(page);
    await tester.pump();
    expect(c.read(leftRailProvider), const LeftRailState(expanded: false));
    await sendCtrl(tester, LogicalKeyboardKey.backslash);
    expect(c.read(leftRailProvider), const LeftRailState());
    await sendCtrl(tester, LogicalKeyboardKey.backslash);
    await nodes.restore(_firstNode);
    await tester.pump();
    expect(tester.getSize(find.byType(CanvasLeftRailPanel)).width, 0);
  });

  testWidgets('IN-3 IN-4 切到已加载的画布也同步左栏，旧画布更新不干扰', (tester) async {
    final c = await _pump(tester);
    final nav = c.read(shellControllerProvider.notifier);
    c.listen(canvasNodesControllerProvider('c1'), (_, _) {});
    c.listen(canvasNodesControllerProvider('empty'), (_, _) {});
    await c.read(canvasNodesControllerProvider('empty').future);
    nav.openCanvas('empty');
    await tester.pump();
    await tester.pump();
    expect(c.read(leftRailProvider).autoCollapsed, isTrue);
    nav.openCanvas('c1');
    await tester.pump();
    await tester.pump();
    expect(c.read(leftRailProvider).expanded, isTrue);

    final old = c.read(canvasNodesControllerProvider('empty').notifier);
    await old.restore(_firstNode);
    await old.removeNode('n');
    await tester.pump();
    expect(c.read(leftRailProvider).expanded, isTrue);

    nav.openCanvas('empty');
    await tester.pump();
    await tester.pump();
    expect(c.read(leftRailProvider).autoCollapsed, isTrue);
    c.read(leftRailProvider.notifier).toggle();
    c.read(leftRailProvider.notifier).toggle();
    nav.openCanvas('c1');
    await tester.pump();
    await tester.pump();
    expect(c.read(leftRailProvider), const LeftRailState(expanded: false));
  });

  testWidgets('IN-1 IN-5 首次加载与失败都不算空画布，选中节点载入后才显示检查器', (tester) async {
    final c = await _pump(tester, id: 'loading');
    final provider = canvasNodesControllerProvider('loading');
    final nodes = c.read(provider.notifier) as _Nodes;
    c.read(canvasSelectionControllerProvider('loading').notifier).select('n');
    await tester.pump();
    expect(c.read(provider).isLoading, isTrue);
    expect(c.read(leftRailProvider), const LeftRailState());
    expect(find.byType(CanvasInspectorPanel), findsNothing);

    nodes.firstLoad.completeError(const LocalIOError());
    await tester.pump();
    expect(c.read(provider).hasError, isTrue);
    expect(c.read(leftRailProvider), const LeftRailState());
    expect(find.byType(CanvasInspectorPanel), findsNothing);

    nodes.emit(AsyncData(<CanvasNode>[textNode('n', 'Node', 40, canvasId: 'loading')]));
    await tester.pump();
    expect(find.byType(CanvasInspectorPanel), findsOneWidget);

    nodes.emit(const AsyncLoading<List<CanvasNode>>());
    await tester.pump();
    expect(find.byType(CanvasInspectorPanel), findsOneWidget);
    nodes.emit(AsyncError<List<CanvasNode>>(const LocalIOError(), StackTrace.current));
    await tester.pump();
    expect(find.byType(CanvasInspectorPanel), findsOneWidget);
  });

  testWidgets('IN-4 IN-5 空画布加载或失败不自动展开，重载后保留手动展开', (tester) async {
    final c = await _pump(tester, id: 'empty');
    final nodes = c.read(canvasNodesControllerProvider('empty').notifier) as _Nodes;
    nodes.emit(const AsyncLoading<List<CanvasNode>>());
    await tester.pump();
    expect(c.read(leftRailProvider).autoCollapsed, isTrue);
    nodes.emit(AsyncError<List<CanvasNode>>(const LocalIOError(), StackTrace.current));
    await tester.pump();
    expect(c.read(leftRailProvider).autoCollapsed, isTrue);

    c.read(leftRailProvider.notifier).open(LeftRailPage.outline);
    nodes.emit(const AsyncLoading<List<CanvasNode>>());
    await tester.pump();
    nodes.emit(const AsyncData(<CanvasNode>[]));
    await tester.pump();
    expect(c.read(leftRailProvider), const LeftRailState());
  });

  /// 把卡 a 挪到视口最右边：检查器一出来就会把它挡住。
  Future<Rect> parkNearRightEdge(WidgetTester tester, ProviderContainer c) async {
    final transform = c.read(canvasTransformControllerProvider('c1'));
    final Rect view = tester.getRect(find.byType(CanvasView));
    final Rect card = tester.getRect(find.byKey(const ValueKey<String>('node-card-a')));
    transform.value = Matrix4.translationValues(view.right - 20 - card.right, 0, 0)..multiply(transform.value);
    await tester.pump();
    return tester.getRect(find.byKey(const ValueKey<String>('node-card-a')));
  }

  testWidgets('IN-6 检查器出现时挡住了选中的卡，画布左移到刚好露出', (tester) async {
    final c = await _pump(tester);
    final Rect before = await parkNearRightEdge(tester, c);
    c.read(canvasSelectionControllerProvider('c1').notifier).select('a');
    await tester.pump();
    await tester.pump();
    final Rect view = tester.getRect(find.byType(CanvasView));
    final Rect after = tester.getRect(find.byKey(const ValueKey<String>('node-card-a')));
    expect(after.right, lessThanOrEqualTo(view.right));
    expect(after.left, lessThan(before.left));
    expect(after.top, before.top);
  });

  testWidgets('IN-6 按着指针时不挪画布，松手才挪', (tester) async {
    final c = await _pump(tester);
    final Rect before = await parkNearRightEdge(tester, c);
    final Rect view = tester.getRect(find.byType(CanvasView));
    final gesture = await tester.startGesture(view.topLeft + const Offset(200, 200));
    c.read(canvasSelectionControllerProvider('c1').notifier).select('a');
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(find.byKey(const ValueKey<String>('node-card-a'))).left, before.left);
    await gesture.up();
    await tester.pump();
    expect(tester.getRect(find.byKey(const ValueKey<String>('node-card-a'))).left, lessThan(before.left));
  });

  testWidgets('TB-1 检查器出没时浮动工具条不横跳、也不压上检查器', (tester) async {
    final c = await _pump(tester);
    final selection = c.read(canvasSelectionControllerProvider('c1').notifier);
    final Finder toolbar = find.byType(CanvasToolbar);
    final Rect before = tester.getRect(toolbar);

    selection.select('a');
    await tester.pump();
    expect(find.byType(CanvasInspectorPanel), findsOneWidget);
    expect(tester.getRect(toolbar), before);
    expect(before.right, lessThanOrEqualTo(tester.getRect(find.byType(CanvasInspectorPanel)).left - InkSpacing.s12));

    selection.clear();
    await tester.pump();
    expect(find.byType(CanvasInspectorPanel), findsNothing);
    expect(tester.getRect(toolbar), before);
  });

  group('TB-2 CanvasToolbarPlacement', () {
    const Size bar = Size(440, 40);
    Offset place(double width, double reserve) =>
        CanvasToolbarPlacement(rightReserve: reserve).getPositionForChild(Size(width, 800), bar);

    test('放得下就在整块里居中', () {
      expect(place(1156, 301), const Offset((1156 - 440) / 2, InkSpacing.s12));
      expect(place(1156, 0), const Offset((1156 - 440) / 2, InkSpacing.s12));
    });

    test('居中会压上检查器时右沿退到检查器左边 s12', () {
      expect(place(916, 301), const Offset(916 - 301 - InkSpacing.s12 - 440, InkSpacing.s12));
    });

    test('舞台比工具条还窄时停在左边 s12，不再往左', () {
      expect(place(600, 301), const Offset(InkSpacing.s12, InkSpacing.s12));
    });

    test('检查器出没才重新布局', () {
      const CanvasToolbarPlacement a = CanvasToolbarPlacement(rightReserve: 301);
      expect(a.shouldRelayout(const CanvasToolbarPlacement(rightReserve: 301)), isFalse);
      expect(a.shouldRelayout(const CanvasToolbarPlacement(rightReserve: 0)), isTrue);
    });
  });
}
