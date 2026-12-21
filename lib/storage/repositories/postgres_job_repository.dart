// PostgresJobRepository —— jobs 表实现。
import 'dart:convert';

import 'package:postgres/postgres.dart';

import '../../core/constants/job_statuses.dart';
import '../../core/db/columns.dart';
import '../../core/db/row_reader.dart';
import '../../core/interfaces/job_repository.dart';
import '../base_repository.dart';

class PostgresJobRepository with BaseRepository implements JobRepository {
  PostgresJobRepository(this.session);

  @override
  final Session session;

  @override
  Future<List<ResumableJob>> listResumable() {
    return guard('listResumable', 'jobs', () async {
      final rows = await session.execute(
        'SELECT j.id, j.provider_id, j.remote_task_id, c.project_id, j.canvas_id, '
        'j.source_node_id, j.result_node_id, j.batch_size, j.job_type, '
        "j.parameters->>'seed' AS seed "
        'FROM jobs j '
        'JOIN canvases c ON c.id = j.canvas_id AND c.deleted_at IS NULL '
        'JOIN projects p ON p.id = c.project_id AND p.deleted_at IS NULL '
        'JOIN nodes n ON n.id = j.result_node_id AND n.deleted_at IS NULL '
        "WHERE j.status IN ('${JobStatuses.submitted}', '${JobStatuses.polling}') "
        'AND j.remote_task_id IS NOT NULL '
        "AND j.remote_task_id NOT LIKE 'local://%' "
        'ORDER BY j.created_at, j.id',
      );
      return rows.map((row) {
        final r = row.toColumnMap();
        return ResumableJob(
          jobId: r.reqId(JobCol.id),
          providerId: r.reqString(JobCol.providerId),
          remoteTaskId: r.reqString(JobCol.remoteTaskId),
          projectId: r.reqId(CanvasCol.projectId),
          canvasId: r.reqId(JobCol.canvasId),
          sourceNodeId: r.reqId(JobCol.sourceNodeId),
          resultNodeId: r.reqId(JobCol.resultNodeId),
          batchSize: r.reqInt(JobCol.batchSize),
          isVideo: r.reqString(JobCol.jobType) == 'video',
          seed: int.tryParse(r.optString('seed') ?? ''),
        );
      }).toList();
    });
  }

  @override
  Future<String> create({
    required String canvasId,
    required String sourceNodeId,
    String? resultNodeId,
    required String providerId,
    required String jobType,
    required String fullPrompt,
    required String userPrompt,
    Map<String, Object?> parameters = const <String, Object?>{},
    int batchSize = 1,
    DateTime? timeoutAt,
  }) {
    return guard('create', 'jobs', () async {
      final r = await session.execute(
        Sql.named(
          'INSERT INTO jobs (canvas_id, source_node_id, result_node_id, provider_id, '
          'job_type, full_prompt, user_prompt, parameters, batch_size, timeout_at) '
          'VALUES (@cid, @src, @rn, @pid, @jt, @fp, @up, @params::jsonb, @bs, @toa) '
          'RETURNING id',
        ),
        parameters: <String, Object?>{
          'cid': canvasId,
          'src': sourceNodeId,
          'rn': resultNodeId,
          'pid': providerId,
          'jt': jobType,
          'fp': fullPrompt,
          'up': userPrompt,
          'params': jsonEncode(parameters),
          'bs': batchSize,
          'toa': timeoutAt?.toUtc().toIso8601String(),
        },
      );
      return r.first[0]!.toString();
    });
  }

  @override
  Future<int> update(String id, Map<String, Object?> patch) {
    if (patch.isEmpty) return Future.value(0);
    return guard('update', 'jobs', () async {
      // jobs 无 updated_at 列（PRD §21 jobs DDL），直接拼。
      final normalized = <String, Object?>{};
      patch.forEach((k, v) {
        if (k == 'parameters' && v is Map<String, Object?>) {
          normalized[k] = jsonEncode(v);
        } else {
          normalized[k] = v;
        }
      });
      final setParts = <String>[];
      final params = <String, Object?>{'id': id};
      normalized.forEach((k, v) {
        final p = 'p_$k';
        setParts.add(
          k == 'parameters' ? '$k = @$p::jsonb' : '$k = @$p',
        );
        params[p] = v;
      });
      final r = await session.execute(
        Sql.named(
          'UPDATE jobs SET ${setParts.join(', ')} WHERE id = @id',
        ),
        parameters: params,
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> transitionStatus({
    required String id,
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  }) {
    return guard('transitionStatus', 'jobs', () async {
      final extraSet = <String>[];
      final params = <String, Object?>{
        'id': id,
        'from': fromStatuses,
        'to': toStatus,
      };
      extra.forEach((k, v) {
        final p = 'p_$k';
        extraSet.add(', $k = @$p');
        params[p] = v;
      });
      final r = await session.execute(
        Sql.named(
          'UPDATE jobs SET status = @to${extraSet.join()} '
          'WHERE id = @id AND status = ANY(@from)',
        ),
        parameters: params,
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> bulkTransition({
    List<String> excludeJobIds = const [],
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  }) {
    return guard('bulkTransition', 'jobs', () async {
      final extraSet = <String>[];
      final params = <String, Object?>{
        'from': fromStatuses,
        'to': toStatus,
        'keep': excludeJobIds,
      };
      extra.forEach((k, v) {
        final p = 'p_$k';
        extraSet.add(', $k = @$p');
        params[p] = v;
      });
      final r = await session.execute(
        Sql.named(
          'UPDATE jobs SET status = @to${extraSet.join()} '
          'WHERE status = ANY(@from) AND NOT (id = ANY(@keep))',
        ),
        parameters: params,
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> purgeExpired({required Duration retention}) {
    return guard('purgeExpired', 'jobs', () async {
      // PRD §21 retention：30 天终态 job，保留孤儿 result 依赖。
      // LB-13a：含 success slot 的 job 绝不清——删 job 会 CASCADE 删其 batch_results，
      // 否则成功产物从 gallery 静默消失。
      final r = await session.execute(
        Sql.named(
          'DELETE FROM jobs j '
          "WHERE j.status IN ('${JobStatuses.success}','${JobStatuses.error}',"
          "'${JobStatuses.cancelled}','${JobStatuses.timeout}') "
          "AND j.completed_at < now() - (@days::text || ' days')::interval "
          'AND NOT EXISTS ( '
          'SELECT 1 FROM nodes n WHERE n.id = j.result_node_id '
          'AND n.deleted_at IS NULL AND n.source_node_id IS NULL) '
          'AND NOT EXISTS (SELECT 1 FROM batch_results br '
          "WHERE br.job_id = j.id AND br.status = '${SlotStatuses.success}')",
        ),
        parameters: <String, Object?>{'days': retention.inDays},
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> purgePerCanvasCap({required int cap}) {
    return guard('purgePerCanvasCap', 'jobs', () async {
      // ME-32：只对终态行排名和清除——在途 job（pending/submitted/polling）
      // 既不占限额槽位也绝不被删。
      // LB-13a：含 success slot 的 job 绝不清（CASCADE 保护 gallery 产物）。
      final r = await session.execute(
        Sql.named(
          'WITH ranked AS ( '
          '  SELECT id, ROW_NUMBER() OVER ( '
          '    PARTITION BY canvas_id ORDER BY created_at DESC) AS rn, '
          '    result_node_id FROM jobs '
          "  WHERE status IN ('${JobStatuses.success}','${JobStatuses.error}',"
          "'${JobStatuses.cancelled}','${JobStatuses.timeout}')) "
          'DELETE FROM jobs WHERE id IN ( '
          '  SELECT r.id FROM ranked r WHERE r.rn > @cap '
          '  AND NOT EXISTS ( '
          '    SELECT 1 FROM nodes n WHERE n.id = r.result_node_id '
          '    AND n.deleted_at IS NULL AND n.source_node_id IS NULL) '
          '  AND NOT EXISTS (SELECT 1 FROM batch_results br '
          "  WHERE br.job_id = r.id AND br.status = '${SlotStatuses.success}'))",
        ),
        parameters: <String, Object?>{'cap': cap},
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> hardDelete(String id) {
    return guard('hardDelete', 'jobs', () async {
      final r = await session.execute(
        Sql.named('DELETE FROM jobs WHERE id = @id'),
        parameters: <String, Object?>{'id': id},
      );
      return r.affectedRows;
    });
  }
}
