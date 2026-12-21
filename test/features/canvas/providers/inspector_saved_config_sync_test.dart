// 检查器存过的配置要回到画布内存：切走再切回来，不能按旧模型生成。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/preferences.dart';
import 'package:inkframe/core/di/providers.dart';
import 'package:inkframe/core/di/repositories.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/inspector_pending_config.dart';
import 'package:inkframe/features/canvas/providers/inspector_submit_controller.dart';
import 'package:inkframe/features/canvas/providers/node_inputs.dart';
import 'package:inkframe/features/shell/models/shell_state.dart';
import 'package:inkframe/features/shell/providers/shell_controller.dart';
import 'package:inkframe/services/file_preferences_service.dart';

import '../../../_harness/fake_providers.dart';
import '../../../_harness/fake_repositories.dart';

void main() {
  test('选了模型，切走再切回来：仍是选过的模型，不会用默认的盖掉', () async {
    final repo = InMemoryNodeRepository();
    final id = await repo.create(
      canvasId: 'c1',
      type: 'video',
      nodeRole: 'config',
      typeConfig: <String, Object?>{'prompt': 'a cat'},
    );
    final container = ProviderContainer(overrides: [
      shellControllerProvider.overrideWith(
        () => ShellNavigator(initial: const ShellState(tab: ShellTab.canvas, canvasId: 'c1')),
      ),
      providerCapabilitiesListProvider.overrideWithValue([
        fakeVideoCapabilities(id: 'first'),
        fakeVideoCapabilities(id: 'chosen'),
      ]),
      preferencesServiceProvider.overrideWithValue(InMemoryPreferencesService()),
      nodeRepositoryProvider.overrideWith((ref) async => repo),
      edgeRepositoryProvider.overrideWith((ref) async => InMemoryEdgeRepository()),
    ]);
    addTearDown(container.dispose);
    final nodesProvider = canvasNodesControllerProvider('c1');
    container.listen(nodesProvider, (_, _) {});
    CanvasNode node() => container.read(nodesProvider).requireValue.single;
    await container.read(nodesProvider.future);

    final submit = inspectorSubmitControllerProvider(id);
    final selected = container.listen(submit, (_, _) {});
    await container.read(submit.notifier).saveConfig({'provider_id': 'chosen'});
    selected.close();
    await container.pump();
    expect(container.exists(submit), isFalse, reason: '没有切走，用例就证明不了什么');
    expect(container.read(inspectorPendingConfigProvider(id)), isEmpty);

    expect(node().typeConfig, {'prompt': 'a cat', 'provider_id': 'chosen'});
    final inputs = container.read(nodeInputsProvider(node()));
    expect(inputs.providerId, 'chosen');
    expect(inputs.defaultProviderId, isNull);
  });
}
