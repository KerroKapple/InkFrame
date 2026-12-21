// 7 个 Postgres repository 的真 PG 冒烟测：完整走 CRUD + 软删 + 恢复链路。
@Tags(['pg'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/db/columns.dart';
import 'package:inkframe/core/paths/app_paths.dart';
import 'package:inkframe/providers/provider_registry.dart';
import 'package:inkframe/services/file_resolver_service.dart';
import 'package:inkframe/services/import/import_remapper.dart';
import 'package:inkframe/services/job_queue/job_media_persister.dart';
import 'package:inkframe/services/job_queue/job_state_persister.dart';
import 'package:inkframe/services/project_archive_service.dart';
import 'package:inkframe/storage/repositories/postgres_batch_result_repository.dart';
import 'package:inkframe/storage/repositories/postgres_canvas_repository.dart';
import 'package:inkframe/storage/repositories/postgres_character_repository.dart';
import 'package:inkframe/storage/repositories/postgres_edge_repository.dart';
import 'package:inkframe/storage/repositories/postgres_job_repository.dart';
import 'package:inkframe/storage/repositories/postgres_node_repository.dart';
import 'package:inkframe/storage/repositories/postgres_project_archive_reader.dart';
import 'package:inkframe/storage/repositories/postgres_project_import_writer.dart';
import 'package:inkframe/storage/repositories/postgres_project_repository.dart';
import 'package:inkframe/storage/repositories/postgres_prompt_preset_repository.dart';
import 'package:inkframe/storage/repositories/postgres_style_lane_repository.dart';

import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

import '../../_harness/fake_providers.dart';
import '../schema/pg_test_harness.dart';

/// jobs 表读校验走裸 SQL，不走仓储。
///
/// 为什么：JobRepository 的三条读路径（findById / listByStatus / listByCanvas）
/// 在 lib/ 下零调用点，已随本窗退役——它们当初唯一的消费者就是这几条断言。
/// 本测试要验的是「写 / 跃迁 / 清理有没有真的落到库里」，直接读表即可；
/// 为了写断言而在生产接口上养一条没人调的读 API，正是 #249 / #251 判死过两次
/// 的那类债。守这条的是 test/quality/job_repository_reachability_test.dart。
Future<Map<String, Object?>?> _jobRow(PgTestHarness h, String id) async {
  final r = await h.conn.execute(
    Sql.named('SELECT * FROM jobs WHERE id = @id'),
    parameters: <String, Object?>{'id': id},
  );
  return r.isEmpty ? null : r.first.toColumnMap();
}

Future<int> _jobCount(
  PgTestHarness h,
  String whereSql,
  Map<String, Object?> params,
) async {
  final r = await h.conn.execute(
    Sql.named('SELECT count(*) FROM jobs WHERE $whereSql'),
    parameters: params,
  );
  return (r.first[0]! as int);
}

void main() {
  late PgTestHarness? harness;

  setUp(() async {
    harness = await PgTestHarness.openFromEnv(Platform.environment, 'repos');
  });

  tearDown(() async {
    await harness?.close();
  });

  PgTestHarness req() {
    final x = harness;
    if (x == null) {
      markTestSkipped('TEST_PG_URL 未设置，跳过真 PG 集成测试');
      throw _Skip();
    }
    return x;
  }

  test('ProjectRepository 全链路 CRUD + 软删 / 恢复 / 硬删', () async {
    try {
      final h = req();
      final repo = PostgresProjectRepository(h.conn);
      final id = await repo.create(name: 'Alpha');
      final loaded = await repo.findById(id);
      expect(loaded?['name'], 'Alpha');
      expect(await repo.listAll(), hasLength(1));

      await repo.update(id, {'name': 'Beta'});
      expect((await repo.findById(id))?['name'], 'Beta');

      expect(await repo.softDelete(id), 1);
      expect(await repo.findById(id), isNull);
      expect(await repo.listAll(), isEmpty);
      expect(await repo.listTrashed(), hasLength(1));

      expect(await repo.restore(id), 1);
      expect((await repo.findById(id))?['name'], 'Beta');

      expect(await repo.hardDelete(id), 1);
      expect(await repo.findById(id), isNull);
    } on _Skip {
      return;
    }
  });

  test('CanvasRepository 全链路', () async {
    try {
      final h = req();
      final projRepo = PostgresProjectRepository(h.conn);
      final pid = await projRepo.create(name: 'P');
      final repo = PostgresCanvasRepository(h.conn);
      final cid = await repo.create(projectId: pid, name: 'Canvas A');
      expect((await repo.findById(cid))?['name'], 'Canvas A');
      expect(await repo.listByProject(pid), hasLength(1));

      await repo.update(cid, {'name': 'Canvas A2'});
      expect((await repo.findById(cid))?['name'], 'Canvas A2');

      await repo.softDelete(cid);
      expect(await repo.findById(cid), isNull);
      await repo.restore(cid);
      expect(await repo.findById(cid), isNotNull);
      await repo.hardDelete(cid);
    } on _Skip {
      return;
    }
  });

  test('CanvasRepository.listTrashedByProject：只回软删、deleted_at 非空、隔离（LB-15）',
      () async {
    try {
      final h = req();
      final projRepo = PostgresProjectRepository(h.conn);
      final repo = PostgresCanvasRepository(h.conn);
      final p1 = await projRepo.create(name: 'P1');
      final p2 = await projRepo.create(name: 'P2');
      final c1 = await repo.create(projectId: p1, name: 'alive');
      final c2 = await repo.create(projectId: p1, name: 'trashed');
      await repo.create(projectId: p2, name: 'other');
      await repo.softDelete(c2);

      final trashed = await repo.listTrashedByProject(p1);
      expect(trashed, hasLength(1));
      expect(trashed.single['id'].toString(), c2);
      expect(trashed.single['deleted_at'], isNotNull);

      // 恢复后回空；活画布从未出现在回收站。
      await repo.restore(c2);
      expect(await repo.listTrashedByProject(p1), isEmpty);
      expect((await repo.listByProject(p1)).map((r) => r['id'].toString()),
          containsAll(<String>[c1, c2]));
    } on _Skip {
      return;
    }
  });

  test('CanvasRepository.listByProjects 一次取多项目画布 + 过滤软删', () async {
    try {
      final h = req();
      final projRepo = PostgresProjectRepository(h.conn);
      final repo = PostgresCanvasRepository(h.conn);
      final p1 = await projRepo.create(name: 'P1');
      final p2 = await projRepo.create(name: 'P2');
      final c1 = await repo.create(projectId: p1, name: 'C1');
      await repo.create(projectId: p2, name: 'C2');
      final c3 = await repo.create(projectId: p2, name: 'C3');
      await repo.softDelete(c3);

      final rows = await repo.listByProjects([p1, p2]);
      expect(rows, hasLength(2));
      expect(
        rows.map((r) => r['name']),
        containsAll(<String>['C1', 'C2']),
      );

      expect(await repo.listByProjects([p1]), hasLength(1));
      expect(
        (await repo.listByProjects([p1])).single['id'].toString(),
        c1,
      );
    } on _Skip {
      return;
    }
  });

  test('StyleLaneRepository 全链路', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final repo = PostgresStyleLaneRepository(h.conn);
      final id = await repo.create(
        canvasId: cid,
        label: 'Lane',
        stylePrompt: 'cinematic',
        sortOrder: 1,
        tintColor: '#FF0000',
      );
      expect(await repo.listByCanvas(cid), hasLength(1));
      await repo.update(id, {'label': 'Lane2'});
      expect((await repo.findById(id))?['label'], 'Lane2');
      await repo.softDelete(id);
      expect(await repo.findById(id), isNull);
      await repo.restore(id);
      await repo.hardDelete(id);
    } on _Skip {
      return;
    }
  });

  test('NodeRepository 全链路 + patchTypeConfig + listOrphanResults', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final repo = PostgresNodeRepository(h.conn);
      final config = await repo.create(
        canvasId: cid,
        type: 'image',
        nodeRole: 'config',
        typeConfig: {'prompt': 'a'},
      );
      final result = await repo.create(
        canvasId: cid,
        type: 'image',
        nodeRole: 'result',
        sourceNodeId: config,
      );
      expect(await repo.listByCanvas(cid), hasLength(2));
      expect(await repo.listOrphanResults(cid), isEmpty);

      // CR-01：所有读路径行内必须带非空 project_id（JOIN canvases 带出），
      // 否则生成链路读 null → 产物静默丢弃但 job 标 success。
      final cfgRow = await repo.findById(config);
      expect(cfgRow?['project_id'], isNotNull);
      expect(cfgRow?['project_id'].toString(), pid);
      for (final r in await repo.listByCanvas(cid)) {
        expect(r['project_id'].toString(), pid);
      }

      // 行内 project_id 必须能直接喂给 FileResolverService 解析产物落盘路径。
      final tmp = await Directory.systemTemp.createTemp('inkframe-cr01-');
      addTearDown(() => tmp.delete(recursive: true));
      final resolver =
          DefaultFileResolverService(DefaultAppPaths.forRoot(tmp));
      final artifact = resolver.resolve(
        projectId: cfgRow!['project_id'].toString(),
        canvasId: cfgRow['canvas_id'].toString(),
        relativePath: 'outputs/result.png',
      );
      expect(
        artifact.path.replaceAll('\\', '/'),
        contains('/projects/$pid/canvases/$cid/outputs/result.png'),
      );

      await repo.patchTypeConfig(result, {'progress': 0.5});
      final row = await repo.findById(result);
      expect(row?['type_config'], isA<Map<String, Object?>>()
          .having((m) => m['progress'], 'progress', 0.5));

      await repo.update(result, {
        'label': 'R1',
        'type_config': {'prompt': 'b'},
      });
      expect((await repo.findById(result))?['label'], 'R1');

      // 删 config → result 变孤儿
      await repo.hardDelete(config);
      expect(await repo.listOrphanResults(cid), hasLength(1));

      await repo.softDelete(result);
      expect(await repo.findById(result), isNull);
      await repo.restore(result);
      await repo.hardDelete(result);
    } on _Skip {
      return;
    }
  });

  // 导入的媒体（type_config.origin = import）本来就没有来源配置节点，不算孤儿结果；
  // 没有 origin 键的无来源产物（COALESCE 成 ''）照旧算。
  test('listOrphanResults 排除 origin=import 的导入节点，无 origin 键的孤儿照列',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final repo = PostgresNodeRepository(h.conn);
      final imported = await repo.create(
        canvasId: cid,
        type: 'image',
        nodeRole: 'result',
        typeConfig: <String, Object?>{
          'origin': 'import',
          'original_name': 'a.png',
          'image_url': 'imports/x.png',
        },
      );
      final orphan = await repo.create(
        canvasId: cid,
        type: 'image',
        nodeRole: 'result',
        typeConfig: <String, Object?>{'image_url': 'images/y.png'},
      );

      final ids = <String>[
        for (final r in await repo.listOrphanResults(cid)) r['id'].toString(),
      ];
      expect(ids, <String>[orphan]);
      expect(ids, isNot(contains(imported)));
    } on _Skip {
      return;
    }
  });

  // BOARD「删掉正在打开的画布 / 项目后外壳上下文悬空」第 3 件：画布软删
  // 【不级联】到 nodes / edges / style_lanes，所以只过滤自身 deleted_at 的读
  // 路径会把已删画布的内容照常读出来——界面上完全看不出它已被删。
  // 真 PG 这一条钉的是「级联不存在」这个事实（内存 fake 测不到它）。
  test('画布软删后：nodes / edges / style_lanes 的读路径全部读不到它的内容',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final canvasRepo = PostgresCanvasRepository(h.conn);
      final cid = await canvasRepo.create(projectId: pid, name: 'Doomed');
      final nodes = PostgresNodeRepository(h.conn);
      final edges = PostgresEdgeRepository(h.conn);
      final lanes = PostgresStyleLaneRepository(h.conn);

      final lane = await lanes.create(canvasId: cid, label: 'L');
      final a = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'config', laneId: lane);
      final b = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result', sourceNodeId: a);
      final e = await edges.create(
          canvasId: cid, sourceNodeId: a, targetNodeId: b, edgeType: 'data');

      // 前置：活画布下全部读得到（没有这一步，下面的 isEmpty 可能只是没建成）。
      expect(await nodes.listByCanvas(cid), hasLength(2));
      expect(await nodes.findById(a), isNotNull);
      expect(await edges.listByCanvas(cid), hasLength(1));
      expect(await edges.listOutgoing(a), hasLength(1));
      expect(await edges.listIncoming(b), hasLength(1));
      expect(await edges.findById(e), isNotNull);
      expect(await lanes.listByCanvas(cid), hasLength(1));
      expect(await lanes.findById(lane), isNotNull);

      expect(await canvasRepo.softDelete(cid), 1);

      // 子行自己的 deleted_at 仍是 NULL——软删不级联，这正是洞的来源。
      final survivors = await h.conn.execute(
        "SELECT count(*) FROM nodes WHERE canvas_id = '$cid' "
        'AND deleted_at IS NULL',
      );
      expect(survivors.first[0], 2,
          reason: '前提事实：画布软删不级联到 nodes，所以过滤必须在读路径上做');

      expect(await nodes.listByCanvas(cid), isEmpty,
          reason: '画布编辑器 / 画廊的主读路径——漏了这条，用户的改动会一直写进已删画布');
      expect(await nodes.findById(a), isNull);
      expect(await nodes.findById(b), isNull);
      expect(await nodes.listOrphanResults(cid), isEmpty);
      expect(await edges.listByCanvas(cid), isEmpty);
      expect(await edges.listOutgoing(a), isEmpty);
      expect(await edges.listIncoming(b), isEmpty);
      expect(await edges.findById(e), isNull);
      expect(await lanes.listByCanvas(cid), isEmpty);
      expect(await lanes.findById(lane), isNull);

      // 恢复画布 → 内容原样回来（过滤不能退化成"删了就没了"）。
      expect(await canvasRepo.restore(cid), 1);
      expect(await nodes.listByCanvas(cid), hasLength(2));
      expect(await edges.listByCanvas(cid), hasLength(1));
      expect(await lanes.listByCanvas(cid), hasLength(1));
    } on _Skip {
      return;
    }
  });

  // BOARD 206：上面那条的【上一级】同款——项目软删不级联到 canvases /
  // characters / prompt_presets，所以这三张表的读路径必须 JOIN projects 过滤。
  // 真 PG 这一条钉的同样是「级联不存在」这个事实（内存 fake 测不到它），
  // 并且顺带钉死「回收站仍看得见」与「恢复后原样回来」两条反向要求。
  test('项目软删后：canvases / characters / prompt_presets 的读路径全部读不到',
      () async {
    try {
      final h = req();
      final projects = PostgresProjectRepository(h.conn);
      final canvases = PostgresCanvasRepository(h.conn);
      final characters = PostgresCharacterRepository(h.conn);
      final presets = PostgresPromptPresetRepository(h.conn);

      final pid = await projects.create(name: 'Doomed');
      final cid = await canvases.create(projectId: pid, name: 'C');
      final chid = await characters.create(projectId: pid, name: 'hero');
      final ppid = await presets.create(projectId: pid, name: 'preset');

      // 前置：活项目下全部读得到（没有这一步，下面的 isEmpty 可能只是没建成）。
      expect(await canvases.findById(cid), isNotNull);
      expect(await canvases.listByProject(pid), hasLength(1));
      expect(await canvases.listByProjects([pid]), hasLength(1));
      expect(await characters.findById(chid), isNotNull);
      expect(await characters.listByProject(pid), hasLength(1));
      expect(await presets.findById(ppid), isNotNull);
      expect(await presets.listByProject(pid), hasLength(1));

      expect(await projects.softDelete(pid), 1);

      // 子行自己的 deleted_at 仍是 NULL——项目软删不级联，这正是洞的来源。
      final survivors = await h.conn.execute(
        Sql.named(
          'SELECT (SELECT count(*) FROM canvases '
          'WHERE project_id = @p AND deleted_at IS NULL), '
          '(SELECT count(*) FROM characters '
          'WHERE project_id = @p AND deleted_at IS NULL), '
          '(SELECT count(*) FROM prompt_presets '
          'WHERE project_id = @p AND deleted_at IS NULL)',
        ),
        parameters: <String, Object?>{'p': pid},
      );
      // 按位取，不走 toColumnMap——三个子查询的列名都是 count，会互相覆盖。
      expect(
        <Object?>[survivors.first[0], survivors.first[1], survivors.first[2]],
        <Object?>[1, 1, 1],
        reason: '前提事实：项目软删不级联到这三张表，所以过滤必须在读路径上做',
      );

      expect(await canvases.findById(cid), isNull);
      expect(await canvases.listByProject(pid), isEmpty);
      expect(await canvases.listByProjects([pid]), isEmpty);
      expect(await characters.findById(chid), isNull);
      expect(await characters.listByProject(pid), isEmpty);
      expect(await presets.findById(ppid), isNull);
      expect(await presets.listByProject(pid), isEmpty);

      // 反向①：回收站仍看得见这个项目（它是软删行的唯一出口）。
      expect(
        (await projects.listTrashed()).map((r) => r['id'].toString()),
        contains(pid),
      );

      // 反向②：恢复项目 → 内容原样回来（过滤不能退化成"删了就没了"）。
      expect(await projects.restore(pid), 1);
      expect(await canvases.listByProject(pid), hasLength(1));
      expect(await characters.listByProject(pid), hasLength(1));
      expect(await presets.listByProject(pid), hasLength(1));
    } on _Skip {
      return;
    }
  });

  test('软删来源仍被引用时不能清除，归档导入保留输入，移除后可清除', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn).create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final edges = PostgresEdgeRepository(h.conn);
      final src = await nodes.create(canvasId: cid, type: 'image', nodeRole: 'result');
      final dst = await nodes.create(canvasId: cid, type: 'video', nodeRole: 'config');
      final edge = await edges.create(
        canvasId: cid,
        sourceNodeId: src,
        targetNodeId: dst,
        edgeType: 'data',
        role: 'first_frame',
      );

      await nodes.softDelete(src);
      expect(await nodes.hardDelete(src), 0);
      expect(await nodes.findById(src), isNull);
      expect((await edges.listByCanvas(cid)).single['id'].toString(), edge);
      expect((await edges.listIncoming(dst)).single['source_node_id'].toString(), src);

      final snapshot = await PostgresProjectArchiveReader(h.conn).snapshot(pid);
      final plan = remapArchiveData({
        'project': jsonSafe(snapshot.project),
        'canvases': jsonSafe(snapshot.canvases),
        'nodes': jsonSafe(snapshot.nodes),
        'edges': jsonSafe(snapshot.edges),
      }, newId: const Uuid().v4);
      await PostgresProjectImportWriter(h.conn).writeAll(plan);
      final copy = await PostgresProjectArchiveReader(h.conn).snapshot(plan.newProjectId);
      final deleted = copy.nodes.singleWhere((n) => n['deleted_at'] != null);
      final live = copy.nodes.singleWhere((n) => n['deleted_at'] == null);
      expect(deleted['id'].toString(), isNot(src));
      expect(copy.edges.single['source_node_id'].toString(), deleted['id'].toString());
      expect(copy.edges.single['target_node_id'].toString(), live['id'].toString());
      expect(copy.edges.single['deleted_at'], isNull);
      expect(copy.edges.single['role'], 'first_frame');

      await edges.softDelete(edge);
      expect(await nodes.hardDelete(src), 1);
      expect(await edges.restore(edge), 0);
    } on _Skip {
      return;
    }
  });

  test('EdgeRepository 全链路 + listOutgoing/Incoming', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final a = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'config');
      final b = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result');
      final repo = PostgresEdgeRepository(h.conn);
      final e = await repo.create(
        canvasId: cid,
        sourceNodeId: a,
        targetNodeId: b,
        edgeType: 'generation_source',
      );
      expect(await repo.listByCanvas(cid), hasLength(1));
      expect(await repo.listOutgoing(a), hasLength(1));
      expect(await repo.listIncoming(b), hasLength(1));
      expect((await repo.findById(e))?['edge_type'], 'generation_source');
      await repo.update(e, {'role': 'first_frame'});
      expect((await repo.findById(e))?['role'], 'first_frame');
      await repo.softDelete(e);
      expect(await repo.findById(e), isNull);
      await repo.restore(e);
      await repo.hardDelete(e);
    } on _Skip {
      return;
    }
  });

  test('JobRepository 全链路 + transitionStatus + purgeExpired/PerCanvasCap',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final src = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'config');
      final repo = PostgresJobRepository(h.conn);
      final id = await repo.create(
        canvasId: cid,
        sourceNodeId: src,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
        parameters: {'model': 'k'},
      );
      expect((await _jobRow(h, id))?['status'], 'pending');
      expect(await _jobCount(h, 'canvas_id = @cid', {'cid': cid}), 1);

      // pending → submitted via transition
      expect(
        await repo.transitionStatus(
          id: id,
          fromStatuses: const ['pending'],
          toStatus: 'submitted',
          extra: {'remote_task_id': 'rid'},
        ),
        1,
      );
      expect((await _jobRow(h, id))?['status'], 'submitted');
      expect((await _jobRow(h, id))?['remote_task_id'], 'rid');

      // 误跃迁：from 不匹配 → 0 行
      expect(
        await repo.transitionStatus(
          id: id,
          fromStatuses: const ['polling'],
          toStatus: 'success',
        ),
        0,
      );

      await repo.update(id, {'progress': 0.5, 'parameters': {'model': 'k2'}});
      expect(await _jobCount(h, 'status = @s', {'s': 'submitted'}), 1);

      // purge：status 不是终态 → 0 行；status=success + completed_at 足够老 → 1 行
      expect(await repo.purgeExpired(retention: const Duration(days: 30)), 0);

      await h.conn.execute(
        "UPDATE jobs SET status='success', completed_at = now() - interval '60 days'",
      );
      expect(await repo.purgeExpired(retention: const Duration(days: 30)), 1);

      // 重建一条、触发 perCanvasCap
      await repo.create(
        canvasId: cid,
        sourceNodeId: src,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      expect(await repo.purgePerCanvasCap(cap: 500), 0);
    } on _Skip {
      return;
    }
  });

  // LB-13a：删 job 会 CASCADE 删其 batch_results（含 success slot），会把成功产物
  // 从 gallery 静默抹掉。故 purge 两法都加守卫：任一 success slot 的 job 绝不被清。
  test('purgeExpired 成功 slot 守卫：含 success batch_result 的过期终态 job 不被清（LB-13a）',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final src = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'config');
      final resKeep = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result', sourceNodeId: src);
      final resDrop = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result', sourceNodeId: src);
      final jobs = PostgresJobRepository(h.conn);
      final batch = PostgresBatchResultRepository(h.conn);

      // keep：有 success slot → 过期也保留（保护 gallery 产物）。
      // 两条都不设 result_node_id，避免孤儿节点守卫干扰，隔离 batch_results 守卫。
      final keep = await jobs.create(
        canvasId: cid,
        sourceNodeId: src,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      await batch.create(
          nodeId: resKeep, jobId: keep, slotIndex: 0, status: 'success');
      // drop：仅 error slot（无 success）→ 过期即清。
      final drop = await jobs.create(
        canvasId: cid,
        sourceNodeId: src,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      await batch.create(
          nodeId: resDrop, jobId: drop, slotIndex: 0, status: 'error');

      // 两条都置成过期终态。
      await h.conn.execute(
        "UPDATE jobs SET status='success', "
        "completed_at = now() - interval '60 days'",
      );

      expect(await jobs.purgeExpired(retention: const Duration(days: 30)), 1);
      expect(await _jobRow(h, keep), isNotNull, reason: 'success slot 保护');
      expect(await _jobRow(h, drop), isNull, reason: '无 success slot → 清除');
    } on _Skip {
      return;
    }
  });

  test('purgePerCanvasCap 成功 slot 守卫：超限含 success batch_result 的 job 不被清（LB-13a）',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final src = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'config');
      final resKeep = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result', sourceNodeId: src);
      final resDrop = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result', sourceNodeId: src);
      final jobs = PostgresJobRepository(h.conn);
      final batch = PostgresBatchResultRepository(h.conn);

      final keep = await jobs.create(
        canvasId: cid,
        sourceNodeId: src,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      await batch.create(
          nodeId: resKeep, jobId: keep, slotIndex: 0, status: 'success');
      final drop = await jobs.create(
        canvasId: cid,
        sourceNodeId: src,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      await batch.create(
          nodeId: resDrop, jobId: drop, slotIndex: 0, status: 'error');

      // 两条置终态；cap=0 → 全部超限，仅靠守卫留存（隔离 batch_results 守卫）。
      await h.conn.execute("UPDATE jobs SET status='success'");

      expect(await jobs.purgePerCanvasCap(cap: 0), 1);
      expect(await _jobRow(h, keep), isNotNull, reason: 'success slot 保护');
      expect(await _jobRow(h, drop), isNull, reason: '无 success slot → 超限清除');
    } on _Skip {
      return;
    }
  });

  test('BatchResultRepository 全链路 + markPromoted', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final cfg = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'config');
      final res = await nodes.create(
          canvasId: cid,
          type: 'image',
          nodeRole: 'result',
          sourceNodeId: cfg);
      final promoted = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result');
      final jobs = PostgresJobRepository(h.conn);
      final jid = await jobs.create(
        canvasId: cid,
        sourceNodeId: cfg,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      final repo = PostgresBatchResultRepository(h.conn);
      final id = await repo.create(
        nodeId: res,
        jobId: jid,
        slotIndex: 0,
        status: 'generating',
      );
      expect((await repo.findById(id))?['slot_index'], 0);
      expect((await repo.findBySlot(res, 0))?['id'].toString(), id);
      expect(await repo.listByNode(res), hasLength(1));
      await repo.update(id, {'status': 'success', 'output_url': '/tmp/x'});
      // 补取的失败写入晚于另一轮成功。
      expect(await repo.update(id, {'status': 'error', 'error_code': 'download_failed'}), 0);
      final saved = await repo.findById(id);
      expect(saved?['status'], 'success');
      expect(saved?['error_code'], isNull);
      expect(saved?['output_url'], '/tmp/x');
      expect(await repo.markPromoted(id: id, promotedNodeId: promoted), 1);
      expect((await repo.findById(id))?['promoted'], true);
      await repo.hardDelete(id);
    } on _Skip {
      return;
    }
  });

  test('BatchResultRepository.listSuccessByProject：跨画布聚合 + 过滤状态/软删 + join 派生列',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final canvasRepo = PostgresCanvasRepository(h.conn);
      final cid1 = await canvasRepo.create(projectId: pid, name: 'C1');
      final cid2 = await canvasRepo.create(projectId: pid, name: 'C2');
      final nodes = PostgresNodeRepository(h.conn);
      final cfg =
          await nodes.create(canvasId: cid1, type: 'image', nodeRole: 'config');
      final res1 = await nodes.create(
          canvasId: cid1, type: 'image', nodeRole: 'result', sourceNodeId: cfg);
      final res2 =
          await nodes.create(canvasId: cid2, type: 'image', nodeRole: 'result');
      final jid = await PostgresJobRepository(h.conn).create(
        canvasId: cid1,
        sourceNodeId: cfg,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      final repo = PostgresBatchResultRepository(h.conn);
      final ok1 = await repo.create(
          nodeId: res1, jobId: jid, slotIndex: 0, status: 'success');
      await repo.update(ok1, {'output_url': 'images/a.png'});
      final ok2 = await repo.create(
          nodeId: res2, jobId: jid, slotIndex: 1, status: 'success');
      await repo.update(ok2, {'output_url': 'images/b.png'});
      await repo.create(
          nodeId: res1, jobId: jid, slotIndex: 2, status: 'error');

      // 锁 created_at DESC 排序(与 fake 契约同语义,防真库侧漂移):
      // 顺序插入可能同毫秒,显式拉开两行时间戳。
      await h.conn.execute(
        "UPDATE batch_results SET created_at = TIMESTAMPTZ '2026-01-01T00:00:00Z' "
        "WHERE id = '$ok1'",
      );
      await h.conn.execute(
        "UPDATE batch_results SET created_at = TIMESTAMPTZ '2026-01-02T00:00:00Z' "
        "WHERE id = '$ok2'",
      );

      final rows = await repo.listSuccessByProject(pid);
      expect(rows, hasLength(2));
      expect(
        rows.map((r) => r['id'].toString()).toList(),
        [ok2, ok1],
        reason: 'created_at DESC',
      );
      expect(
        rows.map((r) => r['canvas_id']?.toString()),
        containsAll(<String>[cid1, cid2]),
      );
      expect(rows.every((r) => r['project_id']?.toString() == pid), isTrue);

      // 软删节点的 slot 不出现
      await nodes.softDelete(res2);
      expect(await repo.listSuccessByProject(pid), hasLength(1));
      // 软删画布的 slot 不出现
      await canvasRepo.softDelete(cid1);
      expect(await repo.listSuccessByProject(pid), isEmpty);
      // 别的项目 → 空
      expect(
        await repo
            .listSuccessByProject('00000000-0000-0000-0000-000000000000'),
        isEmpty,
      );
    } on _Skip {
      return;
    }
  });

  // 直接调用 softDeleteEmptyOrphanResults() 的守卫矩阵（防御纵深）。
  // 启动时仍在途的远端任务也靠同一道守卫保护空壳。
  test('NodeRepository.softDeleteEmptyOrphanResults 直调守卫矩阵（防御纵深，LB-14）',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final jobs = PostgresJobRepository(h.conn);
      final batch = PostgresBatchResultRepository(h.conn);

      // (a) 纯空 result：无 url / 无成功 slot / 无在途 job → 应被软删。
      final a =
          await nodes.create(canvasId: cid, type: 'image', nodeRole: 'result');
      // (b) 空 result 但有 success batch_result → 保留（部分成功后崩溃场景）。
      final b =
          await nodes.create(canvasId: cid, type: 'image', nodeRole: 'result');
      final jb = await jobs.create(
        canvasId: cid,
        sourceNodeId: a,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      await batch.create(nodeId: b, jobId: jb, slotIndex: 0, status: 'success');
      // (c) 空 result 但有 LIVE polling job（result_node_id=c）→ 直调时保留。
      final c =
          await nodes.create(canvasId: cid, type: 'image', nodeRole: 'result');
      final jc = await jobs.create(
        canvasId: cid,
        sourceNodeId: a,
        resultNodeId: c,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      await jobs.transitionStatus(
        id: jc,
        fromStatuses: const ['pending'],
        toStatus: 'polling',
      );
      // (d) result 但 image_url 已写 → 保留。
      final d = await nodes.create(
        canvasId: cid,
        type: 'image',
        nodeRole: 'result',
        typeConfig: {'image_url': 'images/d.png'},
      );

      // 仅 (a) 被收敛。
      expect(await nodes.softDeleteEmptyOrphanResults(), 1);

      expect(await nodes.findById(a), isNull, reason: '(a) 空壳进回收站');
      expect(await nodes.findById(b), isNotNull, reason: '(b) success slot 保护');
      expect(await nodes.findById(c), isNotNull,
          reason: '(c) LIVE 在途 job 保护（direct-call 防御纵深）');
      expect(await nodes.findById(d), isNotNull, reason: '(d) 有 image_url 保护');
    } on _Skip {
      return;
    }
  });

  test('listResumable 只读在世项目、画布和结果上的远端任务', () async {
    try {
      final h = req();
      final projects = PostgresProjectRepository(h.conn);
      final canvases = PostgresCanvasRepository(h.conn);
      final nodes = PostgresNodeRepository(h.conn);
      final jobs = PostgresJobRepository(h.conn);
      final pid = await projects.create(name: 'P');
      final cid = await canvases.create(projectId: pid, name: 'C');
      final src = await nodes.create(canvasId: cid, type: 'video', nodeRole: 'config');
      final result = await nodes.create(canvasId: cid, type: 'video', nodeRole: 'result');
      final id = await jobs.create(
        canvasId: cid, sourceNodeId: src, resultNodeId: result,
        providerId: 'video', jobType: 'video', fullPrompt: '', userPrompt: '',
        parameters: {'seed': 42},
      );
      await jobs.update(id, {'remote_task_id': 'paid'});
      expect(await jobs.listResumable(), isEmpty);
      await jobs.update(id, {'status': 'submitted'});
      final job = (await jobs.listResumable()).single;
      expect(job.jobId, id);
      expect(job.remoteTaskId, 'paid');
      expect(job.projectId, pid);
      expect(job.canvasId, cid);
      expect(job.sourceNodeId, src);
      expect(job.resultNodeId, result);
      expect(job.isVideo, isTrue);
      expect(job.seed, 42);
      await jobs.update(id, {'status': 'success'});
      expect(await jobs.listResumable(), isEmpty);
      await jobs.update(id, {'status': 'polling'});
      await projects.softDelete(pid);
      expect(await jobs.listResumable(), isEmpty);
      await projects.restore(pid);
      await canvases.softDelete(cid);
      expect(await jobs.listResumable(), isEmpty);
      await canvases.restore(cid);
      expect(await jobs.listResumable(), hasLength(1));
      await nodes.softDelete(result);
      expect(await jobs.listResumable(), isEmpty);
    } on _Skip {
      return;
    }
  });

  test('JobStatePersister.init 保留可续轮任务，取消其余任务并回收对应槽位和空壳', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final jobs = PostgresJobRepository(h.conn);
      final batch = PostgresBatchResultRepository(h.conn);
      final src = await nodes.create(canvasId: cid, type: 'image', nodeRole: 'config');

      Future<(String, String)> seed(String provider, String? remote) async {
        final node = await nodes.create(
          canvasId: cid, type: 'image', nodeRole: 'result', sourceNodeId: src,
        );
        final id = await jobs.create(
          canvasId: cid, sourceNodeId: src, resultNodeId: node,
          providerId: provider, jobType: 'image', fullPrompt: 'fp',
          userPrompt: 'up', batchSize: 2,
        );
        await jobs.update(id, {'status': 'polling', 'remote_task_id': remote});
        await batch.create(nodeId: node, jobId: id, slotIndex: 0, status: 'generating');
        return (id, node);
      }

      final (kept, result) = await seed('live', 'paid');
      final rejected = [
        await seed('live', null),
        await seed('live', 'local://cache/42'),
        await seed('gone', 'remote'),
        await seed('submit-only', 'remote'),
      ];
      final persister = JobStatePersister(
        repo: jobs,
        batchResults: batch,
        nodeRepo: nodes,
        media: const NullJobMediaPersister(),
      );
      final recovered = await persister.init(CachingProviderRegistry({
        'live': () => FakeProvider(),
        'submit-only': () => FakeSubmittable(),
      }));
      expect(recovered.single.jobId, kept);
      expect(recovered.single.batchSize, 2);
      expect((await _jobRow(h, kept))?['status'], 'polling');
      expect((await batch.findBySlot(result, 0))?['status'], 'generating');
      expect(await nodes.findById(result), isNotNull);
      for (final (id, node) in rejected) {
        final row = await _jobRow(h, id);
        expect(row?['status'], 'cancelled');
        expect(row?['error_code'], 'cancelled_on_exit');
        expect((await batch.findBySlot(node, 0))?['error_code'], 'cancelled_on_exit');
        expect(await nodes.findById(node), isNull);
      }
    } on _Skip {
      return;
    }
  });

  // LB-13：磁盘孤儿回收的引用集来源。含软删节点是安全#2 的核心——软删产物可
  // LB-15 恢复，必须算「被引用」，绝不能当孤儿删。
  test('NodeRepository.listAllMediaUrls：三键聚合 + 含软删节点（LB-13 引用集，安全#2）',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);

      await nodes.create(
        canvasId: cid,
        type: 'image',
        nodeRole: 'result',
        typeConfig: {'image_url': 'images/a.png'},
      );
      await nodes.create(
        canvasId: cid,
        type: 'video',
        nodeRole: 'result',
        typeConfig: {
          'video_url': 'videos/b.mp4',
          'thumbnail_url': 'videos/b.jpg',
        },
      );
      // 软删节点：其 url 仍必须出现在引用集。
      final gone = await nodes.create(
        canvasId: cid,
        type: 'image',
        nodeRole: 'result',
        typeConfig: {'image_url': 'images/gone.png'},
      );
      await nodes.softDelete(gone);

      final urls = (await nodes.listAllMediaUrls()).toSet();
      expect(
        urls,
        containsAll(<String>[
          'images/a.png',
          'videos/b.mp4',
          'videos/b.jpg',
          'images/gone.png',
        ]),
      );
    } on _Skip {
      return;
    }
  });

  test('BatchResultRepository.listAllOutputUrls：全表非空 output_url（LB-13 引用集）',
      () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final cid = await PostgresCanvasRepository(h.conn)
          .create(projectId: pid, name: 'C');
      final nodes = PostgresNodeRepository(h.conn);
      final jobs = PostgresJobRepository(h.conn);
      final batch = PostgresBatchResultRepository(h.conn);

      final n =
          await nodes.create(canvasId: cid, type: 'image', nodeRole: 'result');
      final j = await jobs.create(
        canvasId: cid,
        sourceNodeId: n,
        providerId: 'kling',
        jobType: 'image',
        fullPrompt: 'fp',
        userPrompt: 'up',
      );
      final s0 =
          await batch.create(nodeId: n, jobId: j, slotIndex: 0, status: 'success');
      await batch.update(s0, {'output_url': 'images/s0.png'});
      // 未写 output_url 的 slot 不应出现在引用集。
      await batch.create(nodeId: n, jobId: j, slotIndex: 1, status: 'error');

      final urls = (await batch.listAllOutputUrls()).toSet();
      expect(urls, contains('images/s0.png'));
      expect(urls, hasLength(1));
    } on _Skip {
      return;
    }
  });

  test('CharacterRepository 全链路 CRUD + 软删 / 恢复 / 硬删（债#20）', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final repo = PostgresCharacterRepository(h.conn);

      final id = await repo.create(
        projectId: pid,
        name: 'hero',
        referenceImagePaths: ['images/a.png', 'images/b.png'],
        description: 'lead',
        sortOrder: 1,
      );
      final loaded = await repo.findById(id);
      expect(loaded?[CharacterCol.name], 'hero');
      expect(loaded?[CharacterCol.description], 'lead');
      // 创建时的 JSONB 往返：原来只写不读，写坏了也看不出来。
      expect(loaded?[CharacterCol.referenceImagePaths],
          <String>['images/a.png', 'images/b.png']);
      expect(await repo.listByProject(pid), hasLength(1));

      expect(await repo.update(id, {CharacterCol.name: 'hero2'}), 1);
      expect((await repo.findById(id))?[CharacterCol.name], 'hero2');

      // 改参考图——角色编辑框里「增删、拖动排序」走的就是这一条。仓储为这一列
      // 专门写了「List → jsonEncode + ::jsonb」的分支：List 不经这一步，驱动会把
      // 它推成 PG 数组，写进 JSONB 列直接报错（2026-10-13 真 PG 实测）。此前所有
      // 真 PG 用例只在**创建 / 导入**时碰这一列，更新路径从没在真库上走过。
      expect(
        await repo.update(id, <String, Object?>{
          CharacterCol.referenceImagePaths: <String>[
            'images/b.png', // 拖到最前
            'images/a.png',
            'images/c.png', // 新增
          ],
        }),
        1,
      );
      expect(
        (await repo.findById(id))?[CharacterCol.referenceImagePaths],
        <String>['images/b.png', 'images/a.png', 'images/c.png'],
        reason: '顺序要原样保住——拖动排序改的就是顺序',
      );

      // 同一个 patch 里混改普通列与 JSONB 列：分支只该改写 JSONB 那一列的绑定。
      expect(
        await repo.update(id, <String, Object?>{
          CharacterCol.name: 'hero3',
          CharacterCol.referenceImagePaths: <String>['images/c.png'],
        }),
        1,
      );
      final mixed = await repo.findById(id);
      expect(mixed?[CharacterCol.name], 'hero3');
      expect(mixed?[CharacterCol.referenceImagePaths], <String>['images/c.png']);

      expect(await repo.softDelete(id), 1);
      expect(await repo.listByProject(pid), isEmpty);
      expect(await repo.restore(id), 1);
      expect(await repo.listByProject(pid), hasLength(1));

      expect(await repo.hardDelete(id), 1);
      expect(await repo.findById(id), isNull);
    } on _Skip {
      return;
    }
  });

  test('PromptPresetRepository 全链路 CRUD + 软删 / 恢复 / 硬删（债#20）', () async {
    try {
      final h = req();
      final pid = await PostgresProjectRepository(h.conn).create(name: 'P');
      final repo = PostgresPromptPresetRepository(h.conn);

      final id = await repo.create(
        projectId: pid,
        name: 'cinematic',
        prompt: 'wide shot',
        prefix: 'pre',
        suffix: 'suf',
        negative: 'blurry',
        sortOrder: 2,
      );
      final loaded = await repo.findById(id);
      expect(loaded?[PromptPresetCol.name], 'cinematic');
      expect(loaded?[PromptPresetCol.prompt], 'wide shot');
      expect(loaded?[PromptPresetCol.negative], 'blurry');
      expect(await repo.listByProject(pid), hasLength(1));

      expect(await repo.update(id, {PromptPresetCol.prompt: 'close-up'}), 1);
      expect((await repo.findById(id))?[PromptPresetCol.prompt], 'close-up');

      expect(await repo.softDelete(id), 1);
      expect(await repo.listByProject(pid), isEmpty);
      expect(await repo.restore(id), 1);
      expect(await repo.listByProject(pid), hasLength(1));

      expect(await repo.hardDelete(id), 1);
      expect(await repo.findById(id), isNull);
    } on _Skip {
      return;
    }
  });
}

class _Skip implements Exception {}
