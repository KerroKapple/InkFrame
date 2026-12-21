// PostgresBatchResultRepository —— batch_results 表实现。
import 'package:postgres/postgres.dart';

import '../../core/constants/job_statuses.dart';
import '../../core/db/columns.dart';
import '../../core/interfaces/batch_result_repository.dart';
import '../base_repository.dart';

class PostgresBatchResultRepository
    with BaseRepository
    implements BatchResultRepository {
  PostgresBatchResultRepository(this.session);

  @override
  final Session session;

  @override
  Future<String> create({
    required String nodeId,
    required String jobId,
    required int slotIndex,
    required String status,
  }) {
    return guard('create', 'batch_results', () async {
      final r = await session.execute(
        Sql.named(
          'INSERT INTO batch_results (node_id, job_id, slot_index, status) '
          'VALUES (@nid, @jid, @si, @st) RETURNING id',
        ),
        parameters: <String, Object?>{
          'nid': nodeId,
          'jid': jobId,
          'si': slotIndex,
          'st': status,
        },
      );
      return r.first[0]!.toString();
    });
  }

  @override
  Future<Map<String, Object?>?> findById(String id) {
    return guard('findById', 'batch_results', () async {
      final r = await session.execute(
        Sql.named('SELECT * FROM batch_results WHERE id = @id'),
        parameters: <String, Object?>{'id': id},
      );
      return firstRow(r);
    });
  }

  @override
  Future<Map<String, Object?>?> findBySlot(
    String nodeId,
    int slotIndex,
  ) {
    return guard('findBySlot', 'batch_results', () async {
      final r = await session.execute(
        Sql.named(
          'SELECT * FROM batch_results WHERE node_id = @nid AND slot_index = @si',
        ),
        parameters: <String, Object?>{'nid': nodeId, 'si': slotIndex},
      );
      return firstRow(r);
    });
  }

  @override
  Future<List<Map<String, Object?>>> listByNode(String nodeId) {
    return guard('listByNode', 'batch_results', () async {
      final r = await session.execute(
        Sql.named(
          'SELECT * FROM batch_results WHERE node_id = @nid '
          'ORDER BY slot_index ASC',
        ),
        parameters: <String, Object?>{'nid': nodeId},
      );
      return allRows(r);
    });
  }

  @override
  Future<List<Map<String, Object?>>> listSuccessByProject(String projectId) {
    return guard('listSuccessByProject', 'batch_results', () async {
      final r = await session.execute(
        Sql.named(
          'SELECT br.*, n.canvas_id, c.project_id FROM batch_results br '
          'JOIN nodes n ON n.id = br.node_id AND n.deleted_at IS NULL '
          'JOIN canvases c ON c.id = n.canvas_id AND c.deleted_at IS NULL '
          "WHERE c.project_id = @pid AND br.status = '${SlotStatuses.success}' "
          'ORDER BY br.created_at DESC',
        ),
        parameters: <String, Object?>{'pid': projectId},
      );
      return allRows(r);
    });
  }

  @override
  Future<int> update(String id, Map<String, Object?> patch) {
    if (patch.isEmpty) return Future.value(0);
    return guard('update', 'batch_results', () async {
      final setParts = <String>[];
      final params = <String, Object?>{'id': id};
      patch.forEach((k, v) {
        final p = 'p_$k';
        setParts.add('$k = @$p');
        params[p] = v;
      });
      // 查槽位与回写之间可能已有另一轮成功。
      final guardSuccess = patch[BatchResultCol.status] == SlotStatuses.error
          ? " AND status <> '${SlotStatuses.success}'"
          : '';
      final r = await session.execute(
        Sql.named(
          'UPDATE batch_results SET ${setParts.join(', ')} '
          'WHERE id = @id$guardSuccess',
        ),
        parameters: params,
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> finalizePendingByJob(
    String jobId, {
    required String toStatus,
    String? errorCode,
  }) {
    return guard('finalizePendingByJob', 'batch_results', () async {
      final hasEc = errorCode != null;
      final r = await session.execute(
        Sql.named(
          'UPDATE batch_results SET status = @st, completed_at = now()'
          '${hasEc ? ', error_code = @ec' : ''} '
          "WHERE job_id = @jid AND status = '${SlotStatuses.generating}'",
        ),
        parameters: <String, Object?>{
          'jid': jobId,
          'st': toStatus,
          if (hasEc) 'ec': errorCode,
        },
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> finalizeAllPending({
    List<String> excludeJobIds = const [],
    required String toStatus,
    String? errorCode,
  }) {
    return guard('finalizeAllPending', 'batch_results', () async {
      final hasEc = errorCode != null;
      final r = await session.execute(
        Sql.named(
          'UPDATE batch_results SET status = @st, completed_at = now()'
          '${hasEc ? ', error_code = @ec' : ''} '
          "WHERE status = '${SlotStatuses.generating}' "
          'AND NOT (job_id = ANY(@keep))',
        ),
        parameters: <String, Object?>{
          'st': toStatus,
          'keep': excludeJobIds,
          if (hasEc) 'ec': errorCode,
        },
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> markPromoted({
    required String id,
    required String promotedNodeId,
  }) {
    return guard('markPromoted', 'batch_results', () async {
      final r = await session.execute(
        Sql.named(
          'UPDATE batch_results SET promoted = true, promoted_node_id = @pnid '
          'WHERE id = @id',
        ),
        parameters: <String, Object?>{'id': id, 'pnid': promotedNodeId},
      );
      return r.affectedRows;
    });
  }

  @override
  Future<int> hardDelete(String id) {
    return guard('hardDelete', 'batch_results', () async {
      final r = await session.execute(
        Sql.named('DELETE FROM batch_results WHERE id = @id'),
        parameters: <String, Object?>{'id': id},
      );
      return r.affectedRows;
    });
  }

  @override
  Future<List<String>> listAllOutputUrls() {
    return guard('listAllOutputUrls', 'batch_results', () async {
      // LB-13：孤儿回收引用集。全表非空 output_url，不分状态。
      final r = await session.execute(
        Sql.named(
          'SELECT output_url FROM batch_results '
          "WHERE output_url IS NOT NULL AND output_url <> ''",
        ),
      );
      return <String>[
        for (final row in r)
          if (row[0] is String) row[0]! as String,
      ];
    });
  }
}
