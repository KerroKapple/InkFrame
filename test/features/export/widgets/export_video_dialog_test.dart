// ExportVideoDialog —— 排序/勾选/上下移/文件名预校验/导出参数/成败反馈。
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/core/di/video_export.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/interfaces/file_resolver_service.dart';
import 'package:inkframe/core/interfaces/toast_service.dart';
import 'package:inkframe/core/interfaces/video_export_service.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/export/util/export_order.dart';
import 'package:inkframe/features/export/widgets/export_video_dialog.dart';
import 'package:inkframe/features/notifications/providers/toast_service_provider.dart';
import 'package:inkframe/theme/components/ink_error_banner.dart';
import 'package:inkframe/theme/components/ink_progress_bar.dart';

import '../../../_harness/fake_toast_service.dart';
import '../../../_harness/test_app.dart';

class _FakeVideoExportService implements VideoExportService {
  _FakeVideoExportService({this.error});

  final Object? error;
  final String result = 'exports/out.mp4';

  String? lastProjectId;
  List<String>? lastInputs;
  String? lastOutputBaseName;
  int? lastTotalDurationMs;
  void Function(double progress)? lastOnProgress;
  ExportCancelToken? lastToken;
  int calls = 0;
  Completer<String>? gate;

  @override
  Future<String> concat({
    required String projectId,
    required List<String> inputRelativePaths,
    String? outputBaseName,
    int? totalDurationMs,
    void Function(double progress)? onProgress,
    ExportCancelToken? cancelToken,
  }) async {
    calls++;
    lastProjectId = projectId;
    lastInputs = inputRelativePaths;
    lastOutputBaseName = outputBaseName;
    lastTotalDurationMs = totalDurationMs;
    lastOnProgress = onProgress;
    lastToken = cancelToken;
    final g = gate;
    if (g != null) return g.future;
    final e = error;
    if (e != null) throw e;
    return result;
  }
}

class _FakeFileResolver implements FileResolverService {
  _FakeFileResolver([this.root = 'Z:/fake']);

  final String root;

  @override
  File resolveInProject({
    required String projectId,
    required String relativePath,
  }) =>
      File('$root/$projectId/$relativePath');

  /// EX-1′ 起行首缩略图会走这里（画布相对路径）。指向不存在的路径即可——
  /// 断言的是「文件读不到时 errorBuilder 兜到占位」，不需要真图。
  @override
  File resolve({
    required String projectId,
    required String canvasId,
    required String relativePath,
  }) =>
      File('$root/$projectId/canvases/$canvasId/$relativePath');

  @override
  String toRelative({
    required String projectId,
    required String canvasId,
    required File source,
  }) =>
      throw UnimplementedError();

  @override
  Directory canvasRoot({required String projectId, required String canvasId}) =>
      throw UnimplementedError();
}

CanvasNode _videoResult(
  String label,
  double x,
  String file, {
  String? thumbnail,
  String? source,
  DateTime? createdAt,
}) =>
    CanvasNode(
      id: 'node-$label',
      label: label,
      type: CanvasNodeType.video,
      role: NodeRole.result,
      projectId: 'p1',
      canvasId: 'c1',
      // 默认一镜一 take（每行自己一个源）；传 [source] 才构造"同一镜的多个 take"。
      sourceNodeId: source ?? 'cfg-$label',
      createdAt: createdAt,
      typeConfig: <String, Object?>{
        'video_url': 'videos/$file',
        'thumbnail_url': ?thumbnail,
      },
      position: Offset(x, 0),
    );

/// 一个上游 config 节点（本身不可导出，只为让 `orderVideoNodesForExport`
/// 走真实的"按链排 config、再映射到各自产物"路径）。
CanvasNode _shotConfig(String id, {double x = 0}) => CanvasNode(
      id: id,
      label: id,
      type: CanvasNodeType.video,
      projectId: 'p1',
      canvasId: 'c1',
      position: Offset(x, 0),
    );

/// 各行复选框的勾选态，**按展示序**。
List<bool?> _checkboxValues(WidgetTester tester) => tester
    .widgetList<Checkbox>(find.byType(Checkbox))
    .map((Checkbox c) => c.value)
    .toList();

/// [toast]：要断言通知卡时传进来；不传也一律覆盖成记录版——导出成功会弹一张
/// 带 chime 的卡，真的通知中心会去起计时器、放提示音，测试里不该碰。
Future<void> _pumpDialog(
  WidgetTester tester, {
  required _FakeVideoExportService service,
  List<CanvasNode>? nodes,
  FileResolverService? resolver,
  List<CanvasNode> Function(List<CanvasNode>)? order,
  RecordingToastService? toast,
  Map<String, String> pinnedBySource = const <String, String>{},
  Set<String> alternateSourceIds = const <String>{},
}) async {
  // EX-1′ 起排序不在对话框内，走调用方同一条路径 orderVideoNodesForExport
  // （无 narrative 边时等价于旧的 position.x 升序）。[order] 可替换掉这一步，
  // 用来单独钉「对话框不重排」。
  final input = nodes ??
      <CanvasNode>[
        // 故意乱序：断言经排序后按 position.x 升序展示。
        _videoResult('B', 200, 'b.mp4'),
        _videoResult('A', 100, 'a.mp4'),
        _videoResult('C', 300, 'c.mp4'),
      ];
  final videoNodes = order != null
      ? order(input)
      : orderVideoNodesForExport(
          allNodes: input,
          edges: const <CanvasEdge>[],
        );
  await pumpInkApp(
    tester,
    Scaffold(
      body: Builder(
        builder: (ctx) => TextButton(
          onPressed: () => showExportVideoDialog(
            ctx,
            projectId: 'p1',
            videoNodes: videoNodes,
            candidatesInCanvasOrder: exportableVideoNodes(input),
            pinnedBySource: pinnedBySource,
            alternateSourceIds: alternateSourceIds,
          ),
          child: const Text('open'),
        ),
      ),
    ),
    overrides: <Override>[
      videoExportServiceProvider.overrideWithValue(service),
      fileResolverServiceProvider
          .overrideWithValue(resolver ?? _FakeFileResolver()),
      toastServiceProvider.overrideWithValue(toast ?? RecordingToastService()),
    ],
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  test('exportableVideoNodes：result+video+videoUrl+canvasId 全满足才入选', () {
    final valid = _videoResult('ok', 100, 'a.mp4');
    const noCanvas = CanvasNode(
      id: 'no-canvas',
      label: 'no-canvas',
      type: CanvasNodeType.video,
      role: NodeRole.result,
      projectId: 'p1',
      sourceNodeId: 'cfg-nc',
      typeConfig: <String, Object?>{'video_url': 'videos/x.mp4'},
    );
    const noUrl = CanvasNode(
      id: 'no-url',
      label: 'no-url',
      type: CanvasNodeType.video,
      role: NodeRole.result,
      canvasId: 'c1',
      sourceNodeId: 'cfg-nu',
    );
    const config = CanvasNode(
      id: 'cfg',
      label: 'cfg',
      type: CanvasNodeType.video,
      canvasId: 'c1',
      typeConfig: <String, Object?>{'video_url': 'videos/y.mp4'},
    );
    const image = CanvasNode(
      id: 'img',
      label: 'img',
      type: CanvasNodeType.image,
      role: NodeRole.result,
      canvasId: 'c1',
      sourceNodeId: 'cfg-img',
      typeConfig: <String, Object?>{'video_url': 'videos/z.mp4'},
    );

    expect(
      exportableVideoNodes(
        <CanvasNode>[valid, noCanvas, noUrl, config, image],
      ),
      <CanvasNode>[valid],
    );
  });

  // EX-1′ 新契约：对话框**照单全收**传入顺序,不再自己排。
  // 钉死这条,否则哪天有人在 initState 里"顺手补个 sort"就会静默盖掉链序,
  // 而上面那条 x 升序用例照样绿（无链时两者结果恰好相同）。
  testWidgets('对话框保持传入顺序,不自行按 position.x 重排', (tester) async {
    final service = _FakeVideoExportService();
    // 刻意让传入顺序与 position.x 相反。
    await _pumpDialog(
      tester,
      service: service,
      nodes: <CanvasNode>[
        _videoResult('C', 300, 'c.mp4'),
        _videoResult('B', 200, 'b.mp4'),
        _videoResult('A', 100, 'a.mp4'),
      ],
      order: (ns) => ns, // 绕开排序,直接把乱序喂进对话框
    );

    final yC = tester.getTopLeft(find.text('C')).dy;
    final yB = tester.getTopLeft(find.text('B')).dy;
    final yA = tester.getTopLeft(find.text('A')).dy;
    expect(yC, lessThan(yB), reason: '对话框不该重排');
    expect(yB, lessThan(yA), reason: '对话框不该重排');
  });

  testWidgets('缩略图：有 thumbnail_url 出图,缺失出占位图标', (tester) async {
    final service = _FakeVideoExportService();
    await _pumpDialog(
      tester,
      service: service,
      nodes: <CanvasNode>[
        _videoResult('A', 100, 'a.mp4', thumbnail: 'videos/a.jpg'),
        _videoResult('B', 200, 'b.mp4'),
      ],
    );

    // 有 thumbnail_url 的那行走 Image.file；文件在 fake resolver 下不存在,
    // errorBuilder 兜到占位——两行都应有 movie 占位图标,且不崩。
    expect(find.byIcon(Icons.movie_outlined), findsWidgets);
  });

  // 每行各属一镜（源互不相同）时，默认勾选 = 全选——去重只针对"同一镜的多个 take"，
  // 不该把普通画布的默认勾选改掉。
  testWidgets('列表按 position.x 升序展示 + 一镜一 take 时默认全选', (tester) async {
    final service = _FakeVideoExportService();
    await _pumpDialog(tester, service: service);

    expect(find.text('Export video'), findsOneWidget);
    final yA = tester.getTopLeft(find.text('A')).dy;
    final yB = tester.getTopLeft(find.text('B')).dy;
    final yC = tester.getTopLeft(find.text('C')).dy;
    expect(yA, lessThan(yB));
    expect(yB, lessThan(yC));

    for (final cb in tester.widgetList<Checkbox>(find.byType(Checkbox))) {
      expect(cb.value, isTrue);
    }
    expect(find.text('Earlier take'), findsNothing, reason: '没有被顶下去的 take');
  });

  testWidgets('IN-2 备选的当前 take 即使固定也标为备选，手动勾选后标记不变', (tester) async {
    final service = _FakeVideoExportService();
    await _pumpDialog(
      tester,
      service: service,
      nodes: [
        _videoResult('main', 100, 'main.mp4'),
        _videoResult('alt', 200, 'alt.mp4', source: 'alt', createdAt: DateTime.utc(2025)),
        _videoResult('old', 300, 'old.mp4', source: 'alt', createdAt: DateTime.utc(2024)),
      ],
      pinnedBySource: const {'alt': 'node-alt'},
      alternateSourceIds: const {'alt'},
    );
    expect(_checkboxValues(tester), [true, false, false]);
    expect(find.text('Alternate for this shot'), findsOneWidget);
    expect(find.text('Earlier take'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Alternate for this shot')).dy,
      closeTo(tester.getCenter(find.text('alt')).dy, 1),
    );
    expect(
      tester.getCenter(find.text('Earlier take')).dy,
      closeTo(tester.getCenter(find.text('old')).dy, 1),
    );

    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pump();
    expect(_checkboxValues(tester), [true, true, false]);
    expect(find.text('Alternate for this shot'), findsOneWidget);
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(service.lastInputs, ['canvases/c1/videos/main.mp4', 'canvases/c1/videos/alt.mp4']);
  });

  // BOARD 194：同一镜重跑过的旧 take 不再默认勾选。
  //
  // 改的是**默认勾选**而不是候选集：旧 take 照样列出、照样能手动勾回去——
  // 用户想导出旧版本时不需要绕路（候选集收窄就没有退路了）。
  group('同一镜的多个 take（BOARD 194）', () {
    Future<void> pumpTwoTakes(
      WidgetTester tester,
      _FakeVideoExportService service, {
      Map<String, String> pinnedBySource = const <String, String>{},
    }) =>
        _pumpDialog(
          tester,
          service: service,
          pinnedBySource: pinnedBySource,
          nodes: <CanvasNode>[
            _shotConfig('cfg-s1'),
            // 刻意让旧 take 的 position.x 更小：按 x 排会把旧的排前面，
            // 链序 + resultsFor 则是"新→旧成组"。
            _videoResult('old', 100, 'old.mp4',
                source: 'cfg-s1', createdAt: DateTime.utc(2026, 1, 1)),
            _videoResult('new', 200, 'new.mp4',
                source: 'cfg-s1', createdAt: DateTime.utc(2026, 8, 7)),
          ],
        );

    testWidgets('默认只勾最新那个,旧 take 仍列出（不收窄候选集）', (tester) async {
      final service = _FakeVideoExportService();
      await pumpTwoTakes(tester, service);

      // 候选集不收窄：两行都在。
      expect(find.text('new'), findsOneWidget);
      expect(find.text('old'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('new')).dy,
        lessThan(tester.getTopLeft(find.text('old')).dy),
        reason: '链序把最新 take 排在本镜组首位',
      );

      // 默认勾选只有最新那个。
      expect(_checkboxValues(tester), <bool?>[true, false]);
    });

    testWidgets('默认勾选直接导出 → 只含最新 take（现象即此卡）', (tester) async {
      final service = _FakeVideoExportService();
      await pumpTwoTakes(tester, service);

      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();

      expect(service.lastInputs, <String>['canvases/c1/videos/new.mp4']);
    });

    testWidgets('旧 take 能手动勾回来 → 导出两条都在', (tester) async {
      final service = _FakeVideoExportService();
      await pumpTwoTakes(tester, service);

      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump();
      expect(_checkboxValues(tester), <bool?>[true, true]);
      // 标记是关于数据的事实（"同镜有更新的 take"），不跟勾选态——勾回来之后
      // 它仍然是旧 take，标记不该消失。
      expect(find.text('Earlier take'), findsOneWidget);

      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();

      expect(service.lastInputs, <String>[
        'canvases/c1/videos/new.mp4',
        'canvases/c1/videos/old.mp4',
      ]);
    });

    testWidgets('被顶下去的那行有「旧 take」标记,最新那行没有', (tester) async {
      final service = _FakeVideoExportService();
      await pumpTwoTakes(tester, service);

      // 标记只有一个——挂在旧 take 那行（y 坐标与 'old' 同高）。
      expect(find.text('Earlier take'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Earlier take')).dy,
        greaterThan(tester.getTopLeft(find.text('new')).dy),
      );
    });

    // tc-set-current 起：被顶下去的最新那行不再写「旧 take」，而是「未采用」（比固定的当前新）；固定的那行标「固定」。
    testWidgets('pinnedBySource 指向旧 take → 默认勾旧的；最新那行标「未采用」、固定那行标「固定」', (tester) async {
      final service = _FakeVideoExportService();
      await pumpTwoTakes(
        tester,
        service,
        pinnedBySource: const <String, String>{'cfg-s1': 'node-old'},
      );

      // 列表序不变（新→旧成组），默认勾选换成固定的那条。
      expect(
        tester.getTopLeft(find.text('new')).dy,
        lessThan(tester.getTopLeft(find.text('old')).dy),
      );
      expect(_checkboxValues(tester), <bool?>[false, true]);

      // 标记跟着当前集走：最新那行（与 'new' 同一行）「未采用」，固定的 'old' 那行「固定」，没有「旧 take」。
      expect(find.text('Earlier take'), findsNothing);
      expect(find.text('Not used'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Not used')).dy, lessThan(tester.getTopLeft(find.text('old')).dy));
      expect(find.text('Pinned'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Pinned')).dy, greaterThan(tester.getTopLeft(find.text('new')).dy));

      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      expect(service.lastInputs, <String>['canvases/c1/videos/old.mp4']);
    });

    // 变异：行尾标记不分「未采用」（比当前新的也写「旧 take」）⇒ 本条红。
    testWidgets('固定的当前行标「固定」，更新的行标「未采用」，更旧的仍「旧 take」', (tester) async {
      await _pumpDialog(
        tester,
        service: _FakeVideoExportService(),
        pinnedBySource: const <String, String>{'cfg-s1': 'node-mid'},
        nodes: <CanvasNode>[
          _shotConfig('cfg-s1'),
          _videoResult('early', 100, 'early.mp4', source: 'cfg-s1', createdAt: DateTime.utc(2026, 1, 1)),
          _videoResult('mid', 200, 'mid.mp4', source: 'cfg-s1', createdAt: DateTime.utc(2026, 2, 1)),
          _videoResult('late', 300, 'late.mp4', source: 'cfg-s1', createdAt: DateTime.utc(2026, 3, 1)),
        ],
      );

      double rowY(String label) => tester.getTopLeft(find.text(label)).dy;
      expect(find.text('Pinned'), findsOneWidget);
      // 徽标与标题同一行（徽标有 2px 上下内边距，顶边差几像素；行距远大于此）。
      expect(rowY('Pinned'), closeTo(rowY('mid'), 8), reason: '固定的当前行');
      expect(find.text('Not used'), findsOneWidget);
      expect(rowY('Not used'), closeTo(rowY('late'), 8), reason: '比固定的新');
      expect(find.text('Earlier take'), findsOneWidget);
      expect(rowY('Earlier take'), closeTo(rowY('early'), 8), reason: '比固定的旧');
      // 默认勾选仍由当前集定：只勾固定的 mid（展示序 late / mid / early）。
      expect(_checkboxValues(tester), <bool?>[false, true, false]);
    });
  });

  testWidgets('全选直接导出：按 x 序透传项目相对路径，文件名留空 → null', (tester) async {
    final service = _FakeVideoExportService();
    await _pumpDialog(tester, service: service);

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    expect(service.lastProjectId, 'p1');
    expect(service.lastInputs, <String>[
      'canvases/c1/videos/a.mp4',
      'canvases/c1/videos/b.mp4',
      'canvases/c1/videos/c.mp4',
    ]);
    expect(service.lastOutputBaseName, isNull);
  });

  testWidgets('取消勾选 + 上移重排 → 导出仅含选中项且按新顺序', (tester) async {
    final service = _FakeVideoExportService();
    await _pumpDialog(tester, service: service);

    // 展示序 [A,B,C]：取消勾选 B（index 1）。
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pump();
    // C 上移两次：[A,B,C] → [A,C,B] → [C,A,B]。
    await tester.tap(find.byIcon(Icons.arrow_upward).at(2));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward).at(1));
    await tester.pump();

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    expect(service.lastInputs, <String>[
      'canvases/c1/videos/c.mp4',
      'canvases/c1/videos/a.mp4',
    ]);
  });

  testWidgets('非法文件名 → 导出按钮禁用 + 提示文案', (tester) async {
    final service = _FakeVideoExportService();
    await _pumpDialog(tester, service: service);

    await tester.enterText(find.byType(TextField), 'a/b');
    await tester.pump();

    expect(
      find.text(
        'File name cannot contain \\ / : * ? " < > |, \'..\', '
        'control characters, or reserved device names',
      ),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('合法文件名 → outputBaseName 原样透传（trim 后）', (tester) async {
    final service = _FakeVideoExportService();
    await _pumpDialog(tester, service: service);

    await tester.enterText(find.byType(TextField), '  my_cut  ');
    await tester.pump();
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    expect(service.lastOutputBaseName, 'my_cut');
  });

  testWidgets('ffmpeg_not_found → 专门文案内嵌 banner（不弹通知卡），对话框保持打开',
      (tester) async {
    final service = _FakeVideoExportService(
      error: const LocalIOError(
        extra: <String, Object?>{'reason': 'ffmpeg_not_found'},
      ),
    );
    final toast = RecordingToastService();
    await _pumpDialog(tester, service: service, toast: toast);

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'ffmpeg not found — install it and retry (set the INKFRAME_FFMPEG '
        'environment variable to use a custom location)',
      ),
      findsOneWidget,
    );
    // 债144①：失败提示内嵌对话框——对话框留着可改了重试，错误就在按钮旁边。
    // 当初挪进来是因为旧 SnackBar 弹在 barrier 之下看不见；通知卡虽然画在
    // 所有路由之上，失败也不另弹一张——同一件事不报两遍。
    expect(toast.shown, isEmpty);
    expect(find.byType(InkErrorBanner), findsOneWidget);
    expect(find.text('Export video'), findsOneWidget);
  });

  // BOARD 171：成片已渲染好、只是覆盖不了同名旧文件（典型是它在播放器里开着）。
  // 通用文案「本地磁盘读写错误」会让用户以为白跑了一轮、再渲一遍——而成片
  // 其实就在旁边。专门文案必须说出它的文件名。
  testWidgets('output_replace_failed → 说出保留下来的成片文件名，不走通用文案',
      (tester) async {
    final service = _FakeVideoExportService(
      error: const LocalIOError(
        extra: <String, Object?>{
          'reason': 'output_replace_failed',
          'partial_relative_path': 'exports/ep01.mp4.partial',
        },
      ),
    );
    await _pumpDialog(tester, service: service);

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    expect(find.textContaining('ep01.mp4.partial'), findsOneWidget,
        reason: '用户得知道成片在哪，才不会再渲一遍');
    expect(find.textContaining('may be open in a video player'), findsOneWidget);
    expect(
      find.text('Local disk I/O error. Check space and permissions.'),
      findsNothing,
      reason: '通用文案会让人以为这一轮白跑了',
    );
    expect(find.byType(InkErrorBanner), findsOneWidget);
  });

  testWidgets('其他 LocalIOError → 通用 errorLocalIO 文案内嵌 banner，可重试', (tester) async {
    final service = _FakeVideoExportService(
      error: const LocalIOError(
        extra: <String, Object?>{'reason': 'export_io_failed'},
      ),
    );
    final toast = RecordingToastService();
    await _pumpDialog(tester, service: service, toast: toast);

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    expect(
      find.text('Local disk I/O error. Check space and permissions.'),
      findsOneWidget,
    );
    expect(toast.shown, isEmpty, reason: '失败只内嵌在对话框里，不另弹通知卡');
    // 失败后按钮回可用（可改名重试）。
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('成功 → 关对话框 + 成功通知卡（带 chime）报相对路径 + 「复制路径」按钮复制绝对路径',
      (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add(
            (call.arguments as Map<Object?, Object?>)['text']! as String,
          );
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final service = _FakeVideoExportService();
    final toast = RecordingToastService();
    await _pumpDialog(tester, service: service, toast: toast);

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    expect(find.text('Export video'), findsNothing);
    expect(toast.titles, <String>['Exported to exports/out.mp4']);
    final RecordedToast done = toast.shown.single;
    expect(done.kind, ToastKind.success);
    expect(done.chime, isTrue,
        reason: '导出是一段长任务，跑完时用户未必还盯着屏幕——到达时按设置响一声');
    expect(done.primary?.label, 'Copy path');

    // 记录版不画卡片，直接按下主按钮——与用户点「复制路径」走同一个回调。
    done.primary!.onPressed();
    await tester.pumpAndSettle();
    expect(copied, <String>['Z:/fake/p1/exports/out.mp4']);
    expect(
      toast.titles,
      <String>['Exported to exports/out.mp4', 'Path copied to clipboard'],
    );
    expect(toast.kinds, <ToastKind>[ToastKind.success, ToastKind.info]);
    expect(toast.shown.last.chime, isFalse,
        reason: '「已复制」是对刚才那一下的即时回应，不响');
  });

  testWidgets('busy 态：不确定进度条 + 导出按钮与输出名输入禁用', (tester) async {
    final service = _FakeVideoExportService()..gate = Completer<String>();
    await _pumpDialog(tester, service: service);

    await tester.tap(find.text('Export'));
    await tester.pump();

    expect(find.byType(InkProgressBar), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    final input = tester.widget<TextField>(find.byType(TextField));
    expect(input.enabled, isFalse);

    service.gate!.complete('exports/out.mp4');
    await tester.pumpAndSettle();
    expect(find.text('Export video'), findsNothing);
  });

  testWidgets('busy 进度：onProgress → 进度条 determinate；取消按钮 → token 取消',
      (tester) async {
    final service = _FakeVideoExportService()..gate = Completer<String>();
    await _pumpDialog(tester, service: service);

    await tester.tap(find.text('Export'));
    await tester.pump();

    // 初始分母未知（测试节点无 duration_ms）→ indeterminate。
    var bar = tester.widget<InkProgressBar>(find.byType(InkProgressBar));
    expect(bar.value, isNull);

    service.lastOnProgress!(0.4);
    await tester.pump();
    bar = tester.widget<InkProgressBar>(find.byType(InkProgressBar));
    expect(bar.value, 0.4);

    // busy 期取消导出按钮可点，footer 关闭按钮禁用。
    await tester.tap(find.text('Cancel export'));
    await tester.pump();
    expect(service.lastToken!.isCancelled, isTrue);

    // 服务契约：取消收敛为 CancelledError → 对话框回可编辑态，无错误 banner。
    service.gate!.completeError(
      const CancelledError.byUser(
        extra: <String, Object?>{'reason': 'export_cancelled'},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Export video'), findsOneWidget, reason: '取消后对话框保持打开');
    expect(find.byType(InkProgressBar), findsNothing, reason: '回到非 busy 态');
    expect(find.byType(InkErrorBanner), findsNothing, reason: '取消不是错误');
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNotNull, reason: '可重新导出');
  });

  testWidgets('同名输出已存在 → 覆盖警示行；改名后消失（债144②）', (tester) async {
    final root = Directory.systemTemp.createTempSync('exp_dup_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    File('${root.path}/p1/exports/dup.mp4')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(const <int>[1]);

    final service = _FakeVideoExportService();
    await _pumpDialog(
      tester,
      service: service,
      resolver: _FakeFileResolver(root.path),
    );

    await tester.enterText(find.byType(TextField), 'dup');
    await tester.pump();
    expect(
      find.text('A file with this name already exists — exporting will '
          'overwrite it.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'dup2');
    await tester.pump();
    expect(
      find.text('A file with this name already exists — exporting will '
          'overwrite it.'),
      findsNothing,
    );
  });

  testWidgets('busy 期覆盖警示被屏蔽（评审 P2-5：不被自家在途产物触发）', (tester) async {
    final root = Directory.systemTemp.createTempSync('exp_dup2_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    File('${root.path}/p1/exports/dup.mp4')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(const <int>[1]);

    final service = _FakeVideoExportService()..gate = Completer<String>();
    await _pumpDialog(
      tester,
      service: service,
      resolver: _FakeFileResolver(root.path),
    );

    await tester.enterText(find.byType(TextField), 'dup');
    await tester.pump();
    const warning = 'A file with this name already exists — exporting will '
        'overwrite it.';
    expect(find.text(warning), findsOneWidget);

    await tester.tap(find.text('Export'));
    await tester.pump();
    expect(find.text(warning), findsNothing, reason: 'busy 期不显示覆盖警示');

    service.gate!.complete('exports/dup.mp4');
    await tester.pumpAndSettle();
    expect(find.text('Export video'), findsNothing);
  });
}
