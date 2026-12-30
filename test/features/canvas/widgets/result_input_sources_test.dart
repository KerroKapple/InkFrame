import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_lanes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_selection_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_transform_controller.dart';
import 'package:inkframe/features/canvas/util/canvas_extent.dart';
import 'package:inkframe/features/canvas/widgets/result_inspector_parts.dart';

import '../../../_harness/fake_canvas.dart';
import '../../../_harness/test_app.dart';

const _source = CanvasNode(
  id: 'a',
  label: 'A',
  type: CanvasNodeType.image,
  typeConfig: {'pinned_result_id': 'one'},
);
const _two = CanvasNode(
  id: 'two',
  label: '',
  canvasId: 'c',
  type: CanvasNodeType.image,
  role: NodeRole.result,
  sourceNodeId: 'a',
  position: Offset(2100, 900),
  typeConfig: {'image_url': 'two.png'},
);
const _result = CanvasNode(
  id: 'out',
  label: '',
  canvasId: 'c',
  type: CanvasNodeType.video,
  role: NodeRole.result,
  typeConfig: {
    'gen_inputs': {
      'sources': [
        {
          'role': 'first_frame',
          'source_node_id': 'a',
          'resolved_result_id': 'two',
          'resolved_path': 'canvases/c/two.png',
        },
      ],
    },
  },
);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  CanvasNode result,
  List<CanvasNode> takes, {
  Locale locale = const Locale('en'),
}) async {
  await pumpInkApp(
    tester,
    Scaffold(body: ResultParamsGroup(node: result)),
    locale: locale,
    overrides: [
      canvasNodesControllerProvider.overrideWith(() => FakeNodesController([_source, ...takes, result])),
      canvasLanesControllerProvider.overrideWith(EmptyLanesController.new),
    ],
    surfaceSize: const Size(301, 600),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(ResultParamsGroup)), listen: false);
}

void main() {
  testWidgets('IN-3.2 视频首帧无连线、当前已换，点击仍选中并居中快照里的 take 2', (tester) async {
    const one = CanvasNode(
      id: 'one',
      label: '',
      type: CanvasNodeType.image,
      role: NodeRole.result,
      sourceNodeId: 'a',
      typeConfig: {'image_url': 'one.png'},
    );
    final c = await _pump(tester, _result, [one, _two]);
    expect(find.text('First frame'), findsOneWidget);
    c.read(canvasViewportSizeProvider('c').notifier).setSize(const Size(800, 600));
    await tester.tap(find.text('from A · take 2'));
    expect(c.read(canvasSelectionControllerProvider('c')), {'two'});
    final camera = c.read(canvasTransformControllerProvider('c'));
    expect(camera.toScene(const Offset(400, 300)), (worldToStage(_two.position) & kNodeCardSize).center);
  });

  testWidgets('IN-3.2 图片产物标明换图，删除后不再可点也不写成片', (tester) async {
    final promoted = _two.copyWith(typeConfig: {'image_url': 'other.png'});
    final c = await _pump(tester, _result.copyWith(type: CanvasNodeType.image), [promoted]);
    await tester.tap(find.text('from A · final (image changed)'));
    expect(c.read(canvasSelectionControllerProvider('c')), {'two'});
    await c.read(canvasNodesControllerProvider('c').notifier).removeNode('two');
    await tester.pump();
    c.read(canvasSelectionControllerProvider('c').notifier).clear();
    await tester.tap(find.text('from A (deleted)'));
    expect(c.read(canvasSelectionControllerProvider('c')), isEmpty);
  });

  testWidgets('IN-3.2 IN-4.4 中文界面：来源行写「首帧」和「来自 A · take 2」', (tester) async {
    const one = CanvasNode(
      id: 'one',
      label: '',
      type: CanvasNodeType.image,
      role: NodeRole.result,
      sourceNodeId: 'a',
      typeConfig: {'image_url': 'one.png'},
    );
    await _pump(tester, _result, [one, _two], locale: const Locale('zh'));
    expect(find.text('首帧'), findsOneWidget);
    expect(find.text('来自 A · take 2'), findsOneWidget);
    expect(find.text('起始帧'), findsNothing);
  });
}
