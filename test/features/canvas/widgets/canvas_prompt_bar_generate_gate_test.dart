// 提示词条的按钮和快捷键共用提示词、输入和 Key 检查。
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/logger.dart';
import 'package:inkframe/core/di/preferences.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/logging/logger_service.dart';
import 'package:inkframe/core/models/app_preferences.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_selection_controller.dart';
import 'package:inkframe/features/canvas/providers/current_canvas_id.dart';
import 'package:inkframe/features/canvas/providers/inspector_submit_controller.dart';
import 'package:inkframe/features/canvas/widgets/canvas_prompt_bar.dart';
import 'package:inkframe/features/notifications/providers/toast_service_provider.dart';
import 'package:inkframe/l10n/generated/app_localizations.dart';
import 'package:inkframe/services/file_preferences_service.dart';

import '../../../_harness/a11y.dart';
import '../../../_harness/fake_canvas.dart';
import '../../../_harness/fake_toast_service.dart';
import '../../../_harness/test_app.dart';
import '../../../helpers/recording_logger.dart';

const String _openAi = 'openai-image';

const CanvasNode _image = CanvasNode(
  id: 'n1',
  label: 'Shot',
  type: CanvasNodeType.image,
  canvasId: 'cv1',
  typeConfig: <String, Object?>{'prompt': 'a cat'},
);

const CanvasNode _video = CanvasNode(
  id: 'n1',
  label: 'Clip',
  type: CanvasNodeType.video,
  canvasId: 'cv1',
  typeConfig: <String, Object?>{'prompt': 'a cat walks'},
);

late RecordingToastService _toast;

class _Nodes extends FakeNodesController {
  _Nodes(super.seed);

  void failRefresh() {
    state = AsyncError<List<CanvasNode>>(
      const LocalIOError(extra: {'op': 'listByCanvas', 'table': 'nodes', 'db_code': '08006'}),
      StackTrace.current,
    ).copyWithPrevious(state);
  }
}

class _LoadingEdges extends CanvasEdgesController {
  _LoadingEdges(this.load);
  final Future<List<CanvasEdge>> load;

  @override
  Future<List<CanvasEdge>> build(String canvasId) => load;
}

class _Selected extends CanvasSelectionController {
  @override
  Set<String> build(String canvasId) => <String>{'n1'};
}

/// 只记终稿的提交控制器：本文件看的是「发不发、发了什么」，不是 submit 自己怎么写库。
class _RecordingSubmit extends InspectorSubmitController {
  static final List<Map<String, Object?>> calls = <Map<String, Object?>>[];

  @override
  Future<void> submit(Map<String, Object?> finalConfig) async =>
      calls.add(finalConfig);

  @override
  void savePromptDebounced(String prompt) {}
}

/// [keyed] = 配了 Key 的供应商集合；[lastImage] = 上次用过的图像供应商。
Future<void> _pump(
  WidgetTester tester,
  CanvasNode node, {
  Set<String> keyed = const <String>{},
  String? lastImage,
  List<CanvasEdge> edges = const [],
  Future<List<CanvasEdge>>? loadingEdges,
  RecordingLogger? logger,
}) async {
  _toast = RecordingToastService();
  await pumpInkApp(
    tester,
    const Scaffold(body: CanvasPromptBar(canvasId: 'cv1')),
    surfaceSize: const Size(900, 500),
    overrides: <Override>[
      currentCanvasIdProvider.overrideWith((ref) => 'cv1'),
      canvasNodesControllerProvider.overrideWith(() => _Nodes([
        node,
        const CanvasNode(id: 'source', label: 'A', type: CanvasNodeType.image, canvasId: 'cv1'),
        const CanvasNode(
          id: 'clip',
          label: 'Clip',
          type: CanvasNodeType.video,
          role: NodeRole.result,
          canvasId: 'cv1',
          typeConfig: {'video_url': 'clip.mp4'},
        ),
      ])),
      canvasEdgesControllerProvider.overrideWith(() =>
          loadingEdges == null ? FakeEdgesController(edges) : _LoadingEdges(loadingEdges)),
      if (logger != null) loggerProvider.overrideWithValue(logger),
      toastServiceProvider.overrideWithValue(_toast),
      canvasSelectionControllerProvider.overrideWith(_Selected.new),
      inspectorSubmitControllerProvider.overrideWith(_RecordingSubmit.new),
      inspectorHasApiKeyProvider.overrideWith(
        (ref, String providerId) async => keyed.contains(providerId),
      ),
      preferencesServiceProvider.overrideWithValue(
        InMemoryPreferencesService(AppPreferences(lastImageProviderId: lastImage)),
      ),
    ],
  );
  await tester.pumpAndSettle();
}

String? _tooltip(WidgetTester tester) {
  final Finder tip = find.descendant(
    of: find.byKey(CanvasPromptBar.generateKey),
    matching: find.byType(Tooltip),
  );
  if (tip.evaluate().isEmpty) return null;
  return tester.widget<Tooltip>(tip).message;
}

Future<void> _enterInField(WidgetTester tester, {bool meta = false}) async {
  await tester.tap(find.descendant(
    of: find.byType(CanvasPromptBar),
    matching: find.byType(TextField),
  ));
  await tester.pumpAndSettle();
  final modifier = meta ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.sendKeyUpEvent(modifier);
  await tester.pumpAndSettle();
}

void main() {
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));

  setUp(_RecordingSubmit.calls.clear);

  testWidgets('没配 Key：「生成」点不动，挂检查器同一句原因', (tester) async {
    await _pump(tester, _image);

    expect(
      activatableFocus(tester, CanvasPromptBar.generateKey).canRequestFocus,
      isFalse,
      reason: '检查器的生成按钮此刻是灰的，提示词条的也得是',
    );
    expect(_tooltip(tester), en.inspectorGenerateDisabledNoKey);

    await tester.tap(find.byKey(CanvasPromptBar.generateKey), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_RecordingSubmit.calls, isEmpty, reason: '点下去不该发出去再报「生成失败」');
  });

  const frame = CanvasEdge(
    id: 'frame',
    canvasId: 'cv1',
    sourceNodeId: 'source',
    targetNodeId: 'n1',
    edgeType: EdgeType.data,
    role: EdgeRole.firstFrame,
  );

  testWidgets('IN-2.8 边加载时不拦，读取失败后禁用并解释，日志来源为空', (tester) async {
    final load = Completer<List<CanvasEdge>>();
    final logger = RecordingLogger();
    await _pump(tester, _video, keyed: {'wanx-t2v'}, loadingEdges: load.future, logger: logger);
    expect(_tooltip(tester), isNull);
    load.completeError(const LocalIOError(extra: {'op': 'listByCanvas', 'table': 'edges'}));
    await tester.pumpAndSettle();
    expect(_tooltip(tester), en.errorLocalIO);
    await _enterInField(tester);
    expect(_RecordingSubmit.calls, isEmpty);
    expect(_toast.titles, [en.errorLocalIO]);
    final warning = logger.byModule('canvas.generate').single;
    expect(warning.level, InkLogLevel.warn);
    expect(warning.extra, {
      'config_node_id': 'n1',
      'source_node_ids': <String>[],
      'reason': 'local_io_error',
    });
  });

  const clip = CanvasEdge(
    id: 'video',
    canvasId: 'cv1',
    sourceNodeId: 'clip',
    targetNodeId: 'n1',
    edgeType: EdgeType.data,
  );
  const deleted = CanvasEdge(
    id: 'gone',
    canvasId: 'cv1',
    sourceNodeId: 'deleted',
    targetNodeId: 'n1',
    edgeType: EdgeType.data,
  );

  testWidgets('IN-2.8 节点刷新失败，警告只列目标的数据入边来源并保留边序', (tester) async {
    final logger = RecordingLogger();
    await _pump(tester, _video, logger: logger, edges: [
      frame,
      clip.copyWith(sortOrder: -1),
      const CanvasEdge(
        id: 'story',
        canvasId: 'cv1',
        sourceNodeId: 'other',
        targetNodeId: 'n1',
        edgeType: EdgeType.narrative,
      ),
      const CanvasEdge(
        id: 'out',
        canvasId: 'cv1',
        sourceNodeId: 'n1',
        targetNodeId: 'other',
        edgeType: EdgeType.data,
      ),
    ]);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CanvasPromptBar)),
      listen: false,
    );
    (container.read(canvasNodesControllerProvider('cv1').notifier) as _Nodes).failRefresh();
    await tester.pumpAndSettle();
    expect(_tooltip(tester), en.errorLocalIO);
    await _enterInField(tester);
    expect(_RecordingSubmit.calls, isEmpty);
    expect(_toast.titles, [en.errorLocalIO]);
    final warning = logger.byModule('canvas.generate').single;
    expect(warning.level, InkLogLevel.warn);
    expect(warning.extra, {
      'config_node_id': 'n1',
      'source_node_ids': ['clip', 'source'],
      'reason': 'local_io_error',
    });
  });

  Future<void> checkReason(
    WidgetTester tester,
    CanvasEdge first,
    CanvasEdge second,
    String message,
  ) async {
    await _pump(
      tester,
      _image.copyWith(typeConfig: {..._image.typeConfig, 'provider_id': 'wanx-image'}),
      keyed: {'wanx-image'},
      edges: [second, first.copyWith(sortOrder: -1), frame.copyWith(sortOrder: -2)],
    );
    expect(_tooltip(tester), message);
    await _enterInField(tester);
    expect(_RecordingSubmit.calls, isEmpty);
    expect(_toast.titles, [message]);
  }

  testWidgets('IN-2.10 第一条阻断边来自视频，提示和说明卡都要求换成图片', (tester) async {
    await checkReason(tester, clip, deleted, en.errorUnresolvedInputVideo);
  });

  testWidgets('IN-2.10 第一条阻断边的来源已删除，提示和说明卡都说明可撤销', (tester) async {
    await checkReason(tester, deleted, clip, en.errorUnresolvedInputDeleted);
  });

  testWidgets('IN-2.3 首帧不可用，提示词快捷键只出一张说明卡', (tester) async {
    final edges = [frame];
    await _pump(tester, _video, edges: edges, keyed: {'wanx-i2v', 'wanx-t2v'});
    expect(_tooltip(tester), en.errorUnresolvedInput);
    expect(activatableFocus(tester, CanvasPromptBar.generateKey).canRequestFocus, isFalse);
    await _enterInField(tester, meta: true);
    expect(_RecordingSubmit.calls, isEmpty);
    expect(_toast.titles, [en.errorUnresolvedInput]);

    final container = ProviderScope.containerOf(tester.element(find.byType(CanvasPromptBar)), listen: false);
    edges.clear();
    container.invalidate(canvasEdgesControllerProvider('cv1'));
    await tester.pumpAndSettle();
    expect(_tooltip(tester), isNull);
    await tester.tap(find.byKey(CanvasPromptBar.generateKey));
    await tester.pumpAndSettle();
    expect(_RecordingSubmit.calls.single['provider_id'], 'wanx-t2v');
  });

  testWidgets('IN-2.9 已选模型不用首帧，摘要旁提示但可以生成', (tester) async {
    final saved = _video.copyWith(typeConfig: {
      ..._video.typeConfig,
      'provider_id': 'wanx-t2v',
    });
    await _pump(tester, saved, edges: const [frame], keyed: {'wanx-t2v'});
    expect(find.textContaining(en.inspectorInputUnused), findsOneWidget);
    await _enterInField(tester);
    expect(_RecordingSubmit.calls, hasLength(1));
    expect(_toast.shown, isEmpty);
  });

  testWidgets('空提示词快捷键只出一张说明卡', (tester) async {
    await _pump(tester, _image.copyWith(typeConfig: const {}));
    await _enterInField(tester);
    expect(_RecordingSubmit.calls, isEmpty);
    expect(_toast.titles, [en.inspectorGenerateDisabledEmptyPrompt]);
  });

  testWidgets('没配 Key：提示词框里按 Ctrl+↵ 只出一张说明卡', (tester) async {
    await _pump(tester, _image);

    await _enterInField(tester);

    expect(_RecordingSubmit.calls, isEmpty);
    expect(_toast.titles, [en.inspectorGenerateDisabledNoKey]);
  });

  testWidgets('视频节点没配 Key：原因用视频检查器那一句', (tester) async {
    await _pump(tester, _video);

    expect(_tooltip(tester), en.inspectorVideoGenerateDisabledNoKey);
  });

  testWidgets('判 Key 走检查器同一条链：上次用过的供应商配了 Key ⇒ 可点，终稿写进这个供应商', (tester) async {
    // 只有 openai 配了 Key、上次用的也是它；生成路径的兜底默认（gemini）没配。
    // 提示词条要是按兜底默认判，这里就是灰的。
    await _pump(tester, _image, keyed: <String>{_openAi}, lastImage: _openAi);

    expect(_tooltip(tester), isNull, reason: '可点时不挂原因');
    await tester.tap(find.byKey(CanvasPromptBar.generateKey));
    await tester.pumpAndSettle();

    expect(_RecordingSubmit.calls, <Map<String, Object?>>[
      <String, Object?>{'prompt': 'a cat', 'provider_id': _openAi},
    ], reason: '节点没存过供应商：判 Key 的那个必须一并写进终稿，否则生成会落回兜底默认');
  });

  const CanvasNode saved = CanvasNode(
    id: 'n1',
    label: 'Shot',
    type: CanvasNodeType.image,
    canvasId: 'cv1',
    typeConfig: <String, Object?>{'prompt': 'a cat', 'provider_id': _openAi},
  );

  testWidgets('节点存过供应商：判的是它的 Key，不是上次用过的', (tester) async {
    // 上次用的是 gemini 且它配了 Key——但节点已存 openai，优先级更高：openai 没 Key ⇒ 点不动。
    await _pump(tester, saved, keyed: <String>{'gemini-image'}, lastImage: 'gemini-image');

    expect(_tooltip(tester), en.inspectorGenerateDisabledNoKey);
    await _enterInField(tester);
    expect(_RecordingSubmit.calls, isEmpty);
  });

  testWidgets('节点存过供应商且配了 Key：Ctrl+↵ 发出去，终稿不改写供应商', (tester) async {
    await _pump(tester, saved, keyed: <String>{_openAi});

    await _enterInField(tester);

    expect(_RecordingSubmit.calls, <Map<String, Object?>>[
      <String, Object?>{'prompt': 'a cat'},
    ], reason: '库里那一份才是检查器最后选的，提示词条不拿内存里可能过期的值盖它');
  });
}
