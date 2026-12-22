// 画布页：43px 导航条常驻，空画布自动收起 241px 左栏，单选现存节点才显示 301px 检查器。
// 舞台占满其余宽度，浮层都按舞台定位。
//
// 画布区浮层（稿）：顶部居中浮动工具条（top 12）、底部居中提示词条（bottom 16）、
// 左下缩放条（left 12 / bottom 12，canvas_zoom_bar.dart）、底部居中的轻提示胶囊（canvas_capsule_host.dart：
// 「我刚做了什么」，只在本画布、不进铃铛）；右下角留给通知卡。原来的左侧 37px
// 工具条与右下 32×32 加号已撤，它们的动作全部并进浮动工具条（canvas_toolbar.dart）。
//
// 【Scaffold 保留】外壳根 Scaffold 之下的 nested Scaffold，只提供画布区的底色与 Material 祖先。
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/tokens.dart';
import '../models/canvas_node.dart';
import '../providers/canvas_nodes_controller.dart';
import '../providers/canvas_selection_controller.dart';
import '../providers/current_canvas_id.dart';
import '../providers/inspector_tab.dart';
import '../providers/left_rail_state.dart';
import 'canvas_capsule_host.dart';
import 'canvas_inspector_panel.dart';
import 'canvas_prompt_bar.dart';
import 'canvas_shortcuts.dart';
import 'canvas_toolbar.dart';
import 'canvas_view.dart';
import 'canvas_zoom_bar.dart';
import 'left_rail/canvas_left_rail.dart';
import 'left_rail/left_rail_actions.dart';
import 'left_rail/left_rail_panel.dart';

class CanvasScreen extends ConsumerStatefulWidget {
  const CanvasScreen({super.key, required this.isVisible});

  /// 本画布页当前是否是外壳里可见的那一标签（保活场景下的可见性开关，
  /// 而非挂载与否）——直通给 CanvasShortcuts 的 isActive。
  final bool isVisible;

  @override
  ConsumerState<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends ConsumerState<CanvasScreen> {
  String? _canvasId;
  bool? _wasEmpty;

  /// 上一帧检查器显示的节点；为 null 表示检查器不占宽。
  String? _shownNodeId;

  /// 画布页里按着的指针数。按着时不挪画布（拖着的卡会从指针下跑掉），松手再挪。
  int _pointersDown = 0;
  String? _pendingReveal;

  void _onSelection(String canvasId, Set<String> next) {
    if (_shownNodeId != null || next.length != 1) {
      _pendingReveal = null;
      return;
    }
    _pendingReveal = next.single;
    // 指针事件先到卡片、后到这一层的 Listener：按下当场选中时计数还没加上，等这一帧过完再看。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pointersDown == 0) _reveal(canvasId);
    });
  }

  void _reveal(String canvasId) {
    final String? id = _pendingReveal;
    _pendingReveal = null;
    if (id == null || ref.read(currentCanvasIdProvider) != canvasId) return;
    final CanvasNode? node = ref
        .read(canvasNodesControllerProvider(canvasId))
        .valueOrNull
        ?.where((CanvasNode n) => n.id == id)
        .firstOrNull;
    if (node == null) return;
    revealNodeBesideInspector(ref, canvasId: canvasId, node: node, rightInset: CanvasInspectorPanel.width);
  }

  void _pointerUp(String? canvasId) {
    if (_pointersDown > 0) _pointersDown--;
    if (_pointersDown == 0 && canvasId != null) _reveal(canvasId);
  }

  void _syncRail(String id, AsyncValue<List<CanvasNode>> nodes) {
    if (nodes.isLoading || nodes.hasError || ref.read(currentCanvasIdProvider) != id) return;
    final bool empty = nodes.requireValue.isEmpty;
    if (_wasEmpty == empty) return;
    _wasEmpty = empty;
    final rail = ref.read(leftRailProvider.notifier);
    if (empty) {
      rail.autoCollapse();
    } else {
      rail.autoRestore();
    }
  }

  CanvasNode? _inspectedNode(String id) {
    final selected = ref.watch(canvasSelectionControllerProvider(id).select((ids) => ids.singleOrNull));
    if (selected == null) return null;
    return ref.watch(canvasNodesControllerProvider(id).select(
      (nodes) => nodes.valueOrNull?.where((node) => node.id == selected).firstOrNull,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.inkColors;
    final String? canvasId = ref.watch(currentCanvasIdProvider);
    if (_canvasId != canvasId) {
      _canvasId = canvasId;
      _wasEmpty = null;
    }
    if (canvasId != null) {
      // 检查器卸载后仍保留页签。
      ref.watch(inspectorTabProvider.notifier);
      final nodes = canvasNodesControllerProvider(canvasId);
      ref.listen(nodes, (_, next) => _syncRail(canvasId, next));
      // 检查器从无到有时，选中的卡别被它挤出视口。
      ref.listen(canvasSelectionControllerProvider(canvasId), (_, Set<String> next) => _onSelection(canvasId, next));
      // 切到已加载的画布时没有新通知，帧后补读，避免构建中写入。
      if (_wasEmpty == null && ref.read(nodes).hasValue) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncRail(canvasId, ref.read(nodes));
        });
      }
    }
    final CanvasNode? node = canvasId == null ? null : _inspectedNode(canvasId);
    _shownNodeId = node?.id;
    final screen = Scaffold(
      backgroundColor: colors.surface2,
      // PL-2：画布快捷键层包裹整行（含 Inspector），autofocus 使按键即时生效；
      // 焦点在 Inspector 文本框时删除/全选让位文本编辑（见 CanvasShortcuts）。
      body: Listener(
        onPointerDown: (_) => _pointersDown++,
        onPointerUp: (_) => _pointerUp(canvasId),
        onPointerCancel: (_) => _pointerUp(canvasId),
        child: CanvasShortcuts(
        isActive: widget.isVisible,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (canvasId != null) ...<Widget>[
              const CanvasLeftRail(),
              CanvasLeftRailPanel(canvasId: canvasId),
            ],
            Expanded(
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          child: Stack(
                            children: <Widget>[
                  const Positioned.fill(child: CanvasView()),
                  if (canvasId != null) ...<Widget>[
                    Positioned(
                      left: InkSpacing.s12,
                      bottom: InkSpacing.s12,
                      child: CanvasZoomBar(canvasId: canvasId),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: InkToolbarSize.promptBarBottom,
                      child: CanvasPromptBar(canvasId: canvasId),
                    ),
                    // 轻提示胶囊：底部居中，贴在提示词条上方 8（条子收起时离舞台底 16），两侧让出缩放条。
                    // 本身就是 Positioned；换标签即收（visible）。按 canvasId 加 key：换画布时宿主整个换新，
                    // 旧画布那张卡不在新画布上淡出（CanvasScreen 本身换画布时不重建 State）。
                    CanvasCapsuleHost(
                      key: ValueKey<String>(canvasId),
                      canvasId: canvasId,
                      visible: widget.isVisible,
                    ),
                  ],
                            ],
                          ),
                        ),
                        if (canvasId != null && node != null) CanvasInspectorPanel(canvasId: canvasId, node: node),
                      ],
                    ),
                  ),
                  // 最后画：压在舞台浮层（连线提示等）之上，那些浮层的 top 已让出工具条的高度
                  // （InkToolbarSize.stageTopInset）。按「舞台 + 检查器」整块居中：点选 / 取消时检查器出没，
                  // 工具条不跟着横跳；窄到会压上检查器时才往左让。
                  if (canvasId != null)
                    Positioned.fill(
                      child: CustomSingleChildLayout(
                        delegate: CanvasToolbarPlacement(
                          rightReserve: node == null ? 0 : CanvasInspectorPanel.width,
                        ),
                        child: CanvasToolbar(canvasId: canvasId),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
    return CanvasFocusInset(right: node == null ? CanvasInspectorPanel.width : 0, child: screen);
  }
}

/// 浮动工具条的位置：在「舞台 + 检查器」整块里水平居中、离顶 s12。检查器出现时（[rightReserve] = 它的宽度）
/// 居中会压上检查器的话，改为右沿离检查器 s12；再窄也不越过左边 s12（工具条比舞台还宽时照旧居中溢出）。
class CanvasToolbarPlacement extends SingleChildLayoutDelegate {
  const CanvasToolbarPlacement({required this.rightReserve});

  final double rightReserve;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final double centered = (size.width - childSize.width) / 2;
    final double maxLeft = size.width - rightReserve - InkSpacing.s12 - childSize.width;
    final double x = centered <= maxLeft ? centered : math.max(maxLeft, math.min(centered, InkSpacing.s12));
    return Offset(x, InkSpacing.s12);
  }

  @override
  bool shouldRelayout(CanvasToolbarPlacement oldDelegate) => oldDelegate.rightReserve != rightReserve;
}
