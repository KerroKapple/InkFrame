// 数据入边只在使用时解析，不改连线（ADR-0016）。

enum InputRole {
  reference('reference'),
  firstFrame('first_frame'),
  lastFrame('last_frame');

  const InputRole(this.wire);
  final String wire;
}

typedef InputEdge = ({String sourceNodeId, InputRole role});

/// 同一画布上的在世节点。文本节点传正文（可为空串），其他节点传 null。
class InputNode {
  const InputNode({
    required this.id,
    this.isResult = false,
    this.sourceNodeId,
    this.createdAt,
    this.pinnedResultId,
    this.imageUrl,
    this.videoUrl,
    this.text,
  });

  final String id;
  final bool isResult;
  final String? sourceNodeId;
  final DateTime? createdAt;
  final String? pinnedResultId;
  final String? imageUrl;
  final String? videoUrl;
  final String? text;

  bool get hasVideo => videoUrl?.isNotEmpty ?? false;
  bool get hasImage => imageUrl?.isNotEmpty ?? false;
}

/// 在世成片按创建时间新到旧排列，画布列表主序是层级。
List<T> takesFor<T extends InputNode>({
  required String sourceNodeId,
  required Iterable<T> nodes,
  bool Function(T node)? accept,
}) {
  final stamped = <T>[];
  final unstamped = <T>[];
  for (final n in nodes) {
    if (!n.isResult || n.sourceNodeId != sourceNodeId) continue;
    if (!n.hasImage && !n.hasVideo) continue;
    if (accept != null && !accept(n)) continue;
    (n.createdAt == null ? unstamped : stamped).add(n);
  }
  stamped.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
  // 全缺时间戳时「最新」= 候选列表序末位，故这一组整体反转。
  return <T>[...stamped, ...unstamped.reversed];
}

/// 固定的必须仍在候选里，否则回落最新。分桶调用时可显式传固定 id。
T? currentTakeFor<T extends InputNode>({
  required String sourceNodeId,
  required Iterable<T> nodes,
  bool Function(T node)? accept,
  String? pinnedResultId,
}) {
  final all = takesFor(sourceNodeId: sourceNodeId, nodes: nodes, accept: accept);
  if (all.isEmpty) return null;
  final pin = pinnedResultId ??
      nodes.where((n) => !n.isResult && n.id == sourceNodeId).firstOrNull?.pinnedResultId;
  if (pin != null) {
    for (final n in all) {
      if (n.id == pin) return n;
    }
  }
  return all.first;
}

sealed class InputResolution {
  const InputResolution(this.edge);

  final InputEdge edge;
  InputRole get role => edge.role;
  String get sourceNodeId => edge.sourceNodeId;
}

final class ResolvedImage extends InputResolution {
  const ResolvedImage(super.edge, this.resolvedResultId, this.storedPath);

  final String resolvedResultId;

  /// 原样保留 image_url（画布相对路径）。
  final String storedPath;
}

final class ResolvedText extends InputResolution {
  const ResolvedText(super.edge, this.text);

  final String text;
}

enum UnresolvedReason { sourceMissing, noFinishedTake, video, slotNotUsed }

final class UnresolvedInput extends InputResolution {
  const UnresolvedInput(super.edge, this.reason);

  final UnresolvedReason reason;
}

extension ReferenceImageCount on Iterable<InputResolution> {
  int get resolvedReferenceCount =>
      whereType<ResolvedImage>().where((r) => r.role == InputRole.reference).length;
}

abstract final class InputResolver {
  /// [incoming] 只传目标的数据入边，按原序逐条返回。未指定时三个图像口都可用。
  static List<InputResolution> resolve({
    required Iterable<InputEdge> incoming,
    required Iterable<InputNode> nodes,
    Set<InputRole>? supportedRoles,
  }) {
    final byId = <String, InputNode>{};
    final bySource = <String, List<InputNode>>{};
    for (final node in nodes) {
      byId[node.id] = node;
      final source = node.sourceNodeId;
      if (source != null) {
        (bySource[source] ??= <InputNode>[]).add(node);
      }
    }

    InputResolution resolveEdge(InputEdge edge) {
      final source = byId[edge.sourceNodeId];
      // 文本并入提示词，不占图像口。
      if (source?.text case final String text) return ResolvedText(edge, text);
      if (supportedRoles != null && !supportedRoles.contains(edge.role)) {
        return UnresolvedInput(edge, UnresolvedReason.slotNotUsed);
      }
      if (source == null) return UnresolvedInput(edge, UnresolvedReason.sourceMissing);

      // 先定当前 take，再判媒体类型，不能跳过视频去找旧图。
      final take = source.isResult
          ? source
          : currentTakeFor(
              sourceNodeId: source.id,
              nodes: bySource[source.id] ?? const <InputNode>[],
              pinnedResultId: source.pinnedResultId,
            );
      if (take != null && take.hasVideo) {
        return UnresolvedInput(edge, UnresolvedReason.video);
      }
      if (take == null || !take.hasImage) {
        return UnresolvedInput(edge, UnresolvedReason.noFinishedTake);
      }
      return ResolvedImage(edge, take.id, take.imageUrl!);
    }

    return incoming.map(resolveEdge).toList(growable: false);
  }
}
