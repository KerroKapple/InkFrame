// 左栏在画布间共享当前页和开合状态。只有空画布自动收起的面板才会自动展开。
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 左栏三页。声明序 == 导航条上从上到下的顺序。
enum LeftRailPage { outline, assets, characters }

/// 左栏状态：停在哪一页 + 面板是否展开。收起时页照旧记着——再展开回到原页。
@immutable
class LeftRailState {
  const LeftRailState({
    this.page = LeftRailPage.outline,
    this.expanded = true,
    this.autoCollapsed = false,
  }) : assert(!expanded || !autoCollapsed);

  final LeftRailPage page;
  final bool expanded;
  final bool autoCollapsed;

  /// 导航条上 [p] 这一键此刻是否点亮：面板展开、且停在这一页。
  bool isActive(LeftRailPage p) => expanded && page == p;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeftRailState &&
          other.page == page &&
          other.expanded == expanded &&
          other.autoCollapsed == autoCollapsed;

  @override
  int get hashCode => Object.hash(page, expanded, autoCollapsed);

  @override
  String toString() => 'LeftRailState($page, expanded: $expanded, autoCollapsed: $autoCollapsed)';
}

final leftRailProvider = NotifierProvider<LeftRailController, LeftRailState>(
  LeftRailController.new,
  name: 'leftRailProvider',
);

class LeftRailController extends Notifier<LeftRailState> {
  @override
  LeftRailState build() => const LeftRailState();

  /// 值相等就不通知：导航条与面板都 watch 本 provider，同值重设不该把它们拖进重建。
  @override
  bool updateShouldNotify(LeftRailState previous, LeftRailState next) =>
      previous != next;

  /// 保留手动收起的选择。
  void autoCollapse() {
    if (!state.expanded) return;
    state = LeftRailState(page: state.page, expanded: false, autoCollapsed: true);
  }

  void autoRestore() {
    if (state.autoCollapsed) state = LeftRailState(page: state.page);
  }

  /// 点导航条上的页键：点的正是展开着的当前页 ⇒ 收起；否则展开并切到 [page]。
  void tapPage(LeftRailPage page) {
    state = state.isActive(page)
        ? LeftRailState(page: page, expanded: false)
        : LeftRailState(page: page);
  }

  /// 展开并停在 [page]（检查器角色区的「管理」链接）。
  void open(LeftRailPage page) => state = LeftRailState(page: page);

  /// 开合切换（导航条底部的收起键 / Ctrl+\ / ⌘\）：只动开合，页不变。
  void toggle() =>
      state = LeftRailState(page: state.page, expanded: !state.expanded);
}
