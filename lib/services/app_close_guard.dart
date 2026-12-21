import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import '../core/logging/logger_service.dart';

class AppCloseGuard with WindowListener {
  AppCloseGuard({
    required this.count,
    required this.confirm,
    required this.teardown,
    required this.destroy,
    this.logger,
  });

  final int Function() count;
  final Future<bool> Function(int) confirm;
  final Future<void> Function() teardown;
  final Future<void> Function() destroy;
  final LoggerService? logger;

  Future<bool>? _decision;
  bool _closing = false;

  /// 关窗和系统退出共用一次确认，回收后不再读容器。
  Future<bool> _shouldClose() => _decision ??= _decide();

  Future<bool> _decide() async {
    try {
      final jobs = count();
      if (jobs == 0 || await confirm(jobs)) return true;
    } on Object catch (error, stack) {
      // 无法显示确认框时仍允许退出。
      logger?.error('app.close', 'Close confirmation failed',
          cause: error, stackTrace: stack);
      return true;
    }
    _decision = null;
    return false;
  }

  @override
  Future<void> onWindowClose() async {
    if (!await _shouldClose() || _closing) return;
    _closing = true;
    await teardown();
    await destroy();
  }

  Future<bool?> handleLifecycleCall(MethodCall call) async {
    if (call.method == 'confirmTerminate') {
      // 系统退出接管关窗，避免 destroy 再次触发退出。
      _closing = true;
      final allow = await _shouldClose();
      if (!allow) _closing = false;
      return allow;
    }
    if (call.method == 'requestTerminate' && await _shouldClose()) {
      await teardown();
    }
    return null;
  }
}
