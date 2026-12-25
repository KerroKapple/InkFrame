import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/interfaces/job_repository.dart';
import 'package:inkframe/core/interfaces/toast_service.dart';
import 'package:inkframe/core/models/provider_capabilities.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_lanes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_selection_controller.dart';
import 'package:inkframe/features/canvas/providers/current_canvas_id.dart';
import 'package:inkframe/features/canvas/widgets/canvas_prompt_bar.dart';
import 'package:inkframe/features/canvas/widgets/inspector_status_panel.dart';
import 'package:inkframe/features/canvas/widgets/video_config_inspector.dart';
import 'package:inkframe/features/notifications/providers/toast_center.dart';
import 'package:inkframe/l10n/generated/app_localizations.dart';
import 'package:inkframe/providers/provider_registry.dart';
import 'package:inkframe/services/file_preferences_service.dart';
import 'package:inkframe/services/job_queue_service.dart';

import '../../../_harness/fake_batch_result.dart';
import '../../../_harness/fake_canvas.dart';
import '../../../_harness/fake_character.dart';
import '../../../_harness/fake_providers.dart';
import '../../../_harness/fake_repositories.dart';
import '../../../_harness/fake_secure_storage.dart';
import '../../../_harness/fake_unit_of_work.dart';
import '../../../_harness/test_app.dart';
import '../../../helpers/recording_logger.dart';

class _Selected extends CanvasSelectionController {
  _Selected(this.id);
  final String id;

  @override
  Set<String> build(String canvasId) => {id};
}

class _Jobs extends Fake implements JobRepository {}

class _UnreadableEdges extends InMemoryEdgeRepository {
  _UnreadableEdges(this.error);
  final InkError error;

  @override
  Future<List<Map<String, Object?>>> listIncoming(String targetNodeId) async => throw error;
}

class _UnreadableKey extends FakeSecureStorage {
  @override
  Future<bool> exists(String key) async => true;

  @override
  Future<String?> retrieve(String key) async => throw const LocalIOError();
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final generate = find.descendant(
    of: find.byType(InspectorStatusPanel),
    matching: find.byType(FilledButton),
  );
  late InMemoryNodeRepository nodes;
  late FakeProvider provider;
  late ProviderContainer container;
  late int rowsBefore;

  Future<void> pump(
    WidgetTester tester, {
    bool inspector = true,
    bool bar = true,
    String? role,
    InkError? readFailure,
    bool keyFailure = false,
    bool missingSource = false,
    bool videoSource = false,
  }) async {
    final caps = fakeVideoCapabilities(
      modes: const [GenerationMode.textToVideo, GenerationMode.imageToVideo],
      supportsFirstFrame: true,
      supportsLastFrame: true,
      maxRefImages: 1,
    );
    provider = FakeProvider(capabilities: caps);
    final registry = CachingProviderRegistry({caps.providerId: () => provider});
    final queue = InMemoryJobQueueService(registry: registry);
    addTearDown(queue.dispose);
    nodes = InMemoryNodeRepository();
    final config = {'prompt': 'harbor', 'provider_id': caps.providerId};
    final id = await nodes.create(
      canvasId: 'cv1', type: 'video', nodeRole: 'config', typeConfig: config,
    );
    final node = CanvasNode(
      id: id, label: 'V', canvasId: 'cv1', type: CanvasNodeType.video, typeConfig: config,
    );
    // 画布还没看到入边，提交时才从仓储读到。
    final edges = readFailure == null ? InMemoryEdgeRepository() : _UnreadableEdges(readFailure);
    if (role != null) {
      // 上游默认是还没有成片的图像配置；videoSource 时是一条视频产物；missingSource 时上游已不在画布上。
      final String source;
      if (missingSource) {
        source = 'missing';
      } else if (videoSource) {
        source = await nodes.create(
          canvasId: 'cv1', type: 'video', nodeRole: 'result', typeConfig: const {'video_url': 'videos/a.mp4'},
        );
      } else {
        source = await nodes.create(
          canvasId: 'cv1', type: 'image', nodeRole: 'config', typeConfig: const {'prompt': 'sea'},
        );
      }
      await edges.create(
        canvasId: 'cv1', sourceNodeId: source, targetNodeId: id, edgeType: 'data', role: role,
      );
    }
    final secure = keyFailure
        ? _UnreadableKey()
        : FakeSecureStorage({SecureStorageKeys.providerApiKey(caps.providerId): 'test'});
    await pumpInkApp(
      tester,
      Scaffold(
        body: Row(
          children: [
            if (bar) const Expanded(child: CanvasPromptBar(canvasId: 'cv1')),
            if (inspector)
              SizedBox(
                width: 420,
                child: SingleChildScrollView(child: VideoConfigInspector(node: node)),
              ),
          ],
        ),
      ),
      surfaceSize: const Size(1500, 1000),
      overrides: [
        currentCanvasIdProvider.overrideWith((ref) => 'cv1'),
        canvasNodesControllerProvider.overrideWith(() => FakeNodesController([node])),
        canvasEdgesControllerProvider.overrideWith(() => FakeEdgesController()),
        canvasLanesControllerProvider.overrideWith(EmptyLanesController.new),
        canvasSelectionControllerProvider.overrideWith(() => _Selected(id)),
        providerCapabilitiesListProvider.overrideWith((ref) => [caps]),
        providerRegistryProvider.overrideWithValue(registry),
        jobQueueServiceProvider.overrideWith((ref) async => queue),
        jobRepositoryProvider.overrideWith((ref) async => _Jobs()),
        unitOfWorkProvider.overrideWith((ref) async => FakeUnitOfWork(FakeRepositoryScope(nodes: nodes))),
        loggerProvider.overrideWithValue(RecordingLogger()),
        preferencesServiceProvider.overrideWithValue(InMemoryPreferencesService()),
        secureStorageServiceProvider.overrideWithValue(secure),
        nodeRepositoryProvider.overrideWith((ref) async => nodes),
        edgeRepositoryProvider.overrideWith((ref) async => edges),
        batchResultRepositoryProvider.overrideWith((ref) async => FakeBatchResultRepo()),
        canvasRepositoryProvider.overrideWith((ref) async => InMemoryCanvasRepository()),
        styleLaneRepositoryProvider.overrideWith((ref) async => InMemoryStyleLaneRepository()),
        characterRepositoryProvider.overrideWith((ref) async => FakeCharacterRepo()),
        characterAssetServiceProvider.overrideWithValue(FakeCharacterAssetService()),
        fileResolverServiceProvider.overrideWithValue(StubFileResolver()),
      ],
    );
    await tester.pumpAndSettle();
    container = ProviderScope.containerOf(tester.element(find.byType(Scaffold)), listen: false);
    rowsBefore = nodes.rows.length;
    if (inspector) {
      await tester.ensureVisible(generate);
      await tester.pump();
      expect(tester.widget<FilledButton>(generate).onPressed, isNotNull);
    }
  }

  Future<void> checkFailure(WidgetTester tester, String text, {int inline = 1}) async {
    await tester.pumpAndSettle();
    expect(find.text(text), findsNWidgets(inline));
    final card = container.read(toastCenterProvider).live.single;
    expect(card.kind, ToastKind.error);
    expect(card.title, text);
    expect(card.dedupeKey, isNotEmpty);
    expect(nodes.rows, hasLength(rowsBefore));
    expect(provider.submittedTasks, isEmpty);
  }

  testWidgets('IN-2.3 检查器提交时首帧上游还没有成片，保留行内错误并出卡', (tester) async {
    await pump(tester, bar: false, role: 'first_frame');
    await tester.tap(generate);
    await checkFailure(tester, en.errorUnresolvedInput);
  });

  testWidgets('IN-2.4 提示词条提交时参考图上游还没有成片，保留行内错误并出卡', (tester) async {
    await pump(tester, inspector: false, role: 'reference');
    await tester.tap(find.byKey(CanvasPromptBar.generateKey));
    await checkFailure(tester, en.errorUnresolvedInput);
  });

  testWidgets('IN-2.3 尾帧上游还没有成片，两处提示共用一张卡', (tester) async {
    await pump(tester, role: 'last_frame');
    await tester.tap(find.byKey(CanvasPromptBar.generateKey));
    await checkFailure(tester, en.errorUnresolvedInput, inline: 2);
  });

  testWidgets('IN-2.10 生成侧拦下时说明卡按原因写：来源已删除', (tester) async {
    await pump(tester, bar: false, role: 'first_frame', missingSource: true);
    await tester.tap(generate);
    await checkFailure(tester, en.errorUnresolvedInputDeleted);
  });

  testWidgets('IN-2.10 生成侧拦下时说明卡按原因写：上游是视频', (tester) async {
    await pump(tester, bar: false, role: 'first_frame', videoSource: true);
    await tester.tap(generate);
    await checkFailure(tester, en.errorUnresolvedInputVideo);
  });

  for (final meta in [false, true]) {
    testWidgets('IN-2.8 ${meta ? 'Cmd' : 'Ctrl'}+Enter 读输入失败，两处提示共用一张卡', (tester) async {
      await pump(tester, readFailure: const LocalIOError());
      await tester.tap(find.descendant(
        of: find.byType(CanvasPromptBar),
        matching: find.byType(TextField),
      ));
      await tester.pumpAndSettle();
      final modifier = meta ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(modifier);
      await checkFailure(tester, en.errorLocalIO, inline: 2);
    });
  }

  testWidgets('IN-2.8 读取输入的错误卡沿用原错误文案', (tester) async {
    await pump(tester, readFailure: const NetworkError(code: InkErrorCode.networkOffline));
    await tester.tap(generate);
    await checkFailure(tester, en.errorNetworkOffline, inline: 2);
  });

  testWidgets('IN-2.8 读密钥失败只显示行内错误', (tester) async {
    await pump(tester, keyFailure: true);
    await tester.tap(generate);
    await tester.pumpAndSettle();
    expect(find.text(en.errorLocalIO), findsNWidgets(2));
    expect(container.read(toastCenterProvider).live, isEmpty);
  });
}
