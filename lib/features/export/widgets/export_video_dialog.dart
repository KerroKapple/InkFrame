// 导出视频对话框：video result 勾选（默认**每镜当前一条**，见
// `util/export_take_selection.dart`）+ 手动排序（默认序由
// `util/export_order.dart` 按 narrative 链算好后传入，无链退回 position.x）
// + 输出名预校验 + concat 触发与成败反馈。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/file_resolver.dart';
import '../../../core/errors/ink_error.dart';
import '../../../core/interfaces/file_resolver_service.dart';
import '../../../core/interfaces/toast_service.dart';
import '../../../l10n/l10n_x.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/components/close_route.dart';
import '../../../theme/components/ink_error_banner.dart';
import '../../../theme/components/ink_input.dart';
import '../../../theme/components/ink_progress_bar.dart';
import '../../../theme/tokens.dart';
import '../../canvas/models/canvas_node.dart';
import '../../canvas/util/take_status.dart';
import '../../notifications/providers/toast_service_provider.dart';
import '../providers/export_controller.dart';
import '../util/export_file_name.dart';
import '../util/export_take_selection.dart';

/// 行首缩略图尺寸（16:9，够认出镜头又不撑高行）。
const double _kThumbWidth = 64;
const double _kThumbHeight = 36;

/// 打开导出对话框。[videoNodes] 是展示序，须已由 `resolveVideoExportOrder` 过滤并排好
/// （EX-1′ 起排序移出对话框——链序需要全量节点与边，对话框只拿得到 video result 子集）。
///
/// [candidatesInCanvasOrder]：同一批产物的**画布原序**，判「每镜当前 take」用它而不用展示序——
/// 缺 created_at 的产物按候选列表逆序判新旧，展示序已按新→旧重排过，拿它判会把最旧的当成最新。
/// 不传 = 用 [videoNodes]。
///
/// [alternateSourceIds]：本镜备选的配置 id（同一镜从关键帧拉出几个首帧视频时，序列不播的那几个，
/// 见 `resolveVideoExportOrder`）。它们名下的 take 照样列出，整组默认不勾，当前那条标「本镜备选」。
///
/// [pinnedBySource]：配置节点 id → 它固定的产物 id（`pinnedResultIdsBySource`）。
/// [videoNodes] 里没有配置节点，固定 id 只能由调用方从全量节点里算好传进来；
/// 缺省为空 = 没有固定，默认勾每镜最新那条。
Future<void> showExportVideoDialog(
  BuildContext context, {
  required String projectId,
  required List<CanvasNode> videoNodes,
  List<CanvasNode>? candidatesInCanvasOrder,
  Map<String, String> pinnedBySource = const <String, String>{},
  Set<String> alternateSourceIds = const <String>{},
}) {
  final initialSelection = currentTakeNodeIds(
    candidatesInCanvasOrder ?? videoNodes,
    pinnedBySource: pinnedBySource,
    alternateSourceIds: alternateSourceIds,
  );
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ExportVideoDialog(
      projectId: projectId,
      videoNodes: videoNodes,
      initialSelection: initialSelection,
      pinnedBySource: pinnedBySource,
      alternateSourceIds: alternateSourceIds,
    ),
  );
}

class _ExportVideoDialog extends ConsumerStatefulWidget {
  const _ExportVideoDialog({
    required this.projectId,
    required this.videoNodes,
    required this.initialSelection,
    required this.pinnedBySource,
    required this.alternateSourceIds,
  });

  final String projectId;
  final List<CanvasNode> videoNodes;

  /// 默认勾选集（BOARD 194）：每镜当前 take（固定的 ?? 最新的），本镜备选整组不在内。两处用：
  /// 默认勾选 = 它；不在其中的行就是这一镜不导出的那几条，给「旧 take」/「本镜备选」标记。
  ///
  /// 与 [_ExportVideoDialogState._selected] 分开存是刻意的：勾选态会被用户改，而「这行是不是旧 take」
  /// 是关于数据的事实，不随勾选变。
  final Set<String> initialSelection;
  final Map<String, String> pinnedBySource;
  final Set<String> alternateSourceIds;

  @override
  ConsumerState<_ExportVideoDialog> createState() => _ExportVideoDialogState();
}

class _ExportVideoDialogState extends ConsumerState<_ExportVideoDialog> {
  late final List<CanvasNode> _rows;

  /// 每行在同镜里的 take 状态（canvas/util/take_status.dart，与画布卡片 / 历史页同一判据），定行尾标记：
  /// 本镜备选的当前 take「本镜备选」、固定的当前 take「固定」、比固定的当前新「未采用」、其余非当前「旧 take」。
  /// 行里没有配置节点，固定 id 只能按 [_ExportVideoDialog.pinnedBySource] 显式传。同样是数据事实，不随勾选变。
  late final Map<String, ResultTakeStatus?> _takeStatus;
  late final Set<String> _selected;
  final TextEditingController _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    // 顺序由调用方 resolveVideoExportOrder 定（narrative 链序，无链退回
    // position.x）——这里只照单全收，用户仍可手动上下移。
    _rows = <CanvasNode>[...widget.videoNodes];
    // **只改默认勾选，不改候选集**：旧 take 与本镜备选照样列出、照样能手动勾回去。
    _selected = <String>{...widget.initialSelection};
    _takeStatus = <String, ResultTakeStatus?>{
      for (final CanvasNode n in _rows)
        n.id: resultTakeStatusOf(
          n,
          _rows,
          pinnedResultId: n.sourceNodeId == null ? null : widget.pinnedBySource[n.sourceNodeId],
        ),
    };
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String get _trimmedName => _nameCtrl.text.trim();

  bool get _nameValid =>
      _trimmedName.isEmpty || isValidExportBaseName(_trimmedName);

  /// 债144②：合法非空名与既有 `exports/<name>.mp4` 同名时给覆盖警示（不阻断）。
  bool get _wouldOverwrite {
    final name = _trimmedName;
    if (name.isEmpty || !isValidExportBaseName(name)) return false;
    try {
      return ref
          .read(fileResolverServiceProvider)
          .resolveInProject(
            projectId: widget.projectId,
            relativePath: 'exports/$name.mp4',
          )
          .existsSync();
    } on PathSecurityError {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = context.inkColors;
    final typo = context.inkTypography;
    final state = ref.watch(exportControllerProvider);
    final busy = state is ExportVideoBusy;
    final canExport = !busy && _selected.isNotEmpty && _nameValid;

    return PopScope(
      canPop: !busy,
      child: Dialog(
        backgroundColor: colors.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(InkRadius.lg),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
          child: Padding(
            padding: const EdgeInsets.all(InkSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l.exportVideoDialogTitle,
                  style: typo.sectionTitle.copyWith(color: colors.fg1),
                ),
                const SizedBox(height: InkSpacing.xs),
                Text(
                  l.exportVideoDialogHint,
                  style: typo.meta.copyWith(color: colors.fg3),
                ),
                const SizedBox(height: InkSpacing.md),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _rows.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: InkSpacing.xs),
                    itemBuilder: (context, i) => _row(context, i, busy: busy),
                  ),
                ),
                const SizedBox(height: InkSpacing.md),
                Text(
                  l.exportVideoOutputNameLabel,
                  style: typo.bodyStrong.copyWith(color: colors.fg2),
                ),
                const SizedBox(height: InkSpacing.xs),
                InkInput(
                  controller: _nameCtrl,
                  hintText: l.exportVideoOutputNameHint,
                  enabled: !busy,
                  onChanged: (_) => setState(() {}),
                ),
                if (!_nameValid) ...<Widget>[
                  const SizedBox(height: InkSpacing.xs),
                  Text(
                    l.exportVideoInvalidName,
                    style: typo.meta.copyWith(color: colors.danger),
                  ),
                // busy 期屏蔽：导出自己写盘期间警示会被自家产物触发（评审 P2-5；
                // 服务层已走 .partial+rename，此守卫兜 UI 语义——busy 期该行无意义）。
                ] else if (!busy && _wouldOverwrite) ...<Widget>[
                  const SizedBox(height: InkSpacing.xs),
                  Text(
                    l.exportVideoOverwriteWarning,
                    // 提示不是错误：fg3 而非 danger。
                    style: typo.meta.copyWith(color: colors.fg3),
                  ),
                ],
                if (state is ExportVideoBusy) ...<Widget>[
                  const SizedBox(height: InkSpacing.md),
                  InkProgressBar(value: state.progress),
                  const SizedBox(height: InkSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => ref
                          .read(exportControllerProvider.notifier)
                          .cancelExport(),
                      child: Text(l.exportVideoCancelExport),
                    ),
                  ),
                ],
                if (state is ExportVideoFailure) ...<Widget>[
                  const SizedBox(height: InkSpacing.md),
                  // 债144①：失败提示内嵌对话框——对话框留着可改了重试，错误就在
                  // 按钮旁边，不另弹通知卡（当初挪进来，是因为旧 SnackBar 弹在
                  // barrier 之下易漏看）。
                  InkErrorBanner(message: _failureText(state.error)),
                ],
                const SizedBox(height: InkSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    TextButton(
                      onPressed:
                          busy ? null : () => Navigator.of(context).pop(),
                      child: Text(l.commonCancel),
                    ),
                    const SizedBox(width: InkSpacing.sm),
                    FilledButton(
                      onPressed: canExport ? _onExport : null,
                      child: Text(l.exportVideoStart),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int index, {required bool busy}) {
    final l = context.l10n;
    final colors = context.inkColors;
    final typo = context.inkTypography;
    final node = _rows[index];
    final fileName = node.videoUrl?.split('/').last ?? '';
    final title = node.label.isEmpty ? fileName : node.label;
    final canMoveUp = !busy && index > 0;
    final canMoveDown = !busy && index < _rows.length - 1;

    return Row(
      children: <Widget>[
        _thumbnail(context, node),
        const SizedBox(width: InkSpacing.sm),
        Checkbox(
          value: _selected.contains(node.id),
          onChanged: busy
              ? null
              : (v) => setState(() {
                    if (v ?? false) {
                      _selected.add(node.id);
                    } else {
                      _selected.remove(node.id);
                    }
                  }),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      title,
                      style: typo.body.copyWith(color: colors.fg1),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // 默认没勾的那几行得说清为什么：这一镜序列播的是另一个首帧视频（→「本镜备选」）、同一镜当前用的
                  // 是另一个 take（更新的 →「旧 take」，或被固定的那个、而它比固定的新 →「未采用」）（勾回来仍然可以）；
                  // 固定的那行标「固定」。标记跟的是数据事实，不跟勾选态。
                  if (_badgeOf(context, node) case final String badge) ...<Widget>[
                    const SizedBox(width: InkSpacing.xs),
                    _takeBadge(context, badge),
                  ],
                ],
              ),
              Text(
                fileName,
                style: typo.meta.copyWith(color: colors.fg3),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: l.exportVideoMoveUp,
          icon: Icon(
            Icons.arrow_upward,
            size: InkSpacing.md,
            color: canMoveUp ? colors.fg2 : colors.fg4,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          splashRadius: 16,
          onPressed: canMoveUp ? () => _move(index, -1) : null,
        ),
        IconButton(
          tooltip: l.exportVideoMoveDown,
          icon: Icon(
            Icons.arrow_downward,
            size: InkSpacing.md,
            color: canMoveDown ? colors.fg2 : colors.fg4,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          splashRadius: 16,
          onPressed: canMoveDown ? () => _move(index, 1) : null,
        ),
      ],
    );
  }

  /// 行尾标记的文案（四态）：本镜备选配置的当前 take →「本镜备选」（哪怕它是固定的：这一镜交付的是首选
  /// 那条，这行没勾是因为它是备选，不是因为旧）；固定的当前 take →「固定」；比固定的当前新 →「未采用」；
  /// 其余不在默认勾选集的（同镜当前用的是更新的那条）→「旧 take」（BOARD 194）；当前且没固定 → 不标。
  String? _badgeOf(BuildContext context, CanvasNode node) {
    final l = context.l10n;
    final ResultTakeStatus? s = _takeStatus[node.id];
    if (s == null) return null;
    if (s.current && widget.alternateSourceIds.contains(node.sourceNodeId)) {
      return l.exportVideoAlternateTake;
    }
    if (s.pinned) return l.takePinnedBadge;
    if (s.notAdopted) return l.takeNotAdopted;
    if (!widget.initialSelection.contains(node.id)) return l.exportVideoOlderTake;
    return null;
  }

  /// 行尾的弱化徽标（「本镜备选 / 固定 / 未采用 / 旧 take」）。
  /// 形制与画廊瓦片的角标同源（micro + InkRadius.xs），但用 surface2/fg3 而非
  /// accent——它是「这行为什么勾 / 没勾」的说明，不是高亮。
  Widget _takeBadge(BuildContext context, String text) {
    final colors = context.inkColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: InkSpacing.xs,
        vertical: InkSpacing.s2,
      ),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(InkRadius.xs),
      ),
      child: Text(
        text,
        style: context.inkTypography.micro.copyWith(color: colors.fg3),
      ),
    );
  }

  /// 行首缩略图（EX-1′；与 GA-1 画廊同源——读节点已落库的 `thumbnail_url`，
  /// 不现场抽帧）。缺缩略图 / 文件已不在 / 解码失败一律回退图标占位：导出列表
  /// 的用途是认镜头，缩略图缺失不该让整行不可用。
  Widget _thumbnail(BuildContext context, CanvasNode node) {
    final colors = context.inkColors;
    final rel = node.thumbnailUrl;
    final canvasId = node.canvasId;
    File? file;
    if (rel != null && canvasId != null) {
      try {
        file = ref.read(fileResolverServiceProvider).resolve(
              projectId: widget.projectId,
              canvasId: canvasId,
              relativePath: rel,
            );
      } on PathSecurityError {
        file = null;
      }
    }

    Widget placeholder() => ColoredBox(
          color: colors.surface2,
          child: Icon(
            Icons.movie_outlined,
            size: InkSpacing.md,
            color: colors.fg4,
          ),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(InkRadius.sm),
      child: SizedBox(
        width: _kThumbWidth,
        height: _kThumbHeight,
        child: file == null
            ? placeholder()
            : Image.file(
                file,
                fit: BoxFit.cover,
                // 按显示宽解码，避免 1080p 首帧整张进内存（ME-26）。
                cacheWidth:
                    (_kThumbWidth * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                errorBuilder: (_, _, _) => placeholder(),
              ),
      ),
    );
  }

  void _move(int index, int delta) {
    setState(() {
      final node = _rows.removeAt(index);
      _rows.insert(index + delta, node);
    });
  }

  Future<void> _onExport() async {
    final l = context.l10n;
    // 通知出口与 navigator 都在 await 前取好：成功要先关对话框再提示，
    // 那之后本 State 的 context 和 ref 已经不能用了。
    final toast = ref.read(toastServiceProvider);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final resolver = ref.read(fileResolverServiceProvider);
    final ordered = <CanvasNode>[
      for (final n in _rows)
        if (_selected.contains(n.id)) n,
    ];
    final name = _trimmedName;

    await ref.read(exportControllerProvider.notifier).export(
          projectId: widget.projectId,
          nodes: ordered,
          outputBaseName: name.isEmpty ? null : name,
        );
    if (!mounted) return;

    switch (ref.read(exportControllerProvider)) {
      case ExportVideoSuccess(:final relativePath):
        final absolutePath = _absolutePath(resolver, relativePath);
        navigator.closeRoute(route);
        // 导出是一段长任务（ffmpeg 拼接），跑完时用户未必还盯着屏幕：成功卡带 chime。
        toast.show(
          l.exportVideoSuccess(relativePath),
          kind: ToastKind.success,
          chime: true,
          primary: absolutePath == null
              ? null
              : ToastAction(l.exportVideoCopyPath, () async {
                  await Clipboard.setData(ClipboardData(text: absolutePath));
                  // 「已复制」是对刚才那一下的即时回应：普通提示，不响。
                  toast.show(l.exportVideoPathCopied, kind: ToastKind.info);
                }),
        );
      case ExportVideoFailure():
        break; // 失败由 build 内嵌 InkErrorBanner 渲染（债144①）。
      case ExportVideoIdle() || ExportVideoBusy():
        break; // idle=用户取消；busy 在 export() 收敛后不会停留。
    }
  }

  String? _absolutePath(FileResolverService resolver, String relativePath) {
    try {
      return resolver
          .resolveInProject(
            projectId: widget.projectId,
            relativePath: relativePath,
          )
          .path;
    } on PathSecurityError {
      return null;
    }
  }

  /// 可行动的失败走专门文案，通用 errorLocalIO 文案会误导：
  /// - ffmpeg 缺失：环境问题，告诉用户怎么装。
  /// - 目标替换失败：成片**已经渲染好、留在原地**，只是覆盖不了同名旧文件
  ///  （典型是它正在播放器里开着）。通用文案「本地磁盘读写错误」会让用户以为
  ///   白跑了一轮、再渲一遍——而成片其实就在旁边。必须说出它在哪。
  String _failureText(InkError e) {
    if (e is LocalIOError && e.extra['reason'] == 'ffmpeg_not_found') {
      return context.l10n.exportVideoFfmpegMissing;
    }
    if (e is LocalIOError && e.extra['reason'] == 'output_replace_failed') {
      final Object? rel = e.extra['partial_relative_path'];
      // 项目相对路径恒为 `/` 分隔（FileResolver 的约定），取末段即文件名。
      if (rel is String && rel.isNotEmpty) {
        return context.l10n.exportVideoOutputReplaceFailed(rel.split('/').last);
      }
    }
    return l10nError(context, e);
  }
}
