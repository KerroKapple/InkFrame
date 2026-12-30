import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/core/di/repositories.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_lanes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_selection_controller.dart';
import 'package:inkframe/features/canvas/providers/inspector_pending_config.dart';
import 'package:inkframe/features/canvas/util/lane_geometry.dart';
import 'package:inkframe/features/canvas/widgets/canvas_view.dart';
import 'package:inkframe/features/canvas/widgets/node_card.dart';
import 'package:inkframe/features/canvas/widgets/video_config_inspector.dart';
import 'package:inkframe/features/shell/models/shell_state.dart';
import 'package:inkframe/features/shell/providers/shell_controller.dart';
import 'package:inkframe/l10n/generated/app_localizations.dart';
import 'package:inkframe/theme/tokens.dart';

import '../../../_harness/fake_canvas.dart';
import '../../../_harness/fake_repositories.dart';
import '../../../_harness/test_app.dart';

const _locale = Locale('zh');

Future<({ProviderContainer container, String image, String video, String edge})> _pump(
  WidgetTester tester,
) async {
  final nodes = InMemoryNodeRepository();
  final edges = InMemoryEdgeRepository();
  final image = await nodes.create(
    canvasId: 'c1',
    type: 'image',
    nodeRole: 'config',
    label: 'A',
    positionX: 40,
    positionY: 40,
  );
  final video = await nodes.create(
    canvasId: 'c1',
    type: 'video',
    nodeRole: 'config',
    label: 'V',
    positionX: 400,
    positionY: 40,
    typeConfig: {'provider_id': 'wanx-t2v'},
  );
  final edge = await edges.create(
    canvasId: 'c1',
    sourceNodeId: image,
    targetNodeId: video,
    edgeType: 'data',
    role: 'first_frame',
  );
  await pumpInkApp(
    tester,
    const Scaffold(body: CanvasView()),
    locale: _locale,
    overrides: [
      shellControllerProvider.overrideWith(
        () => ShellNavigator(initial: const ShellState(tab: ShellTab.canvas, canvasId: 'c1')),
      ),
      nodeRepositoryProvider.overrideWith((ref) async => nodes),
      edgeRepositoryProvider.overrideWith((ref) async => edges),
      canvasLanesControllerProvider.overrideWith(EmptyLanesController.new),
      canvasLaneDirectionProvider('c1').overrideWith((_) async => LaneDirection.horizontal),
      fileResolverServiceProvider.overrideWithValue(StubFileResolver()),
    ],
    surfaceSize: const Size(1200, 800),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(tester.element(find.byType(CanvasView)));
  return (container: container, image: image, video: video, edge: edge);
}

Finder _card(String id) => find.byKey(ValueKey('node-card-$id'));

Finder _marker(String id) =>
    find.descendant(of: _card(id), matching: find.byKey(NodeCard.inputUnusedKey));

void main() {
  testWidgets('IN-2.11 只能文生视频的模型连着首帧：不选中、不开检查器，目标卡状态行就标「此模型不使用」', (tester) async {
    final canvas = await _pump(tester);
    expect(canvas.container.read(canvasSelectionControllerProvider('c1')), isEmpty);
    expect(find.byType(VideoConfigInspector), findsNothing);
    final l = lookupAppLocalizations(_locale);
    final text = find.descendant(
      of: _card(canvas.video),
      matching: find.text('${l.inspectorInputUnused} · ${l.inspectorRoleFirstFrame}'),
    );
    expect(tester.widget<Text>(text).style?.color, InkColors.dark().accent);
    expect(_marker(canvas.video), findsOneWidget);
    expect(_card(canvas.image), findsOneWidget);
    expect(_marker(canvas.image), findsNothing);
  });

  testWidgets('IN-2.11 换成用首帧的模型后标记消失，换回又出现（检查器补丁）', (tester) async {
    final canvas = await _pump(tester);
    final pending = canvas.container.read(inspectorPendingConfigProvider(canvas.video).notifier);
    expect(_marker(canvas.video), findsOneWidget);
    pending.merge({'provider_id': 'wanx-i2v'});
    await tester.pumpAndSettle();
    expect(_marker(canvas.video), findsNothing);
    pending.merge({'provider_id': 'wanx-t2v'});
    await tester.pumpAndSettle();
    expect(_marker(canvas.video), findsOneWidget);
  });

  testWidgets('IN-2.11 换成用首帧的模型后标记消失，换回又出现（已保存配置）', (tester) async {
    final canvas = await _pump(tester);
    final nodes = canvas.container.read(canvasNodesControllerProvider('c1').notifier);
    expect(_marker(canvas.video), findsOneWidget);
    await nodes.replaceTypeConfig(canvas.video, {'provider_id': 'wanx-i2v'});
    await tester.pumpAndSettle();
    expect(_marker(canvas.video), findsNothing);
    await nodes.replaceTypeConfig(canvas.video, {'provider_id': 'wanx-t2v'});
    await tester.pumpAndSettle();
    expect(_marker(canvas.video), findsOneWidget);
  });

  testWidgets('IN-2.11 删掉那条首帧线后标记消失', (tester) async {
    final canvas = await _pump(tester);
    expect(_marker(canvas.video), findsOneWidget);
    final edges = canvas.container.read(canvasEdgesControllerProvider('c1').notifier);
    await edges.removeEdge(canvas.edge);
    await tester.pumpAndSettle();
    expect(_card(canvas.video), findsOneWidget);
    expect(_marker(canvas.video), findsNothing);
  });
}
