// 固定画布节点，分别核对落库的提示词和供应商收到的任务。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/constants/secure_storage_keys.dart';
import 'package:inkframe/core/di/character_assets.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/core/di/job_queue.dart';
import 'package:inkframe/core/di/logger.dart';
import 'package:inkframe/core/di/preferences.dart';
import 'package:inkframe/core/di/providers.dart';
import 'package:inkframe/core/di/repositories.dart';
import 'package:inkframe/core/di/secure_storage.dart';
import 'package:inkframe/core/interfaces/job_repository.dart';
import 'package:inkframe/core/models/job_status.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_lanes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_selection_controller.dart';
import 'package:inkframe/features/canvas/providers/current_canvas_id.dart';
import 'package:inkframe/features/canvas/providers/inspector_pending_config.dart';
import 'package:inkframe/features/canvas/providers/inspector_submit_controller.dart';
import 'package:inkframe/features/canvas/widgets/canvas_prompt_bar.dart';
import 'package:inkframe/features/canvas/widgets/image_config_inspector.dart';
import 'package:inkframe/features/canvas/widgets/inspector_status_panel.dart';
import 'package:inkframe/features/canvas/widgets/video_config_inspector.dart';
import 'package:inkframe/l10n/generated/app_localizations.dart';
import 'package:inkframe/providers/provider_registry.dart';
import 'package:inkframe/services/file_preferences_service.dart';
import 'package:inkframe/services/job_queue_service.dart';

import '../../../_harness/fake_batch_result.dart';
import '../../../_harness/fake_canvas.dart';
import '../../../_harness/fake_character.dart';
import '../../../_harness/fake_prompt_preset.dart';
import '../../../_harness/fake_providers.dart';
import '../../../_harness/fake_repositories.dart';
import '../../../_harness/fake_secure_storage.dart';
import '../../../_harness/fake_unit_of_work.dart';
import '../../../_harness/test_app.dart';
import '../../../helpers/recording_logger.dart';

const _cid = 'cv1';
const _debounce = InspectorSubmitController.debounceDuration;

class _Selected extends CanvasSelectionController {
  _Selected(this.id);
  final String id;

  @override
  Set<String> build(String canvasId) => <String>{id};
}

class _Jobs extends Fake implements JobRepository {
  @override
  Future<String> create({
    required String canvasId,
    required String sourceNodeId,
    String? resultNodeId,
    required String providerId,
    required String jobType,
    required String fullPrompt,
    required String userPrompt,
    Map<String, Object?> parameters = const <String, Object?>{},
    int batchSize = 1,
    DateTime? timeoutAt,
  }) async => 'job-1';
}

// 模拟重新打开检查器时还在的本地补丁。
class _PendingShot extends InspectorPendingConfig {
  @override
  Map<String, Object?> build(String configNodeId) =>
      const <String, Object?>{'focal_length_mm': 35};
}

void main() {
  final field = find.descendant(
    of: find.byType(CanvasPromptBar),
    matching: find.byType(TextField),
  );
  final generate = find.descendant(
    of: find.byType(InspectorStatusPanel),
    matching: find.byType(FilledButton),
  );
  late InMemoryNodeRepository nodes;
  late FakePromptPresetRepo presets;
  late FakeProvider provider;
  late String nodeId;

  Map<String, Object?> stored() =>
      nodes.rows[nodeId]!['type_config']! as Map<String, Object?>;

  Future<void> pump(
    WidgetTester tester,
    CanvasNodeType type, {
    String prompt = 'a cat',
    bool connectImage = false,
    List<Override> overrides = const <Override>[],
  }) async {
    final image = type == CanvasNodeType.image;
    final caps = image
        ? fakeImageCapabilities(maxRefImages: connectImage ? 1 : 0)
        : fakeVideoCapabilities(supportsFirstFrame: connectImage);
    provider = FakeProvider(
      capabilities: caps,
      statuses: const <JobStatus>[JobStatus.success(remoteUrls: <String>[])],
    );
    final registry = CachingProviderRegistry({
      if (connectImage && !image)
        'text': () => FakeProvider(capabilities: fakeVideoCapabilities(id: 'text')),
      caps.providerId: () => provider,
    });
    final queue = InMemoryJobQueueService(registry: registry);
    addTearDown(queue.dispose);
    final jobs = _Jobs();
    nodes = InMemoryNodeRepository();
    presets = FakePromptPresetRepo();
    final config = <String, Object?>{
      'prompt': prompt,
      if (!connectImage) 'provider_id': caps.providerId,
    };
    nodeId = await nodes.create(
      canvasId: _cid,
      type: type.name,
      nodeRole: 'config',
      typeConfig: config,
    );
    final node = CanvasNode(
      id: nodeId,
      label: 'cfg',
      type: type,
      canvasId: _cid,
      projectId: 'proj-1',
      typeConfig: config,
    );
    await pumpInkApp(
      tester,
      Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: CanvasPromptBar(canvasId: _cid),
              ),
            ),
            SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: image ? ImageConfigInspector(node: node) : VideoConfigInspector(node: node),
              ),
            ),
          ],
        ),
      ),
      surfaceSize: const Size(1500, 1000),
      overrides: <Override>[
        currentCanvasIdProvider.overrideWith((ref) => _cid),
        canvasNodesControllerProvider.overrideWith(() => FakeNodesController([
          node,
          if (connectImage)
            const CanvasNode(id: 'a', label: 'A', canvasId: _cid, type: CanvasNodeType.image),
        ])),
        canvasEdgesControllerProvider.overrideWith(() => FakeEdgesController([
          if (connectImage)
            CanvasEdge(
              id: 'in',
              canvasId: _cid,
              sourceNodeId: 'a',
              targetNodeId: node.id,
              edgeType: EdgeType.data,
              role: image ? EdgeRole.reference : EdgeRole.firstFrame,
            ),
        ])),
        canvasLanesControllerProvider.overrideWith(EmptyLanesController.new),
        canvasSelectionControllerProvider.overrideWith(() => _Selected(node.id)),
        providerCapabilitiesListProvider.overrideWith((ref) => registry.listCapabilities()),
        providerRegistryProvider.overrideWithValue(registry),
        jobQueueServiceProvider.overrideWith((ref) async => queue),
        jobRepositoryProvider.overrideWith((ref) async => jobs),
        unitOfWorkProvider.overrideWith(
          (ref) async => FakeUnitOfWork(FakeRepositoryScope(nodes: nodes, jobs: jobs)),
        ),
        loggerProvider.overrideWithValue(RecordingLogger()),
        preferencesServiceProvider.overrideWithValue(InMemoryPreferencesService()),
        secureStorageServiceProvider.overrideWithValue(
          FakeSecureStorage({SecureStorageKeys.providerApiKey(caps.providerId): 'test'}),
        ),
        nodeRepositoryProvider.overrideWith((ref) async => nodes),
        edgeRepositoryProvider.overrideWith((ref) async => InMemoryEdgeRepository()),
        batchResultRepositoryProvider.overrideWith((ref) async => FakeBatchResultRepo()),
        canvasRepositoryProvider.overrideWith((ref) async => InMemoryCanvasRepository()),
        styleLaneRepositoryProvider.overrideWith((ref) async => InMemoryStyleLaneRepository()),
        characterRepositoryProvider.overrideWith((ref) async => FakeCharacterRepo()),
        characterAssetServiceProvider.overrideWithValue(FakeCharacterAssetService()),
        promptPresetRepositoryProvider.overrideWith((ref) async => presets),
        fileResolverServiceProvider.overrideWithValue(StubFileResolver()),
        ...overrides,
      ],
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(generate);
    await tester.pump();
  }

  Future<void> checkDisabled(WidgetTester tester, CanvasNodeType type) async {
    final en = lookupAppLocalizations(const Locale('en'));
    await pump(tester, type, connectImage: true);
    expect(find.text(en.inspectorInputNoImage), findsOneWidget);
    expect(tester.widget<FilledButton>(generate).onPressed, isNull);
    expect(find.byTooltip(en.errorUnresolvedInput), findsNWidgets(2));
    expect(tester.widget<InspectorStatusBinding>(find.byType(InspectorStatusBinding)).providerId,
        provider.capabilities.providerId);
    await tester.tap(generate, warnIfMissed: false);
    await tester.tap(find.byKey(CanvasPromptBar.generateKey), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(provider.submittedTasks, isEmpty);
  }

  testWidgets('IN-2.3 首帧没有成片，检查器和提示词条都禁用生成',
      (tester) => checkDisabled(tester, CanvasNodeType.video));
  testWidgets('IN-2.4 参考图没有成片，检查器和提示词条都禁用生成',
      (tester) => checkDisabled(tester, CanvasNodeType.image));

  for (final type in [CanvasNodeType.image, CanvasNodeType.video]) {
    group(type.name, () {
      for (final afterSave in [false, true]) {
        testWidgets('防抖${afterSave ? '后' : '前'}点检查器生成，落库和实发都用新提示词', (tester) async {
          await pump(tester, type);
          await tester.enterText(field, 'a fox');
          // 立即点击时不等下一帧，回调必须现场读值。
          if (afterSave) await tester.pump(_debounce);
          expect(stored()['prompt'], afterSave ? 'a fox' : 'a cat');

          await tester.tap(generate);
          await tester.pumpAndSettle();
          expect(stored()['prompt'], 'a fox');
          expect(provider.submittedTasks.single.prompt, 'a fox');
        });
      }

      testWidgets('空提示词输入后立即启用检查器生成', (tester) async {
        await pump(tester, type, prompt: '');
        expect(tester.widget<FilledButton>(generate).onPressed, isNull);
        await tester.enterText(field, 'a fox');
        await tester.pump();
        expect(tester.widget<FilledButton>(generate).onPressed, isNotNull);
        await tester.pump(_debounce);
      });

      testWidgets('清空提示词立即禁用检查器生成', (tester) async {
        await pump(tester, type);
        expect(tester.widget<FilledButton>(generate).onPressed, isNotNull);
        await tester.enterText(field, '');
        await tester.pump();
        expect(tester.widget<FilledButton>(generate).onPressed, isNull);
        await tester.pump(_debounce);
      });
    });
  }

  testWidgets('图像预览和存为预设使用新提示词', (tester) async {
    final en = lookupAppLocalizations(const Locale('en'));
    await pump(tester, CanvasNodeType.image);
    await tester.enterText(field, 'a fox');
    await tester.pump();
    expect(
      find.descendant(of: find.byType(ImageConfigInspector), matching: find.text('a fox')),
      findsOneWidget,
    );
    final save = find.text(en.inspectorPresetsSaveCurrent);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)),
      'Forest',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, en.inspectorCharactersSave));
    await tester.pumpAndSettle();
    expect(presets.rows.values.single['prompt'], 'a fox');
    await tester.pump(_debounce);
  });

  testWidgets('视频检查器重开后提交保留本地焦段', (tester) async {
    await pump(
      tester,
      CanvasNodeType.video,
      overrides: <Override>[inspectorPendingConfigProvider.overrideWith(_PendingShot.new)],
    );
    await tester.tap(generate);
    await tester.pumpAndSettle();
    expect(stored()['focal_length_mm'], 35);
    expect(provider.submittedTasks.single.prompt, '35mm lens, a cat');
  });
}
