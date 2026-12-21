import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_lanes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/shell/models/shell_state.dart';
import 'package:inkframe/features/shell/widgets/shell_status_bar.dart';

import '../../_harness/fake_canvas.dart';
import '../../_harness/shell_app.dart';

CanvasEdge _edge(String id, String source) =>
    CanvasEdge(id: id, canvasId: 'c1', sourceNodeId: source, targetNodeId: 'v', edgeType: EdgeType.data);

void main() {
  testWidgets('来源已删的输入线不计入状态栏的连线数', (tester) async {
    final paths = await setupTempPaths(tester, 'ink_status_edges_');
    await pumpInkShell(
      tester,
      paths: paths,
      initial: const ShellState(tab: ShellTab.canvas, canvasId: 'c1'),
      extraOverrides: [
        canvasNodesControllerProvider.overrideWith(() => FakeNodesController(const [
          CanvasNode(id: 'a', label: 'A', type: CanvasNodeType.text, canvasId: 'c1'),
          CanvasNode(id: 'v', label: 'V', type: CanvasNodeType.text, canvasId: 'c1'),
        ])),
        canvasEdgesControllerProvider.overrideWith(
          () => FakeEdgesController([_edge('e1', 'a'), _edge('e2', 'deleted')]),
        ),
        canvasLanesControllerProvider.overrideWith(() => EmptyLanesController()),
        fileResolverServiceProvider.overrideWithValue(StubFileResolver()),
      ],
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }

    expect(
      find.descendant(
        of: find.byType(ShellStatusBar),
        matching: find.textContaining(RegExp(r'2 (nodes|节点) · 1 (edges|边)')),
      ),
      findsOneWidget,
    );
  });
}
