// NodeInputsSection：config 节点的入边（data edge）列表（Workspace v2 稿的「关键帧」组）。
// image / video inspector 共享。每行 = `96px 角色下拉 | 源节点名 + 断开`：角色选项按当前
// provider 能力过滤（supportsFirstFrame / supportsLastFrame），reference 恒可选；
// 已存 role 即使不在允许集也保留展示（钳制语义，防 DropdownButton 断言）。
// maxRefImages > 0 时组内首行带 n/max 计数，超限给忽略警告（截断发生在 provider）。

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/file_resolver.dart';
import '../../../core/graph/input_resolver.dart';
import '../../../core/interfaces/file_resolver_service.dart';
import '../../../core/models/provider_capabilities.dart';
import '../../../l10n/l10n_x.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/components/ink_error_banner.dart';
import '../../../theme/primitives/ink_dashed_slot.dart';
import '../../../theme/tokens.dart';
import '../models/canvas_edge.dart';
import '../models/canvas_node.dart';
import '../providers/canvas_edges_controller.dart';
import '../providers/node_inputs.dart';
import '../util/canvas_edge_delete.dart';
import 'inspector_rows.dart';

/// 入边行缩略图（稿：40×24）。
const double _kThumbW = 40;
const double _kThumbH = 24;

class NodeInputsSection extends ConsumerWidget {
  const NodeInputsSection({super.key, required this.targetNode});

  final CanvasNode targetNode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.inkColors;
    final typo = context.inkTypography;

    final inputs = ref.watch(nodeInputsProvider(targetNode));
    final loadError = inputs.loadError;
    if (loadError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: InkSpacing.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.inspectorInputsLabel,
              style: typo.meta.copyWith(color: colors.fg5),
            ),
            const SizedBox(height: InkSpacing.xs),
            InkErrorBanner(message: l10nAsyncError(context, loadError)),
          ],
        ),
      );
    }
    final refCount = inputs.refCount;
    final maxRefs = inputs.caps?.maxRefImages ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(InkSpacing.s12, 0, InkSpacing.s12, InkSpacing.xs),
          child: Text(
            maxRefs > 0
                ? context.l10n.inspectorInputsLabelCounted(refCount, maxRefs)
                : context.l10n.inspectorInputsLabel,
            style: typo.meta.copyWith(color: colors.fg5),
          ),
        ),
        if (inputs.rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: InkSpacing.s12),
            child: InkDashedSlot(
              child: Text(
                context.l10n.inspectorInputsEmpty,
                style: typo.meta.copyWith(color: colors.fg5),
              ),
            ),
          )
        else ...[
          for (final row in inputs.rows)
            _InputRow(
              row: row,
              roleOptions: _roleOptions(row.edge.role, inputs.caps),
              thumbPath: _thumbPathFor(ref, row.resolution),
            ),
          if (maxRefs > 0 && refCount > maxRefs)
            Padding(
              padding: const EdgeInsets.fromLTRB(InkSpacing.s12, 0, InkSpacing.s12, InkSpacing.xs),
              child: Text(
                context.l10n.inspectorInputsOverLimit(maxRefs),
                style: typo.meta.copyWith(color: colors.accent),
              ),
            ),
        ],
      ],
    );
  }

  /// 可选 role：reference 恒可选；首/尾帧看 provider 能力位；
  /// 当前值不在允许集也保留（旧数据/能力切换后不崩、可见可改）。
  List<EdgeRole> _roleOptions(EdgeRole current, ProviderCapabilities? selectedCaps) {
    final options = <EdgeRole>[
      EdgeRole.reference,
      if (selectedCaps?.supportsFirstFrame ?? false) EdgeRole.firstFrame,
      if (selectedCaps?.supportsLastFrame ?? false) EdgeRole.lastFrame,
    ];
    if (!options.contains(current)) options.add(current);
    return options;
  }

  String? _thumbPathFor(WidgetRef ref, InputResolution input) {
    if (input is! ResolvedImage) return null;
    final projectId = targetNode.projectId;
    final canvasId = targetNode.canvasId;
    if (projectId == null || canvasId == null) return null;
    try {
      return ref
          .read(fileResolverServiceProvider)
          .resolve(projectId: projectId, canvasId: canvasId, relativePath: input.storedPath)
          .path;
    } on PathSecurityError {
      return null;
    }
  }
}

class _InputRow extends ConsumerWidget {
  const _InputRow({
    required this.row,
    required this.roleOptions,
    required this.thumbPath,
  });

  final NodeInputRow row;
  final List<EdgeRole> roleOptions;
  final String? thumbPath;

  String _roleLabel(BuildContext context, EdgeRole role) => switch (role) {
    EdgeRole.reference => context.l10n.inspectorRoleReference,
    EdgeRole.firstFrame => context.l10n.inspectorRoleFirstFrame,
    EdgeRole.lastFrame => context.l10n.inspectorRoleLastFrame,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.inkColors;
    final typo = context.inkTypography;
    final edge = row.edge;
    final canvasId = edge.canvasId;
    final ctrl = ref.read(canvasEdgesControllerProvider(canvasId).notifier);
    final source = row.source;
    final name = source != null && source.label.isNotEmpty ? source.label : edge.sourceNodeId;
    final input = row.resolution;
    final number = row.takeNumber;
    final l = context.l10n;
    final label = input is ResolvedImage
        ? (number == null ? l.leftRailAssetFinal(name) : l.leftRailAssetTake(name, number))
        : name;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: InkSpacing.s26),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: InkSpacing.s12,
          vertical: input is ResolvedText ? 0 : InkSpacing.xs,
        ),
        child: Row(
          children: [
            // 角色列（96px）：稿上的行标签就是角色名，这里是可改的下拉。
            SizedBox(
              width: 96,
              child: InspectorDropdown<EdgeRole>(
                value: edge.role,
                items: [
                  for (final r in roleOptions)
                    DropdownMenuItem(value: r, child: Text(_roleLabel(context, r))),
                ],
                onChanged: (v) {
                  if (v == null || v == edge.role) return;
                  ctrl.updateRole(edge.id, v).catchError((Object _) {
                    // 失败已由 Controller 回滚内存；UI 由 edges 列表自动重渲染
                  });
                },
              ),
            ),
            const SizedBox(width: InkSpacing.sm),
            if (thumbPath != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(InkRadius.xs),
                child: Image.file(
                  File(thumbPath!),
                  width: _kThumbW,
                  height: _kThumbH,
                  fit: BoxFit.cover,
                  // LB-23：微缩略图按显示尺寸缩略解码。
                  cacheWidth:
                      (_kThumbW * MediaQuery.devicePixelRatioOf(context)).round(),
                  // 缺文件/坏图占位，不崩 UI。
                  errorBuilder: (_, _, _) =>
                      Icon(Icons.image_outlined, size: 16, color: colors.fg5),
                ),
              ),
              const SizedBox(width: InkSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: typo.mono.copyWith(color: colors.fg2),
                    maxLines: input is ResolvedImage ? null : 1,
                    overflow: input is ResolvedImage ? null : TextOverflow.ellipsis,
                  ),
                  if (input case UnresolvedInput(:final reason))
                    Text(
                      switch (reason) {
                        UnresolvedReason.noFinishedTake => l.inspectorInputNoImage,
                        UnresolvedReason.video => l.inspectorInputVideo,
                        UnresolvedReason.sourceMissing => l.inspectorInputDeleted,
                        UnresolvedReason.slotNotUsed => l.inspectorInputUnused,
                      },
                      style: typo.meta.copyWith(
                        color: reason == UnresolvedReason.slotNotUsed ? colors.fg5 : colors.danger,
                      ),
                    ),
                ],
              ),
            ),
            Tooltip(
              message: context.l10n.inspectorRemoveInput,
              child: Semantics(
                button: true,
                label: context.l10n.inspectorRemoveInput,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    // 与舞台上选中线的 ✕ 同一条路：进撤销栈 + 撤销卡，失败出「删除连线失败」
                    // （控制器回滚让这一行冒回来，不说一声就像没点到）。
                    onTap: () => unawaited(
                      deleteEdgeWithUndo(
                        context,
                        ref,
                        canvasId: canvasId,
                        edgeId: edge.id,
                      ),
                    ),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: Icon(Icons.link_off, size: 12, color: colors.danger),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
