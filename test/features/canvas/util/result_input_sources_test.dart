import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/util/result_input_sources.dart';

const _source = CanvasNode(
  id: 'a',
  label: 'A',
  type: CanvasNodeType.image,
  typeConfig: {'pinned_result_id': 'one'},
);

CanvasNode _take(String id, int day) => CanvasNode(
  id: id,
  label: '',
  type: CanvasNodeType.image,
  role: NodeRole.result,
  sourceNodeId: 'a',
  canvasId: 'c',
  createdAt: DateTime.utc(2026, 1, day),
  typeConfig: {'image_url': 'images\\$id.png'},
);

const _first = {
  'role': 'first_frame',
  'source_node_id': 'a',
  'resolved_result_id': 'two',
  'resolved_path': 'canvases/c/images/two.png',
};

CanvasNode _result(List<Object?> sources) => CanvasNode(
  id: 'out',
  label: '',
  type: CanvasNodeType.video,
  role: NodeRole.result,
  canvasId: 'c',
  typeConfig: {
    'gen_inputs': {'sources': sources},
  },
);

void main() {
  final one = _take('one', 1);
  final two = _take('two', 2);

  test('IN-3.2 按快照顺序保留图片和重复引用，忽略文本与当前 take', () {
    final result = _result([
      _first,
      {'role': 'reference', 'node_id': 't', 'text': 'fog'},
      {..._first, 'role': 'reference', 'source_node_id': 'two'},
      {'role': 'last_frame', 'node_id': 'one', 'image_url': 'images/one.png'},
    ]);
    final rows = resultInputSources(result, [_source, two, one]);
    expect(rows.map((r) => r.role), [EdgeRole.firstFrame, EdgeRole.reference, EdgeRole.lastFrame]);
    expect(rows.map((r) => r.target), [two, two, one]);
    expect(rows.map((r) => r.takeNumber), [2, 2, 1]);
    expect(rows.map((r) => r.name), ['A', 'A', 'A']);
    expect(rows.every((r) => !r.imageChanged), isTrue);
  });

  test('IN-3.2 转正后仍指向原节点，按完整路径辨别换图', () {
    final promoted = two.copyWith(typeConfig: {'image_url': 'other/two.png'});
    final row = resultInputSources(_result([_first]), [_source, promoted]).single;
    expect(row.target, promoted);
    expect(row.takeNumber, isNull);
    expect(row.imageChanged, isTrue);
  });

  test('IN-3.2 产物删除后保留来源，不用当前 take 替代', () {
    final row = resultInputSources(_result([_first]), [_source, one]).single;
    expect(row.name, 'A');
    expect(row.target, isNull);
    expect(row.takeNumber, isNull);
    expect(resultInputSources(_result([_first]), []).single.name, 'two.png');
  });

  test('IN-3.2 旧快照不从配置推断产物，缺失或损坏的输入跳过', () {
    final result = _result([
      null,
      {'role': 'reference', 'node_id': 't'},
      {'role': 'reference', 'node_id': 'a', 'image_url': 'images/one.png'},
      {..._first, 'resolved_path': '../two.png'},
      {'role': 'reference', 'node_id': 'one', 'image_url': 'images/old.png'},
    ]);
    final row = resultInputSources(result, [_source, one]).single;
    expect(row.target, one);
    expect(row.imageChanged, isTrue);
    expect(resultInputSources(result.copyWith(typeConfig: const {}), [one]), isEmpty);
    expect(resultInputSources(result.copyWith(typeConfig: const {'gen_inputs': 1}), [one]), isEmpty);
  });
}
