// DiskOrphanFileReaper 单测（LB-13 slice B，只读扫描——无删除代码）。
//
// 覆盖：识别逻辑（恰好命中未引用 AND >7d）、mtime 守卫、目录白名单安全、
// 引用集构建（含软删节点）、节流、以及 dry-run「绝不删除 + 记 orphan.reap.dryrun」。
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/logger.dart';
import 'package:inkframe/core/di/orphan_reaper.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/interfaces/node_repository.dart';
import 'package:inkframe/core/interfaces/orphan_file_reaper.dart';
import 'package:inkframe/core/logging/logger_service.dart';
import 'package:inkframe/core/paths/app_paths.dart';
import 'package:inkframe/services/orphan_file_reaper.dart';

import '../_harness/fake_batch_result.dart';
import '../_harness/fake_clock.dart';
import '../_harness/fake_repositories.dart';
import '../helpers/recording_logger.dart';

void main() {
  late Directory tempRoot;
  late AppPaths paths;
  late FakeClock clock;
  late RecordingLogger logger;
  late InMemoryNodeRepository nodes;
  late FakeBatchResultRepo batch;

  final DateTime t0 = DateTime.utc(2026, 7, 9, 12);

  setUp(() {
    tempRoot = Directory.systemTemp.createTempSync('orphan_reap_test');
    paths = DefaultAppPaths.forRoot(tempRoot);
    clock = FakeClock(t0);
    logger = RecordingLogger();
    nodes = InMemoryNodeRepository();
    batch = FakeBatchResultRepo();
  });

  tearDown(() {
    if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
  });

  DiskOrphanFileReaper buildReaper() => DiskOrphanFileReaper(
        paths: paths,
        nodeRepo: nodes,
        batchResultRepo: batch,
        clock: clock,
        logger: logger,
      );

  // 在 projects/<project>/canvases/<canvas>/<subdir>/<name> 落一个文件并设 mtime。
  File seed(
    String subdir,
    String name, {
    required Duration age,
    String project = 'p1',
    String canvas = 'c1',
  }) {
    final f = File(
      '${tempRoot.path}/projects/$project/canvases/$canvas/$subdir/$name',
    );
    f.parent.createSync(recursive: true);
    f.writeAsStringSync('x' * 16);
    f.setLastModifiedSync(clock.nowUtc().subtract(age));
    return f;
  }

  Set<String> relPaths(List<OrphanCandidate> cs) =>
      cs.map((c) => c.relativePath).toSet();

  group('identifyOrphans', () {
    test('恰好命中「未引用 AND >7d」的文件', () {
      seed('videos', 'x.download.partial', age: const Duration(days: 10));
      seed('images', 'keep.png', age: const Duration(days: 20)); // 已引用
      seed('images', 'orphan.png', age: const Duration(days: 8)); // 孤儿
      seed('images', 'fresh.png', age: const Duration(days: 1)); // 新文件
      seed('videos', 'vorphan.mp4', age: const Duration(days: 10)); // 孤儿

      final orphans = buildReaper().identifyOrphans(
        referenceSet: <String>{'images/keep.png'},
        now: clock.nowUtc(),
      );

      expect(
        relPaths(orphans),
        <String>{'images/orphan.png', 'videos/vorphan.mp4'},
      );
    });

    test('mtime 守卫：未引用但 mtime ≤7d 不被标记（安全#1）', () {
      seed('images', 'young.png', age: const Duration(days: 5));
      seed('images', 'old.png', age: const Duration(days: 8));

      final orphans = buildReaper().identifyOrphans(
        referenceSet: const <String>{},
        now: clock.nowUtc(),
      );

      expect(relPaths(orphans), <String>{'images/old.png'});
    });

    test('目录白名单：只扫 images / videos / imports，其余从不被扫描/标记（安全#3）', () {
      // 画布根直挂、以及非白名单子目录，皆早于阈值且无引用——但都不该被碰。
      final atRoot = File(
        '${tempRoot.path}/projects/p1/canvases/c1/loose.png',
      )..parent.createSync(recursive: true);
      atRoot.writeAsStringSync('x');
      atRoot.setLastModifiedSync(clock.nowUtc().subtract(const Duration(days: 30)));

      seed('exports', 'movie.mp4', age: const Duration(days: 30));
      seed('characters', 'ref.png', age: const Duration(days: 30));
      // 白名单里的三个目录各放一个真正的孤儿作对照，证明三处都在扫。
      seed('images', 'orphan.png', age: const Duration(days: 30));
      seed('videos', 'orphan.mp4', age: const Duration(days: 30));
      seed('imports', 'orphan.jpg', age: const Duration(days: 30));

      final orphans = buildReaper().identifyOrphans(
        referenceSet: const <String>{},
        now: clock.nowUtc(),
      );

      expect(relPaths(orphans), <String>{
        'images/orphan.png',
        'videos/orphan.mp4',
        'imports/orphan.jpg',
      });
      expect(kOrphanMediaSubdirs, containsAll(<String>['images', 'videos', 'imports']));
    });

    test('imports/：被引用的导入文件不算孤儿；未引用且 >7d 的算，≤7d 的不算', () {
      seed('imports', 'used.png', age: const Duration(days: 30)); // 被导入节点引用
      seed('imports', 'stale.mp4', age: const Duration(days: 8)); // 孤儿
      seed('imports', 'fresh.jpg', age: const Duration(days: 2)); // 新文件

      final orphans = buildReaper().identifyOrphans(
        referenceSet: <String>{'imports/used.png'},
        now: clock.nowUtc(),
      );

      expect(relPaths(orphans), <String>{'imports/stale.mp4'});
    });
  });

  group('reap (DRY-RUN)', () {
    test('绝不删除任何文件，且对每个孤儿记 orphan.reap.dryrun', () async {
      // 引用集：节点引用 images/keep.png；batch_result 引用 videos/vkeep.mp4。
      await nodes.create(
        canvasId: 'c1',
        type: 'image',
        nodeRole: 'result',
        typeConfig: const <String, Object?>{'image_url': 'images/keep.png'},
      );
      batch.rows['b1'] = <String, Object?>{
        'id': 'b1',
        'output_url': 'videos/vkeep.mp4',
        'status': 'success',
      };

      final keep = seed('images', 'keep.png', age: const Duration(days: 20));
      final vkeep = seed('videos', 'vkeep.mp4', age: const Duration(days: 20));
      final orphan = seed('images', 'orphan.png', age: const Duration(days: 9));

      final report = await buildReaper().reap();

      // 识别正确。
      expect(report.throttledSkip, isFalse);
      expect(report.dryRun, isTrue);
      expect(report.orphanCount, 1);

      // 关键：dry-run 绝不删除——所有文件仍在。
      expect(keep.existsSync(), isTrue);
      expect(vkeep.existsSync(), isTrue);
      expect(orphan.existsSync(), isTrue);

      // 记了恰好一条 orphan.reap.dryrun，指向那个孤儿。
      final dryRuns = logger.records
          .where((r) => r.msg == 'orphan.reap.dryrun')
          .toList();
      expect(dryRuns, hasLength(1));
      expect(dryRuns.single.level, InkLogLevel.info);
      expect(dryRuns.single.extra?['path'], 'images/orphan.png');
      expect(dryRuns.single.extra?['size_bytes'], isA<int>());
      expect(dryRuns.single.extra?['age_days'], isA<int>());

      // 汇总日志也在。
      final summary =
          logger.records.where((r) => r.msg == 'orphan.reap.summary').toList();
      expect(summary, hasLength(1));
      expect(summary.single.extra?['orphan_count'], 1);
      expect(summary.single.extra?['dry_run'], true);
    });

    test('imports/：软删的导入节点引用的文件也不算孤儿（安全#2），未引用的旧文件记候选',
        () async {
      final id = await nodes.create(
        canvasId: 'c1',
        type: 'video',
        nodeRole: 'result',
        typeConfig: const <String, Object?>{
          'origin': 'import',
          'video_url': 'imports/a.mp4',
          'thumbnail_url': 'imports/a.jpg',
        },
      );
      await nodes.softDelete(id);

      final video = seed('imports', 'a.mp4', age: const Duration(days: 30));
      final thumb = seed('imports', 'a.jpg', age: const Duration(days: 30));
      seed('imports', 'lost.png', age: const Duration(days: 30));

      final report = await buildReaper().reap();

      expect(report.orphanCount, 1);
      final dryRuns = logger.records
          .where((r) => r.msg == kOrphanDryRunMsg)
          .map((r) => r.extra?['path'])
          .toList();
      expect(dryRuns, <Object?>['imports/lost.png']);
      expect(video.existsSync(), isTrue);
      expect(thumb.existsSync(), isTrue);
    });

    test('节流：7 天内二次 reap 为 no-op', () async {
      seed('images', 'orphan.png', age: const Duration(days: 9));

      final first = await buildReaper().reap();
      expect(first.throttledSkip, isFalse);
      expect(first.orphanCount, 1);
      final dryRunsAfterFirst =
          logger.records.where((r) => r.msg == 'orphan.reap.dryrun').length;

      // 3 天后：仍在节流窗口内 → 跳过，不再产生 dryrun 日志。
      clock.advance(const Duration(days: 3));
      final second = await buildReaper().reap();
      expect(second.throttledSkip, isTrue);
      expect(second.orphanCount, 0);
      expect(
        logger.records.where((r) => r.msg == 'orphan.reap.dryrun').length,
        dryRunsAfterFirst,
      );

      // 距上次成功回收满 7 天后：再次执行。
      clock.advance(const Duration(days: 8));
      final third = await buildReaper().reap();
      expect(third.throttledSkip, isFalse);
    });
  });

  group('引用集构建（fakes）', () {
    test('listAllMediaUrls 含软删节点的 url（安全#2）', () async {
      final live = await nodes.create(
        canvasId: 'c1',
        type: 'image',
        nodeRole: 'result',
        typeConfig: const <String, Object?>{'image_url': 'images/live.png'},
      );
      final gone = await nodes.create(
        canvasId: 'c1',
        type: 'video',
        nodeRole: 'result',
        typeConfig: const <String, Object?>{
          'video_url': 'videos/gone.mp4',
          'thumbnail_url': 'videos/gone.jpg',
        },
      );
      await nodes.softDelete(gone);
      expect(await nodes.findById(gone), isNull); // 确已软删。

      final urls = (await nodes.listAllMediaUrls()).toSet();
      expect(urls, contains('images/live.png'));
      // 软删节点产物仍在引用集内——不会被当孤儿删。
      expect(urls, contains('videos/gone.mp4'));
      expect(urls, contains('videos/gone.jpg'));
      expect(live, isNotEmpty);
    });

    test('listAllOutputUrls 返回全部非空 output_url', () async {
      batch.rows['b1'] = <String, Object?>{
        'id': 'b1',
        'output_url': 'images/a.png',
        'status': 'success',
      };
      batch.rows['b2'] = <String, Object?>{
        'id': 'b2',
        'output_url': '',
        'status': 'error',
      };
      batch.rows['b3'] = <String, Object?>{
        'id': 'b3',
        'output_url': 'images/b.png',
        'status': 'success',
      };

      final urls = (await batch.listAllOutputUrls()).toSet();
      expect(urls, <String>{'images/a.png', 'images/b.png'});
    });
  });

  group('引用集构建失败中止', () {
    test('reap 上抛、无 dryrun 日志、不写节流标记（下次仍执行）', () async {
      // 有一个本会被判孤儿的文件在场——若未中止就会产生 dryrun 日志。
      seed('images', 'orphan.png', age: const Duration(days: 9));
      final reaper = DiskOrphanFileReaper(
        paths: paths,
        nodeRepo: _ThrowingNodeRepo(),
        batchResultRepo: batch,
        clock: clock,
        logger: logger,
      );

      // 引用集构建失败 → reap 上抛（不吞：安全上不敢在缺引用集时判孤儿）。
      await expectLater(reaper.reap(), throwsA(isA<InkError>()));

      // 中止发生在识别之前：没有任何 orphan.reap.dryrun。
      expect(
        logger.records.where((r) => r.msg == 'orphan.reap.dryrun'),
        isEmpty,
      );

      // 节流标记未写 → 失败的一次不毒化节流。
      final marker = File('${tempRoot.path}/config/orphan_reap.marker');
      expect(marker.existsSync(), isFalse);

      // 佐证「下次仍执行」：换回可用 repo 立刻能跑（未被节流跳过）。
      final report = await buildReaper().reap();
      expect(report.throttledSkip, isFalse);
      expect(report.orphanCount, 1);
    });
  });

  group('orphanReapStartupProvider 启动兜底', () {
    // 启动兜底把 reaper 失败转成 warn、绝不逃逸/阻断启动。覆盖 InkError 与非 InkError。
    Future<void> runStartupWith(Object error) async {
      final rec = RecordingLogger();
      final container = ProviderContainer(
        overrides: <Override>[
          loggerProvider.overrideWithValue(rec),
          orphanFileReaperProvider
              .overrideWith((ref) async => _ThrowingReaper(error)),
        ],
      );
      addTearDown(container.dispose);

      // fire-and-forget 兜底：读取必须正常 complete，绝不抛。
      await expectLater(
        container.read(orphanReapStartupProvider.future),
        completes,
      );

      final warns = rec.records
          .where(
            (r) => r.level == InkLogLevel.warn && r.msg == 'orphan.reap.failed',
          )
          .toList();
      expect(warns, hasLength(1));
    }

    test('reap 抛 InkError → warn(orphan.reap.failed)，不逃逸', () async {
      await runStartupWith(const LocalIOError());
    });

    test('reap 抛非 InkError（StateError）→ 仍 warn，不逃逸（catch-all 覆盖）',
        () async {
      await runStartupWith(StateError('boom'));
    });
  });
}

/// listAllMediaUrls 抛 InkError 的 NodeRepo——验证引用集构建失败会中止 reap。
class _ThrowingNodeRepo implements NodeRepository {
  @override
  Future<List<String>> listAllMediaUrls() async => throw const LocalIOError(
        extra: <String, Object?>{'op': 'listAllMediaUrls'},
      );

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

/// reap() 抛给定异常的 reaper——验证启动兜底吞成 warn（InkError 与非 InkError 皆可）。
class _ThrowingReaper implements OrphanFileReaper {
  _ThrowingReaper(this._error);

  final Object _error;

  @override
  Future<OrphanReapReport> reap() async => throw _error;
}
