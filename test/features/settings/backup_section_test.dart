// BackupSection widget 测试：列表/立即备份/还原确认→flow/成败 toast/会话重置/busy 禁钮。
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/database.dart';
import 'package:inkframe/core/di/database_backup.dart';
import 'package:inkframe/core/di/database_restore.dart';
import 'package:inkframe/core/interfaces/database_backup_service.dart';
import 'package:inkframe/core/interfaces/database_restore_service.dart';
import 'package:inkframe/core/interfaces/toast_service.dart';
import 'package:inkframe/features/notifications/providers/toast_service_provider.dart';
import 'package:inkframe/features/settings/widgets/backup_section.dart';
import 'package:inkframe/features/shell/models/shell_state.dart';
import 'package:inkframe/features/shell/providers/shell_controller.dart';
import 'package:inkframe/features/shell/widgets/close_app_dialog.dart';
import 'package:inkframe/l10n/generated/app_localizations.dart';
import 'package:inkframe/storage/pg_controller.dart';
import 'package:inkframe/theme/app_theme.dart';

import '../../_harness/fake_toast_service.dart';

class _FakeController implements PgController {
  _FakeController({PgRuntime? runtime, this.failStart = false}) : _rt = runtime;
  PgRuntime? _rt;
  bool failStart;
  int startCalls = 0;

  @override
  PgRuntime? get runtime => _rt;

  @override
  Future<PgRuntime> start() async {
    startCalls++;
    if (failStart) throw PgLifecycleError('scripted');
    return _rt = PgRuntime(
      host: '127.0.0.1',
      port: 5544,
      dataDir: Directory.systemTemp,
      password: 'pw',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('$invocation');
}

class _FakeBackup implements DatabaseBackupService {
  List<BackupFileInfo> backups = const <BackupFileInfo>[];
  BackupOutcome nowOutcome = BackupOutcome.created;
  int listCalls = 0;
  BackupConnection? lastConn;
  BackupKind? lastKind;

  @override
  Future<BackupOutcome> backup(BackupConnection connection) async =>
      BackupOutcome.created;

  @override
  Future<BackupNowResult> backupNow(
    BackupConnection connection, {
    required BackupKind kind,
    String? preserve,
  }) async {
    lastConn = connection;
    lastKind = kind;
    return BackupNowResult(
      outcome: nowOutcome,
      fileName: nowOutcome == BackupOutcome.created ? 'x.dump' : null,
    );
  }

  @override
  List<BackupFileInfo> listBackups() {
    listCalls++;
    return backups;
  }
}

class _FakeFlow implements DatabaseRestoreFlow {
  _FakeFlow();
  RestoreOutcome outcome = RestoreOutcome.restored;
  String? lastFile;
  bool? lastRequire;
  int calls = 0;

  /// 置入后 run 卡在 gate 上——观测 barrier 模态在途行为。
  Completer<void>? gate;

  @override
  Future<RestoreFlowResult> run(
    String backupFileName, {
    required bool requirePreBackup,
  }) async {
    calls++;
    lastFile = backupFileName;
    lastRequire = requirePreBackup;
    final g = gate;
    if (g != null) await g.future;
    return RestoreFlowResult(outcome: outcome);
  }
}

BackupFileInfo _info(String name, BackupKind kind) => BackupFileInfo(
      name: name,
      kind: kind,
      sizeBytes: 2048,
      modified: DateTime.utc(2026, 7, 15, 9, 30),
    );

void main() {
  late _FakeController controller;
  late _FakeBackup backup;
  late _FakeFlow flow;
  late RecordingToastService toast;

  setUp(() {
    controller = _FakeController(
      runtime: PgRuntime(
        host: '127.0.0.1',
        port: 5544,
        dataDir: Directory.systemTemp,
        password: 'pw',
      ),
    );
    backup = _FakeBackup();
    flow = _FakeFlow();
    toast = RecordingToastService();
  });

  Future<ProviderContainer> pump(WidgetTester tester) async {
    final container = ProviderContainer(
      overrides: [
        pgControllerProvider.overrideWithValue(controller),
        databaseBackupServiceProvider.overrideWithValue(backup),
        databaseRestoreFlowProvider.overrideWithValue(flow),
        toastServiceProvider.overrideWithValue(toast),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildAppTheme(variant: InkThemeVariant.dark, textScale: 1),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: BackupSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('空态与列表渲染（kind 标签 + metaLine）', (tester) async {
    await pump(tester);
    expect(find.text('No backups yet'), findsOneWidget);

    backup.backups = [
      _info('inkframe-2026-07-15.dump', BackupKind.daily),
      _info('inkframe-manual-2026-07-14-090000.dump', BackupKind.manual),
    ];
    await tester.pumpWidget(Container()); // 重挂载读新列表。
    await pump(tester);

    expect(find.text('inkframe-2026-07-15.dump'), findsOneWidget);
    expect(find.textContaining('Daily · '), findsOneWidget);
    expect(find.textContaining('Manual · '), findsOneWidget);
    expect(find.textContaining('2.0 KB'), findsNWidgets(2));
  });

  testWidgets('立即备份：runtime 有 → backupNow(manual) + 成功 toast + 列表刷新',
      (tester) async {
    await pump(tester);
    final before = backup.listCalls;

    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();

    expect(backup.lastKind, BackupKind.manual);
    expect(backup.lastConn?.port, 5544);
    expect(toast.shown.single.title, 'Backup created');
    expect(toast.shown.single.kind, ToastKind.success);
    expect(toast.shown.single.chime, isTrue,
        reason: '备份在后台跑（可长达十分钟），完成是「后台事件到达」');
    expect(backup.listCalls, greaterThan(before));
    expect(controller.startCalls, 0); // runtime 已有，不重复 start。
  });

  testWidgets('立即备份：runtime=null → 先 start；start 炸 → 失败 toast',
      (tester) async {
    controller = _FakeController(); // runtime null。
    await pump(tester);
    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();
    expect(controller.startCalls, 1);
    expect(toast.shown.single.title, 'Backup created');

    // 第二种：start 失败。
    controller = _FakeController(failStart: true);
    toast.shown.clear();
    await tester.pumpWidget(Container());
    await pump(tester);
    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();
    expect(toast.shown.single.title, 'Backup failed — see the log folder for details');
    expect(toast.shown.single.kind, ToastKind.error);
    expect(toast.shown.single.chime, isTrue, reason: '失败也是这次备份的结局');
  });

  testWidgets('无二进制 → 专属 reinstall 文案', (tester) async {
    backup.nowOutcome = BackupOutcome.skippedNoBinaries;
    await pump(tester);
    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();
    expect(toast.shown.single.title, contains('reinstall InkFrame'));
    expect(toast.shown.single.kind, ToastKind.error);
  });

  testWidgets('还原：确认框亮文件名+时间 → flow.run(name, requirePreBackup: true)；成功重置会话',
      (tester) async {
    backup.backups = [_info('inkframe-2026-07-15.dump', BackupKind.daily)];
    final container = await pump(tester);
    container.read(shellControllerProvider.notifier).openCanvas('c1');

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    // 确认框内容含目标名与时间。
    expect(find.textContaining('inkframe-2026-07-15.dump'), findsWidgets);
    expect(find.textContaining('2026-07-15'), findsWidgets);

    await tester.tap(find.text('Restore').last); // 对话框确认钮。
    await tester.pumpAndSettle();

    expect(flow.calls, 1);
    expect(flow.lastFile, 'inkframe-2026-07-15.dump');
    expect(flow.lastRequire, isTrue);
    expect(toast.shown.single.title, 'Restore complete');
    expect(toast.shown.single.kind, ToastKind.success);
    expect(toast.shown.single.chime, isTrue,
        reason: '还原是分钟级的后台重操作，完成是「后台事件到达」');
    // resetSession：四项归零（tab/overlay/canvasId/project 全回默认）。
    expect(container.read(shellControllerProvider), const ShellState());
  });

  testWidgets('还原：取消不调 flow；失败 outcome → 对应文案', (tester) async {
    backup.backups = [_info('inkframe-2026-07-15.dump', BackupKind.daily)];
    await pump(tester);

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(flow.calls, 0);

    flow.outcome = RestoreOutcome.failedVersionNewer;
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore').last);
    await tester.pumpAndSettle();
    expect(toast.shown.single.title, contains('newer version'));
    expect(toast.shown.single.kind, ToastKind.error);
    expect(toast.shown.single.chime, isTrue, reason: '失败也是这次还原的结局');
  });

  // BOARD 170：看门狗超时与秒级失败必须是两句话。等了十分钟 / 三十分钟才失败，
  // 若和秒级失败同一句「失败——详情见日志」，用户的下一步一定是原样再点一次。
  testWidgets('立即备份超时 → 专门文案（不是通用「备份失败」）', (tester) async {
    backup.nowOutcome = BackupOutcome.failedTimedOut;
    await pump(tester);

    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();

    expect(toast.shown.single.title, contains('took too long'));
    expect(toast.shown.single.title, contains('will likely time out again'),
        reason: '要告诉用户立刻重试多半没用，否则他会原样再等一轮');
    expect(toast.shown.single.kind, ToastKind.error);
    expect(toast.shown.single.chime, isTrue,
        reason: '十分钟之后才到的结局，最该响一声');
  });

  testWidgets('还原超时 → 专门文案，并且说清数据未被改动', (tester) async {
    backup.backups = [_info('inkframe-2026-07-15.dump', BackupKind.daily)];
    await pump(tester);

    flow.outcome = RestoreOutcome.failedTimedOut;
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore').last);
    await tester.pumpAndSettle();

    expect(toast.shown.single.title, contains('took too long'));
    expect(toast.shown.single.title, contains('your data was not changed'),
        reason: '三十分钟之后最想知道的是「我的数据还在不在」');
    expect(toast.shown.single.kind, ToastKind.error);
  });

  testWidgets('还原全程 barrier 模态罩住（restoreInProgress），点外部不消失，完成后收起',
      (tester) async {
    backup.backups = [_info('inkframe-2026-07-15.dump', BackupKind.daily)];
    flow.gate = Completer<void>();
    await pump(tester);

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore').last);
    await tester.pump(); // flow 在途——barrier 模态应已罩上。

    expect(find.text('Restoring…'), findsOneWidget);
    // barrierDismissible=false：点外部不消失。
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(find.text('Restoring…'), findsOneWidget);

    flow.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Restoring…'), findsNothing);
    expect(toast.shown.single.title, 'Restore complete');
  });

  testWidgets('还原完成时关窗确认正开着：只收还原遮罩，确认框留着', (tester) async {
    backup.backups = [_info('inkframe-2026-07-15.dump', BackupKind.daily)];
    flow.gate = Completer<void>();
    await pump(tester);
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore').last);
    await tester.pump();
    unawaited(confirmAppClose(tester.element(find.byType(BackupSection)), 1));
    await tester.pump();

    flow.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Close anyway'), findsOneWidget);
  });

  testWidgets('databaseRestoreBusyProvider=true → 备份/还原钮均不可用', (tester) async {
    backup.backups = [_info('inkframe-2026-07-15.dump', BackupKind.daily)];
    final container = await pump(tester);
    container.read(databaseRestoreBusyProvider.notifier).state = true;
    await tester.pumpAndSettle();

    await tester.tap(find.text('Back up now'));
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();

    expect(backup.lastKind, isNull);
    expect(flow.calls, 0);
    expect(find.text('Restore from backup?'), findsNothing);
  });
}
