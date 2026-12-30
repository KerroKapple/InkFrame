// NodeInputsSection widget 测试——入边列表 + role 能力门控：
// 渲染 data 入边行；role 下拉按 supportsFirstFrame/LastFrame 过滤；
// 当前 role 不在允许集时保留（防 DropdownButton 断言）；
// 切 role → updateRole 落库；移除 → 走 deleteEdgeWithUndo（与舞台删线同一条路：撤销卡「Link deleted」，
// 失败出「Failed to delete link」——原来静默吞掉）；空态文案。
//
// 变异对照：node_inputs_section.dart 改回 `removeEdge(...).catchError` ⇒「移除失败 ⇒ Failed to delete link」
// 与「点移除 → 边被删除」的撤销卡断言红。

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/core/di/preferences.dart';
import 'package:inkframe/core/di/providers.dart';
import 'package:inkframe/core/di/repositories.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/graph/input_resolver.dart';
import 'package:inkframe/core/interfaces/file_resolver_service.dart';
import 'package:inkframe/core/interfaces/toast_service.dart';
import 'package:inkframe/core/models/app_preferences.dart';
import 'package:inkframe/core/models/cost_model.dart';
import 'package:inkframe/core/models/provider_capabilities.dart' as caps;
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/models/commands/delete_nodes_command.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_history_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/current_take_controller.dart';
import 'package:inkframe/features/canvas/providers/inspector_pending_config.dart';
import 'package:inkframe/features/canvas/providers/node_inputs.dart';
import 'package:inkframe/features/canvas/widgets/node_inputs_section.dart';
import 'package:inkframe/features/notifications/providers/toast_service_provider.dart';
import 'package:inkframe/l10n/l10n_x.dart';
import 'package:inkframe/services/file_preferences_service.dart';
import 'package:inkframe/theme/app_theme.dart';
import 'package:inkframe/theme/components/ink_error_banner.dart';
import 'package:inkframe/theme/primitives/ink_dashed_slot.dart';

import '../../../_harness/fake_repositories.dart';
import '../../../_harness/fake_toast_service.dart';
import '../../../_harness/fake_unit_of_work.dart';
import '../../../_harness/test_app.dart';

const _kCanvasId = 'canvas-1';
const _kProjectId = 'proj-1';

class _FakeResolver implements FileResolverService {
  @override
  File resolve({
    required String projectId,
    required String canvasId,
    required String relativePath,
  }) => File('/fake/$projectId/$canvasId/$relativePath');

  @override
  File resolveInProject({
    required String projectId,
    required String relativePath,
  }) => File('/fake/$projectId/$relativePath');

  @override
  Directory canvasRoot({required String projectId, required String canvasId}) =>
      Directory.systemTemp;

  @override
  String toRelative({
    required String projectId,
    required String canvasId,
    required File source,
  }) => source.path;
}

/// 支持首帧、不支持尾帧（kling-v3 形态）。
const _firstFrameOnlyCaps = caps.ProviderCapabilities(
  providerId: 'kling-v3',
  region: caps.ProviderRegion.cn,
  modes: [caps.GenerationMode.textToVideo, caps.GenerationMode.imageToVideo],
  supportedRatios: [caps.AspectRatio.r16x9],
  supportedResolutions: [caps.Resolution.p720],
  supportedDurations: [5],
  supportedCameras: [],
  maxBatchSize: 1,
  maxRefImages: 0,
  refImagesIncludeKeyframes: false,
  supportsFirstFrame: true,
  supportsLastFrame: false,
  supportsNegativePrompt: false,
  supportsSeed: false,
  supportsSound: false,
  supportsBatch: false,
  supportsCancellation: true,
  supportsPolling: true,
  costModel: CostModel.perCall(usdPerCall: 0.1),
  maxConcurrentJobs: 1,
  qps: 1,
  burst: 1,
);

/// 首尾帧都支持（wanx-i2v 形态）。
const _bothFramesCaps = caps.ProviderCapabilities(
  providerId: 'wanx-i2v',
  region: caps.ProviderRegion.cn,
  modes: [caps.GenerationMode.imageToVideo],
  supportedRatios: [caps.AspectRatio.r16x9],
  supportedResolutions: [caps.Resolution.p720],
  supportedDurations: [5],
  supportedCameras: [],
  maxBatchSize: 1,
  maxRefImages: 0,
  refImagesIncludeKeyframes: false,
  supportsFirstFrame: true,
  supportsLastFrame: true,
  supportsNegativePrompt: false,
  supportsSeed: false,
  supportsSound: false,
  supportsBatch: false,
  supportsCancellation: true,
  supportsPolling: true,
  costModel: CostModel.perCall(usdPerCall: 0.1),
  maxConcurrentJobs: 1,
  qps: 1,
  burst: 1,
);

/// 图像形态：支持参考图但无首尾帧概念。
const _imageCaps = caps.ProviderCapabilities(
  providerId: 'wanx-image',
  region: caps.ProviderRegion.cn,
  modes: [caps.GenerationMode.textToImage, caps.GenerationMode.imageToImage],
  supportedRatios: [caps.AspectRatio.r1x1],
  supportedResolutions: [caps.Resolution.p1080],
  supportedDurations: [],
  supportedCameras: [],
  maxBatchSize: 1,
  maxRefImages: 1,
  refImagesIncludeKeyframes: false,
  supportsFirstFrame: false,
  supportsLastFrame: false,
  supportsNegativePrompt: true,
  supportsSeed: true,
  supportsSound: false,
  supportsBatch: false,
  supportsCancellation: true,
  supportsPolling: true,
  costModel: CostModel.perCall(usdPerCall: 0.02),
  maxConcurrentJobs: 1,
  qps: 1,
  burst: 1,
);

/// 软删必失败的边仓储（「移除」失败用）：控制器回滚内存、上抛 InkError。
class _FailingSoftDeleteEdgeRepository extends InMemoryEdgeRepository {
  @override
  Future<int> softDelete(String id) async =>
      throw const LocalIOError(extra: <String, Object?>{'op': 'softDelete'});
}

void main() {
  late InMemoryNodeRepository nodeRepo;
  late InMemoryEdgeRepository edgeRepo;
  late RecordingToastService toast;

  setUp(() {
    nodeRepo = InMemoryNodeRepository();
    edgeRepo = InMemoryEdgeRepository();
    toast = RecordingToastService();
  });

  /// 预置一条数据入边。
  Future<({CanvasNode target, String edgeId})> seed({
    String role = 'reference',
    String sourceRole = 'result',
    CanvasNodeType targetType = CanvasNodeType.video,
    String sourceLabel = 'SrcNode',
    String? sourceConfigId,
    Map<String, Object?> sourceTypeConfig = const <String, Object?>{},
  }) async {
    final sourceId = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'image',
      nodeRole: sourceRole,
      sourceNodeId: sourceConfigId,
      label: sourceLabel,
      typeConfig: sourceTypeConfig,
    );
    final targetId = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: targetType.name,
      nodeRole: 'config',
      label: 'cfg',
    );
    final edgeId = await edgeRepo.create(
      canvasId: _kCanvasId,
      sourceNodeId: sourceId,
      targetNodeId: targetId,
      edgeType: 'data',
      role: role,
    );
    final target = CanvasNode(
      id: targetId,
      label: 'cfg',
      type: targetType,
      role: NodeRole.config,
      canvasId: _kCanvasId,
      projectId: _kProjectId,
    );
    return (target: target, edgeId: edgeId);
  }

  Future<void> pump(
    WidgetTester tester,
    CanvasNode target,
    caps.ProviderCapabilities first, {
    List<caps.ProviderCapabilities> others = const [],
    String? lastVideo,
    Locale locale = const Locale('en'),
  }) async {
    await pumpInkApp(
      tester,
      Scaffold(
        body: SizedBox(
          width: 301,
          child: NodeInputsSection(targetNode: target),
        ),
      ),
      locale: locale,
      overrides: [
        providerCapabilitiesListProvider.overrideWithValue([first, ...others]),
        preferencesServiceProvider.overrideWithValue(
          InMemoryPreferencesService(AppPreferences(lastVideoProviderId: lastVideo)),
        ),
        nodeRepositoryProvider.overrideWith((ref) async => nodeRepo),
        edgeRepositoryProvider.overrideWith((ref) async => edgeRepo),
        unitOfWorkProvider.overrideWith(
          (ref) async => FakeUnitOfWork(FakeRepositoryScope(nodes: nodeRepo, edges: edgeRepo)),
        ),
        fileResolverServiceProvider.overrideWithValue(_FakeResolver()),
        toastServiceProvider.overrideWithValue(toast),
      ],
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(NodeInputsSection)),
    listen: false,
  );

  String thumbPath(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    return (image.imageProvider as FileImage).file.path;
  }

  testWidgets('IN-4.1 IN-4.3 无标题配置的首帧跟随当前 take，原地切换缩略图和编号', (tester) async {
    final s = await seed(role: 'first_frame', sourceRole: 'config', sourceLabel: '');
    final source = edgeRepo.rows[s.edgeId]!['source_node_id'] as String;
    Future<String> addTake(int number) async {
      final id = await nodeRepo.create(
        canvasId: _kCanvasId,
        type: 'image',
        nodeRole: 'result',
        sourceNodeId: source,
        typeConfig: {'image_url': 'images/$number.png'},
      );
      nodeRepo.rows[id]!['created_at'] = DateTime.utc(2026, 1, number);
      return id;
    }

    await addTake(2);
    final first = await addTake(1);
    await pump(tester, s.target, _bothFramesCaps);
    expect(find.text('Image · take 2'), findsOneWidget);
    expect(thumbPath(tester), endsWith('images/2.png'));

    final section = tester.element(find.byType(NodeInputsSection));
    final outcome = await containerOf(tester)
        .read(currentTakeControllerProvider(_kCanvasId))
        .setCurrent(first, l: section.l10n);
    expect(outcome, SetCurrentTakeOutcome.done);
    await tester.pump();
    expect(tester.element(find.byType(NodeInputsSection)), same(section));
    expect(find.text('Image · take 1'), findsOneWidget);
    expect(find.textContaining(source), findsNothing);
    expect(thumbPath(tester), endsWith('images/1.png'));
  });

  testWidgets('IN-4.2 首帧上游没有成片时显示中文原因，不显示缩略图', (tester) async {
    final s = await seed(role: 'first_frame', sourceRole: 'config', sourceLabel: '');
    await pump(tester, s.target, _bothFramesCaps, locale: const Locale('zh'));
    expect(find.text('上游还没有成片'), findsOneWidget);
    expect(find.text('图片'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  Future<void> checkPinnedName(WidgetTester tester, String label, String name) async {
    final config = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'image',
      nodeRole: 'config',
      label: label,
    );
    final s = await seed(
      role: 'first_frame',
      sourceConfigId: config,
      sourceLabel: '',
      sourceTypeConfig: {'image_url': 'one.png'},
    );
    final pinned = edgeRepo.rows[s.edgeId]!['source_node_id'] as String;
    nodeRepo.rows[pinned]!['created_at'] = DateTime.utc(2026, 1, 1);
    final latest = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'image',
      nodeRole: 'result',
      sourceNodeId: config,
      typeConfig: {'image_url': 'two.png'},
    );
    nodeRepo.rows[latest]!['created_at'] = DateTime.utc(2026, 1, 2);
    await pump(tester, s.target, _bothFramesCaps);
    expect(find.text('$name · take 1'), findsOneWidget);
    expect(thumbPath(tester), endsWith('one.png'));
    for (final id in nodeRepo.rows.keys) {
      expect(find.textContaining(id), findsNothing);
    }
  }

  testWidgets('IN-4.3 空标题产物显示配置名和 take 号，不显示节点 ID', (tester) async {
    await checkPinnedName(tester, 'Harbor', 'Harbor');
  });

  testWidgets('IN-4.3 产物和配置标题都为空时显示类型和 take 号，不显示节点 ID', (tester) async {
    await checkPinnedName(tester, '', 'Image');
  });

  testWidgets('按顺序解析数据入边，默认模型同时支持首尾帧', (tester) async {
    final s = await seed(role: 'last_frame', sourceTypeConfig: {'image_url': 'last.png'});
    final source = edgeRepo.rows[s.edgeId]!['source_node_id'] as String;
    final first = await edgeRepo.create(
      canvasId: _kCanvasId,
      sourceNodeId: source,
      targetNodeId: s.target.id,
      edgeType: 'data',
      role: 'first_frame',
      sortOrder: -1,
    );
    await edgeRepo.create(
      canvasId: _kCanvasId,
      sourceNodeId: source,
      targetNodeId: s.target.id,
      edgeType: 'narrative',
    );
    await pump(
      tester,
      s.target,
      _imageCaps,
      others: [_firstFrameOnlyCaps, _bothFramesCaps],
      lastVideo: 'removed',
    );
    final inputs = containerOf(tester).read(nodeInputsProvider(s.target));
    expect(inputs.caps, _bothFramesCaps);
    expect(inputs.rows.map((row) => row.edge.id), [first, s.edgeId]);
    expect(inputs.rows.first.resolution, isA<ResolvedImage>());
    expect(inputs.rows.last.resolution, isA<ResolvedImage>());
    expect(find.byType(Image), findsNWidgets(2));
  });

  testWidgets('移除后撤销，同序参考图仍按生成顺序显示', (tester) async {
    final s = await seed(
      targetType: CanvasNodeType.image,
      sourceTypeConfig: {'image_url': 'first.png'},
    );
    final second = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'image',
      nodeRole: 'result',
      typeConfig: {'image_url': 'second.png'},
    );
    final secondEdge = await edgeRepo.create(
      canvasId: _kCanvasId,
      sourceNodeId: second,
      targetNodeId: s.target.id,
      edgeType: 'data',
    );
    await pump(tester, s.target, _imageCaps);
    final container = containerOf(tester);
    final ctrl = container.read(canvasEdgesControllerProvider(_kCanvasId).notifier);
    final removed = await ctrl.removeEdge(s.edgeId);
    await tester.pump();
    expect(thumbPath(tester), endsWith('second.png'));
    await ctrl.restore(removed!);
    await tester.pumpAndSettle();
    final inputs = container.read(nodeInputsProvider(s.target));
    expect(inputs.rows.map((row) => row.edge.id), [s.edgeId, secondEdge]);
    expect((inputs.rows.first.resolution as ResolvedImage).storedPath, 'first.png');
  });

  testWidgets('IN-2.7 IN-4.2 未完成、视频、已删除的来源各有原因，文本保持原样', (tester) async {
    final s = await seed(sourceRole: 'config', targetType: CanvasNodeType.image);
    final video = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'video',
      nodeRole: 'result',
      typeConfig: {'video_url': 'clip.mp4', 'image_url': 'poster.png'},
    );
    final text = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'text',
      nodeRole: 'config',
      label: 'Notes',
    );
    final picture = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'image',
      nodeRole: 'result',
      typeConfig: {'image_url': 'reference.png'},
    );
    for (final id in [video, text, picture]) {
      await edgeRepo.create(
        canvasId: _kCanvasId,
        sourceNodeId: id,
        targetNodeId: s.target.id,
        edgeType: 'data',
      );
    }
    await pump(tester, s.target, _imageCaps);
    final c = containerOf(tester);
    expect(find.text('Inputs (1/1)'), findsOneWidget);
    await c.read(canvasNodesControllerProvider(_kCanvasId).notifier).removeNode(picture);
    await tester.pumpAndSettle();
    expect(find.text(picture), findsNothing);
    expect(find.text('No finished image yet'), findsOneWidget);
    expect(find.text('Source is a video'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Source deleted'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Inputs (0/1)'), findsOneWidget);
    expect(find.byIcon(Icons.link_off), findsNWidgets(4));

    await tester.tap(find.byIcon(Icons.link_off).last);
    await tester.pumpAndSettle();
    expect(find.text('Source deleted'), findsNothing);
    expect(await edgeRepo.listByCanvas(_kCanvasId), hasLength(3));

    final history = c.read(canvasHistoryControllerProvider(_kCanvasId).notifier);
    expect((await history.undo()).status, CanvasUndoStatus.done);
    await tester.pumpAndSettle();
    expect(find.text('Source deleted'), findsOneWidget);
    expect(await edgeRepo.listByCanvas(_kCanvasId), hasLength(4));
  });

  testWidgets('IN-1.4 删除视频来源后输入行写「来源已删除」、连线仍在；撤销后回到「上游是视频」', (tester) async {
    final targetId = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'image',
      nodeRole: 'config',
    );
    final video = await nodeRepo.create(
      canvasId: _kCanvasId,
      type: 'video',
      nodeRole: 'result',
      typeConfig: {'video_url': 'videos/t.mp4'},
    );
    await edgeRepo.create(
      canvasId: _kCanvasId,
      sourceNodeId: video,
      targetNodeId: targetId,
      edgeType: 'data',
    );
    final target = CanvasNodeMapping.fromRow(nodeRepo.rows[targetId]!);
    await pump(tester, target, _imageCaps, locale: const Locale('zh'));
    expect(find.text('上游是视频'), findsOneWidget);

    final c = containerOf(tester);
    final history = c.read(canvasHistoryControllerProvider(_kCanvasId).notifier);
    final nodes = c.read(canvasNodesControllerProvider(_kCanvasId).notifier);
    final deletion = await nodes.removeNode(video);
    history.record(DeleteNodesCommand([deletion!]));
    await tester.pumpAndSettle();
    expect(await edgeRepo.listByCanvas(_kCanvasId), hasLength(1));
    expect(find.text('来源已删除'), findsOneWidget);
    expect(find.text('上游是视频'), findsNothing);

    expect((await history.undo()).status, CanvasUndoStatus.done);
    await tester.pumpAndSettle();
    expect(await edgeRepo.listByCanvas(_kCanvasId), hasLength(1));
    expect(find.text('上游是视频'), findsOneWidget);
    expect(find.text('来源已删除'), findsNothing);
  });

  testWidgets('尾帧按上次使用、节点保存和待写补丁切换', (tester) async {
    final s = await seed(
      role: 'last_frame',
      sourceTypeConfig: {'image_url': 'last.png'},
    );
    await pump(
      tester,
      s.target,
      _imageCaps,
      others: [_firstFrameOnlyCaps, _bothFramesCaps],
      lastVideo: _bothFramesCaps.providerId,
    );
    expect(thumbPath(tester), endsWith('last.png'));
    final container = containerOf(tester);
    await container
        .read(canvasNodesControllerProvider(_kCanvasId).notifier)
        .replaceTypeConfig(s.target.id, {'provider_id': _firstFrameOnlyCaps.providerId});
    await tester.pump();
    final unused = find.text('Not used by this model');
    expect(tester.widget<Text>(unused).style?.color, tester.element(unused).inkColors.fg5);
    expect(find.byType(Image), findsNothing);
    container
        .read(inspectorPendingConfigProvider(s.target.id).notifier)
        .merge({'provider_id': _bothFramesCaps.providerId});
    await tester.pump();
    expect(find.text('Not used by this model'), findsNothing);
    expect(thumbPath(tester), endsWith('last.png'));
  });

  testWidgets('渲染 data 入边：来源 label + role 下拉 + 移除按钮', (tester) async {
    final s = await seed();
    await pump(tester, s.target, _bothFramesCaps);

    expect(find.text('SrcNode'), findsOneWidget);
    expect(find.byType(DropdownButton<EdgeRole>), findsOneWidget);
    expect(find.byIcon(Icons.link_off), findsOneWidget);
  });

  testWidgets('无入边 → 空态文案', (tester) async {
    const target = CanvasNode(
      id: 'lonely',
      label: 'cfg',
      type: CanvasNodeType.video,
      role: NodeRole.config,
      canvasId: _kCanvasId,
    );
    await pump(tester, target, _bothFramesCaps);

    expect(find.text('No input connections'), findsOneWidget);
  });

  testWidgets('supportsFirstFrame 且不支持尾帧 → 下拉有 First frame 无 Last frame', (
    tester,
  ) async {
    final s = await seed();
    await pump(tester, s.target, _firstFrameOnlyCaps);

    await tester.tap(find.byType(DropdownButton<EdgeRole>));
    await tester.pumpAndSettle();

    expect(find.text('First frame'), findsWidgets);
    expect(find.text('Last frame'), findsNothing);
  });

  testWidgets('图像能力（无首尾帧）→ 下拉只有 Reference', (tester) async {
    final s = await seed(targetType: CanvasNodeType.image);
    await pump(tester, s.target, _imageCaps);

    await tester.tap(find.byType(DropdownButton<EdgeRole>));
    await tester.pumpAndSettle();

    expect(find.text('Reference'), findsWidgets);
    expect(find.text('First frame'), findsNothing);
    expect(find.text('Last frame'), findsNothing);
  });

  testWidgets('已存 role 不在允许集 → 保留当前值不崩（钳制语义）', (tester) async {
    final s = await seed(role: 'last_frame');
    await pump(tester, s.target, _firstFrameOnlyCaps);

    expect(tester.takeException(), isNull);
    // 当前值仍展示为 Last frame（按钮上）。
    expect(find.text('Last frame'), findsOneWidget);
  });

  testWidgets('切到首帧后落库并显示缩略图', (tester) async {
    final s = await seed(sourceTypeConfig: {'image_url': 'images/a.png'});
    await pump(tester, s.target, _bothFramesCaps);
    expect(find.text('Not used by this model'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.byType(DropdownButton<EdgeRole>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First frame').last);
    await tester.pumpAndSettle();

    expect(edgeRepo.rows[s.edgeId]!['role'], 'first_frame');
    expect(thumbPath(tester), endsWith('images/a.png'));
    expect(find.text('Not used by this model'), findsNothing);
  });

  testWidgets('点移除 → 边被删除', (tester) async {
    final s = await seed();
    await pump(tester, s.target, _bothFramesCaps);

    await tester.tap(find.byIcon(Icons.link_off));
    await tester.pumpAndSettle();

    expect(await edgeRepo.listByCanvas(_kCanvasId), isEmpty);
    expect(toast.titles, <String>['Link deleted'], reason: '与舞台删线同一条路：进撤销栈 + 撤销卡');
    expect(toast.kinds, <ToastKind>[ToastKind.undo]);
    expect(toast.shown.single.primary?.label, 'Undo');
  });

  testWidgets('移除失败 ⇒ Failed to delete link（原来静默吞掉）', (tester) async {
    edgeRepo = _FailingSoftDeleteEdgeRepository();
    final s = await seed();
    await pump(tester, s.target, _bothFramesCaps);

    await tester.tap(find.byIcon(Icons.link_off));
    await tester.pumpAndSettle();

    expect(toast.titles, <String>['Failed to delete link']);
    expect(toast.kinds, <ToastKind>[ToastKind.error]);
    expect(toast.shown.single.primary, isNull, reason: '没删成，没有可撤销的东西');
    expect(find.text('SrcNode'), findsOneWidget, reason: '控制器回滚，这一行冒回来');
  });

  group('B3 参考图 UI 补完', () {
    testWidgets('IN-2.7 未完成的参考图不占配额', (tester) async {
      final s = await seed(targetType: CanvasNodeType.image);
      await pump(tester, s.target, _imageCaps); // maxRefImages: 1

      expect(find.text('Inputs (0/1)'), findsOneWidget);
    });

    testWidgets('IN-2.7 不支持的首帧不计入 n/max', (tester) async {
      final s = await seed(
        role: 'first_frame',
        targetType: CanvasNodeType.image,
        sourceTypeConfig: {'image_url': 'images/a.png'},
      );
      await pump(tester, s.target, _imageCaps);

      expect(find.text('Inputs (0/1)'), findsOneWidget);
      expect(find.text('Not used by this model'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('IN-2.7 两张已解析的参考图超限时显示警告', (tester) async {
      final s = await seed(
        targetType: CanvasNodeType.image,
        sourceTypeConfig: {'image_url': 'images/a.png'},
      );
      // 第二条 reference 边
      final src2 = await nodeRepo.create(
        canvasId: _kCanvasId,
        type: 'image',
        nodeRole: 'result',
        label: 'Src2',
        typeConfig: {'image_url': 'images/b.png'},
      );
      await edgeRepo.create(
        canvasId: _kCanvasId,
        sourceNodeId: src2,
        targetNodeId: s.target.id,
        edgeType: 'data',
        role: 'reference',
      );
      await pump(tester, s.target, _imageCaps); // maxRefImages: 1

      expect(find.text('Inputs (2/1)'), findsOneWidget);
      expect(find.textContaining('Exceeds provider limit'), findsOneWidget);
    });

    testWidgets('未超限 → 无忽略警告', (tester) async {
      final s = await seed(targetType: CanvasNodeType.image);
      await pump(tester, s.target, _imageCaps);

      expect(find.textContaining('Exceeds provider limit'), findsNothing);
    });

    testWidgets('空态用 InkDashedSlot 呈现', (tester) async {
      const target = CanvasNode(
        id: 'lonely',
        label: 'cfg',
        type: CanvasNodeType.video,
        role: NodeRole.config,
        canvasId: _kCanvasId,
        projectId: _kProjectId,
      );
      await pump(tester, target, _bothFramesCaps);

      expect(find.byType(InkDashedSlot), findsOneWidget);
      expect(find.text('No input connections'), findsOneWidget);
    });

    testWidgets('IN-4.1 单张首帧显示成片和缩略图（缺文件走占位不崩）', (tester) async {
      final s = await seed(
        role: 'first_frame',
        sourceTypeConfig: <String, Object?>{'image_url': 'images/a.png'},
      );
      await pump(tester, s.target, _bothFramesCaps);

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('SrcNode · final'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('IN-4.2 首帧没有成片时给出原因，不渲染缩略图', (tester) async {
      final s = await seed(role: 'first_frame');
      await pump(tester, s.target, _bothFramesCaps);

      expect(find.text('No finished image yet'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });

  group('LB-06 加载失败错误态', () {
    testWidgets('入边加载失败 → 错误横幅（不再误报"无入边"）', (tester) async {
      const target = CanvasNode(
        id: 'cfg',
        label: 'cfg',
        type: CanvasNodeType.video,
        role: NodeRole.config,
        canvasId: _kCanvasId,
        projectId: _kProjectId,
      );
      await pumpInkApp(
        tester,
        const Scaffold(
          body: NodeInputsSection(targetNode: target),
        ),
        locale: const Locale('en'),
        overrides: [
          nodeRepositoryProvider.overrideWith((ref) async => nodeRepo),
          // 边仓储 future 抛错 → edgesController 落 AsyncError。
          edgeRepositoryProvider.overrideWith(
            (ref) async => throw const LocalIOError(),
          ),
          fileResolverServiceProvider.overrideWithValue(_FakeResolver()),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.byType(InkErrorBanner), findsOneWidget);
      expect(
        find.text('Local disk I/O error. Check space and permissions.'),
        findsOneWidget,
      );
      expect(find.text('No input connections'), findsNothing);
    });
  });
}
