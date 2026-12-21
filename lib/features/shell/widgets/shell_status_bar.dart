// ShellStatusBar：壳级状态栏 23px（稿 22 + 1px 上沿），surface4 底，11px fg5，项间 16。
//
// 内容随当前标签：画布 = 项目 · 画布 / N 节点 · M 边 / 选中 K；Studio = N 个项目；
// 其余标签只有右侧的存储路径 + 版本号。
// 左侧各项之后是任务胶囊（shell_task_capsule.dart，PR-6 取代画布底栏的渲染队列）：job 是全局的，
// 所以每个标签下都有；注册表空时胶囊连同它的间距一起不占位。点胶囊开任务弹层。
//
// 【条件 watch】画布计数只在 canvasId != null 时 watch 节点 / 边控制器——与画布标签体
// 同条件，不额外炸开 boot 级测试的密封面；Studio 的项目数走 workspaceProjectsProvider
//（外壳测试已密封为空表）。版本号 FutureProvider 失败（无平台通道）时留空。
// 胶囊只 watch jobsRegistry（纯内存，不碰仓储），同样不扩大密封面。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/package_info.dart';
import '../../../core/di/paths.dart';
import '../../../core/di/secure_storage.dart';
import '../../../l10n/l10n_x.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/tokens.dart';
import '../../canvas/models/canvas_edge.dart';
import '../../canvas/models/canvas_node.dart';
import '../../canvas/providers/canvas_edges_controller.dart';
import '../../canvas/providers/canvas_nodes_controller.dart';
import '../../canvas/providers/canvas_selection_controller.dart';
import '../../canvas/providers/current_canvas_name.dart';
import '../../gallery/models/gallery_selection.dart';
import '../../gallery/providers/gallery_selection.dart';
import '../../gallery/providers/gallery_view.dart';
import '../../sequence/models/sequence_lens.dart';
import '../../sequence/providers/sequence_lens_provider.dart';
import '../../studio/models/project_with_canvases.dart';
import '../../studio/providers/workspace_projects_provider.dart';
import '../models/shell_state.dart';
import '../providers/shell_controller.dart';
import 'shell_task_capsule.dart';

class ShellStatusBar extends ConsumerWidget {
  const ShellStatusBar({super.key});

  /// 稿是 content-box：height 22 + border-top 1。
  static const double height = 23;

  /// 上沿描边（[height] 里的那 1px）。任务弹层按它算离状态栏上沿的距离。
  static const double topBorder = 1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.inkColors;
    final t = context.inkTypography;
    final l = context.l10n;
    final ShellState s = ref.watch(shellControllerProvider);
    final TextStyle style = t.meta.copyWith(color: c.fg5);

    final List<String> left = <String>[];
    if (s.tab == ShellTab.canvas && s.canvasId != null) {
      final String canvasId = s.canvasId!;
      final String canvasName = ref.watch(currentCanvasNameProvider).valueOrNull ?? l.canvasDefaultName;
      left.add(s.project == null ? canvasName : '${s.project!.name} · $canvasName');
      final nodeIds = {
        for (final n in ref.watch(canvasNodesControllerProvider(canvasId)).valueOrNull ?? const <CanvasNode>[]) n.id,
      };
      // 来源已删的输入线画布上不画，也不计数。
      final edges = (ref.watch(canvasEdgesControllerProvider(canvasId)).valueOrNull ?? const <CanvasEdge>[])
          .where((e) => nodeIds.contains(e.sourceNodeId) && nodeIds.contains(e.targetNodeId))
          .length;
      left.add(l.statusBarNodesEdges(nodeIds.length, edges));
      final int selected = ref.watch(canvasSelectionControllerProvider(canvasId).select((Set<String> x) => x.length));
      if (selected > 0) left.add(l.statusBarSelected(selected));
    } else if (s.tab == ShellTab.gallery && s.project != null) {
      // 稿：192 项 · 已选 2   空格预览 · ↑↓ 切换 · 双击放大
      final int count = ref.watch(galleryFilteredItemsProvider(s.project!.id)).length;
      final int selected =
          ref.watch(gallerySelectionProvider(s.project!.id).select((GallerySelection x) => x.count));
      left.add(l.statusBarGallery(count, selected));
      left.add(l.statusBarGalleryHint);
    } else if (s.tab == ShellTab.sequence && s.canvasId != null) {
      // 稿：山径破晓 · 叙事链 · 8 镜 | 选中片段入出点（无字段）| 上次交付（无字段）
      final int shots = ref.watch(sequenceLensProvider(s.canvasId!).select((SequenceLens x) => x.shots.length));
      left.add(l.statusBarSequence(s.project?.name ?? l.shellBreadcrumbNoProject, shots));
    } else if (s.tab == ShellTab.studio) {
      // 稿：4 项目 · 11 画布 | 存储 42.3 GB · 可用 128 GB（无字段，不画）| 未配置 Key | 版本
      final List<ProjectWithCanvases> projects =
          ref.watch(workspaceProjectsProvider).valueOrNull ?? const <ProjectWithCanvases>[];
      int canvases = 0;
      for (final ProjectWithCanvases p in projects) {
        canvases += p.canvases.length;
      }
      left.add(l.statusBarProjectsCanvases(projects.length, canvases));
    }
    final bool? keyConfigured =
        s.tab == ShellTab.studio ? ref.watch(anyProviderKeyConfiguredProvider).valueOrNull : null;

    final String storage = ref.watch(appPathsProvider).projects.path;
    final String version = ref.watch(packageInfoProvider).valueOrNull?.version ?? '';

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: InkSpacing.s12),
      decoration: BoxDecoration(
        color: c.surface4,
        border: Border(top: BorderSide(color: c.borderStrong, width: topBorder)),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < left.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: InkSpacing.md),
            Flexible(child: Text(left[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
          ],
          // 任务胶囊紧跟左侧各项（画布标签下就在「选中 K」之后），项间距与左侧各项相同。
          ShellTaskCapsule(leadingGap: left.isEmpty ? 0 : InkSpacing.md),
          const Spacer(),
          if (keyConfigured != null) ...<Widget>[
            Text(keyConfigured ? l.statusBarKeyConfigured : l.statusBarKeyMissing, style: style),
            const SizedBox(width: InkSpacing.md),
          ],
          Flexible(
            child: Text(l.statusBarStorage(storage), maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ),
          if (version.isNotEmpty) ...<Widget>[
            const SizedBox(width: InkSpacing.md),
            Text('v$version', style: t.mono.copyWith(color: c.fg5)),
          ],
        ],
      ),
    );
  }
}
