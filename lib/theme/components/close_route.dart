import 'package:flutter/widgets.dart';

extension CloseRoute on NavigatorState {
  /// 只收 [route] 自己。上面可能还压着别的弹窗（如关窗确认），直接 pop 会误关那一层。
  void closeRoute(Route<Object?>? route) {
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      pop();
    } else {
      removeRoute(route);
    }
  }
}
