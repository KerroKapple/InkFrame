import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/job_queue.dart';
import 'package:inkframe/core/interfaces/job_queue_service.dart';
import 'package:inkframe/services/app_close_guard.dart';

class _Queue extends Fake implements JobQueueService {
  @override
  int get lostOnExitCount => 3;
}

void main() {
  const confirmQuit = MethodCall('confirmTerminate');
  const teardown = MethodCall('requestTerminate');

  final events = <String>[];
  late int count;
  late Completer<bool> answer;
  late AppCloseGuard guard;

  setUp(() {
    events.clear();
    count = 2;
    answer = Completer<bool>();
    guard = AppCloseGuard(
      count: () => count,
      confirm: (n) {
        events.add('ask $n');
        return answer.future;
      },
      teardown: () async => events.add('teardown'),
      destroy: () async => events.add('destroy'),
    );
  });

  test('退出前只读取已创建的队列，不等待初始化', () async {
    final ready = Completer<JobQueueService>();
    final container = ProviderContainer(overrides: [
      jobQueueServiceProvider.overrideWith((ref) => ready.future),
    ]);
    addTearDown(container.dispose);
    expect(countJobsLostOnExit(container), 0);
    expect(container.exists(jobQueueServiceProvider), isFalse);
    final queue = container.read(jobQueueServiceProvider.future);
    expect(countJobsLostOnExit(container), 0);
    ready.complete(_Queue());
    await queue;
    expect(countJobsLostOnExit(container), 3);
  });

  test('没有损失时直接回收并关窗', () async {
    count = 0;
    answer.complete(false);
    await guard.onWindowClose();
    expect(events, ['teardown', 'destroy']);
  });

  test('取消退出后可以再次确认关闭', () async {
    final quit = guard.handleLifecycleCall(confirmQuit);
    answer.complete(false);
    expect(await quit, isFalse);
    expect(events, ['ask 2']);
    answer = Completer<bool>()..complete(true);
    expect(await guard.handleLifecycleCall(confirmQuit), isTrue);
    expect(events, ['ask 2', 'ask 2']);
    await guard.handleLifecycleCall(teardown);
    expect(events, ['ask 2', 'ask 2', 'teardown']);
  });

  test('弹窗异常不阻止回收和关窗', () async {
    final close = guard.onWindowClose();
    answer.completeError(StateError('No overlay'));
    await close;
    expect(events, ['ask 2', 'teardown', 'destroy']);
  });

  test('弹窗时任务完成，重复关窗和系统退出仍等待同一次回答', () async {
    final first = guard.onWindowClose();
    count = 0;
    final second = guard.onWindowClose();
    final quit = guard.handleLifecycleCall(confirmQuit);
    await pumpEventQueue();
    expect(events, ['ask 2']);
    answer.complete(false);
    expect(await quit, isFalse);
    await first;
    await second;
    expect(events, ['ask 2']);
    await guard.onWindowClose();
    expect(events, ['ask 2', 'teardown', 'destroy']);
  });

  test('关窗时收到系统退出，确认后由系统接管回收', () async {
    final close = guard.onWindowClose();
    final quit = guard.handleLifecycleCall(confirmQuit);
    answer.complete(true);
    expect(await quit, isTrue);
    await close;
    expect(events, ['ask 2']);
    await guard.handleLifecycleCall(teardown);
    expect(events, ['ask 2', 'teardown']);
  });

  test('重复关窗只回收一次，确认后不再查询队列', () async {
    final first = guard.onWindowClose();
    final second = guard.onWindowClose();
    answer.complete(true);
    await first;
    await second;
    expect(await guard.handleLifecycleCall(confirmQuit), isTrue);
    expect(events, ['ask 2', 'teardown', 'destroy']);
  });
}
