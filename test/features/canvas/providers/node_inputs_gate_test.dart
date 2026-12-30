import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/graph/input_resolver.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/providers/node_inputs.dart';

import '../../../_harness/fake_providers.dart';

NodeInputRow _row(String id, EdgeRole role, UnresolvedReason reason) => (
  edge: CanvasEdge(
    id: id,
    canvasId: 'c1',
    sourceNodeId: id,
    targetNodeId: 'V',
    edgeType: EdgeType.data,
    role: role,
  ),
  source: null,
  nameNode: null,
  resolution: UnresolvedInput(
    (sourceNodeId: id, role: InputRole.values.byName(role.name)),
    reason,
  ),
  takeNumber: null,
);

NodeInputs _inputs(List<NodeInputRow> rows, {bool known = true}) => (
  providerId: 'video',
  defaultProviderId: null,
  caps: known ? fakeVideoCapabilities(id: 'video') : null,
  rows: rows,
  sourceNodeIds: [for (final row in rows) row.edge.sourceNodeId],
  refCount: 0,
  loadError: null,
);

void main() {
  test('IN-2.11 只收集模型不用的输入口，按入边顺序去重', () {
    final inputs = _inputs([
      _row('A', EdgeRole.lastFrame, UnresolvedReason.slotNotUsed),
      _row('B', EdgeRole.firstFrame, UnresolvedReason.noFinishedTake),
      _row('C', EdgeRole.reference, UnresolvedReason.slotNotUsed),
      _row('D', EdgeRole.reference, UnresolvedReason.slotNotUsed),
    ]);
    expect(inputs.unusedRoles, [EdgeRole.lastFrame, EdgeRole.reference]);
    expect(inputs.hasUnusedImage, isTrue);
  });

  test('IN-2.11 模型不用首帧时仍可生成', () {
    final inputs = _inputs([
      _row('A', EdgeRole.firstFrame, UnresolvedReason.slotNotUsed),
    ]);
    expect(inputs.unusedRoles, [EdgeRole.firstFrame]);
    expect(inputs.inputBlockReason, isNull);
  });

  test('IN-2.11 模型能力未知时卡片不标，提示词条照旧提示（与检查器输入行同口径）', () {
    final inputs = _inputs([
      _row('A', EdgeRole.firstFrame, UnresolvedReason.slotNotUsed),
    ], known: false);
    expect(inputs.unusedRoles, isEmpty);
    expect(inputs.hasUnusedImage, isTrue);
  });
}
