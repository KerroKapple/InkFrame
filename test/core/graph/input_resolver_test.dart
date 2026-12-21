import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/graph/input_resolver.dart';

const _first = (sourceNodeId: 'A', role: InputRole.firstFrame);
const _ref = (sourceNodeId: 'A', role: InputRole.reference);
const _config = InputNode(id: 'A');
const _pending = InputNode(id: 'pending', isResult: true, sourceNodeId: 'A', imageUrl: '');

InputNode _take(String id, int day, {bool video = false}) => InputNode(
      id: id,
      isResult: true,
      sourceNodeId: 'A',
      createdAt: DateTime.utc(2026, 1, day),
      imageUrl: video ? null : 'images/$id.png',
      videoUrl: video ? 'videos/$id.mp4' : null,
    );

InputResolution _resolve(List<InputNode> nodes, [InputEdge edge = _first]) =>
    InputResolver.resolve(incoming: [edge], nodes: nodes).single;

void main() {
  final old = _take('take1', 1);
  final latest = _take('take2', 2);

  test('IN-2.1 首帧取最新成片，不受节点层级和占位影响', () {
    final nodes = [_config, latest, old, _pending];
    for (final order in [nodes, nodes.reversed.toList()]) {
      final image = _resolve(order) as ResolvedImage;
      expect(image.role, InputRole.firstFrame);
      expect(image.sourceNodeId, 'A');
      expect(image.resolvedResultId, 'take2');
      expect(image.storedPath, 'images/take2.png');
    }
  });

  test('IN-2.2 固定优先，固定失效或指向占位时回落最新', () {
    String selected(String pin) {
      final config = InputNode(id: 'A', pinnedResultId: pin);
      return (_resolve([config, latest, old, _pending]) as ResolvedImage).resolvedResultId;
    }

    expect(selected('take1'), 'take1');
    expect(selected('deleted'), 'take2');
    expect(selected('pending'), 'take2');
  });

  test('IN-2.3 / IN-2.4 首帧和参考图区分源缺失与无成片', () {
    for (final edge in [_first, _ref]) {
      expect((_resolve([old], edge) as UnresolvedInput).reason, UnresolvedReason.sourceMissing);
      for (final nodes in const [[_config], [_config, _pending]]) {
        expect((_resolve(nodes, edge) as UnresolvedInput).reason, UnresolvedReason.noFinishedTake);
      }
    }
    const direct = (sourceNodeId: 'pending', role: InputRole.lastFrame);
    expect((_resolve([_pending, latest], direct) as UnresolvedInput).reason,
        UnresolvedReason.noFinishedTake);
  });

  test('IN-2.5 直接连产物时钉住它，孤儿产物也能用', () {
    const direct = (sourceNodeId: 'take1', role: InputRole.firstFrame);
    const orphan = InputNode(id: 'take1', isResult: true, imageUrl: 'imports/one.png');
    for (final nodes in [[_config, old, latest], [old]]) {
      final image = _resolve(nodes, direct) as ResolvedImage;
      expect(image.sourceNodeId, 'take1');
      expect(image.resolvedResultId, 'take1');
      expect(image.storedPath, 'images/take1.png');
    }
    final imported = _resolve([orphan], direct) as ResolvedImage;
    expect(imported.resolvedResultId, 'take1');
    expect(imported.storedPath, 'imports/one.png');
  });

  test('IN-2.6 解析结果不随之后的新增或转正变化', () {
    final nodes = [_config, old];
    final resolved = InputResolver.resolve(incoming: const [_first], nodes: nodes);
    nodes[1] = const InputNode(
      id: 'take1', isResult: true, sourceNodeId: 'A', imageUrl: 'images/promoted.png',
    );
    nodes.add(latest);
    expect((resolved.single as ResolvedImage).storedPath, 'images/take1.png');
  });

  test('当前是视频时不回退到图片，直接连视频也不可用', () {
    final video = _take('movie', 3, video: true);
    const pin = InputNode(id: 'A', pinnedResultId: 'movie');
    const direct = (sourceNodeId: 'movie', role: InputRole.reference);
    for (final result in [
      _resolve([_config, old, video]),
      _resolve([pin, video, _take('later', 4)], _ref),
      _resolve([video], direct),
    ]) {
      expect((result as UnresolvedInput).reason, UnresolvedReason.video);
    }
  });

  test('IN-2.7 保持入边顺序，只计解析成功的参考图边', () {
    const edges = [
      _ref,
      _first,
      (sourceNodeId: 'txt', role: InputRole.reference),
      (sourceNodeId: 'missing', role: InputRole.reference),
      (sourceNodeId: 'A', role: InputRole.lastFrame),
      (sourceNodeId: 'movie', role: InputRole.reference),
      (sourceNodeId: 'take1', role: InputRole.reference),
    ];
    final results = InputResolver.resolve(
      incoming: edges,
      nodes: [
        _config,
        old,
        const InputNode(id: 'txt', text: 'fog'),
        const InputNode(id: 'movie', isResult: true, videoUrl: 'videos/out.mp4'),
      ],
      supportedRoles: const {InputRole.reference, InputRole.firstFrame},
    );
    expect(results.map((r) => r.edge), edges);
    expect((results[2] as ResolvedText).text, 'fog');
    expect((results[3] as UnresolvedInput).reason, UnresolvedReason.sourceMissing);
    expect((results[4] as UnresolvedInput).reason, UnresolvedReason.slotNotUsed);
    expect(results.resolvedReferenceCount, 2);
  });

  test('IN-2.7 同一张图用于首帧、尾帧和参考图时只占一份参考配额', () {
    final results = InputResolver.resolve(
      incoming: const [_first, (sourceNodeId: 'A', role: InputRole.lastFrame), _ref],
      nodes: [_config, latest],
    );
    expect(results, everyElement(isA<ResolvedImage>()));
    expect(results.map((r) => r.role.wire), ['first_frame', 'last_frame', 'reference']);
    expect(results.resolvedReferenceCount, 1);
  });

  test('IN-2.7 模型不用参考图时，文本仍并入提示词', () {
    final results = InputResolver.resolve(
      incoming: const [_ref, (sourceNodeId: 'txt', role: InputRole.reference)],
      nodes: [_config, old, const InputNode(id: 'txt', text: '')],
      supportedRoles: const <InputRole>{},
    );
    expect((results.first as UnresolvedInput).reason, UnresolvedReason.slotNotUsed);
    expect(results.last, isA<ResolvedText>());
    expect(results.resolvedReferenceCount, 0);
  });
}
