import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/preferences.dart';
import '../../../core/di/providers.dart';
import '../../../core/errors/ink_error.dart';
import '../../../core/graph/input_resolver.dart';
import '../../../core/models/provider_capabilities.dart';
import '../models/canvas_edge.dart';
import '../models/canvas_node.dart';
import '../util/canvas_inputs.dart';
import '../util/generate_gate.dart';
import '../util/input_source_name.dart';
import '../util/take_numbers.dart';
import 'canvas_edges_controller.dart';
import 'canvas_nodes_controller.dart';
import 'inspector_pending_config.dart';

typedef NodeInputRow = ({
  CanvasEdge edge,
  CanvasNode? source,

  /// 行上显示名字用的节点：无名产物取它的配置卡（见 util/input_source_name.dart）。
  CanvasNode? nameNode,
  InputResolution resolution,
  int? takeNumber,
});

typedef NodeInputs = ({
  String? providerId,
  String? defaultProviderId,
  ProviderCapabilities? caps,
  List<NodeInputRow> rows,
  List<String> sourceNodeIds,
  int refCount,
  Object? loadError,
});

extension NodeInputGate on NodeInputs {
  /// 菜单和重跑在点击时再检查提示词和 Key。
  GenerateBlockReason? get inputBlockReason => blockReason(promptEmpty: false, hasApiKey: true);

  GenerateBlockReason? blockReason({required bool promptEmpty, required bool hasApiKey}) =>
      generateBlockReason(
        promptEmpty: promptEmpty,
        hasApiKey: hasApiKey,
        inputs: rows.map((row) => row.resolution),
        inputReadFailed: loadError is InkError,
      );

  /// 按入边顺序去重。模型能力未知时，不能断言它不用哪个输入口。
  List<EdgeRole> get unusedRoles {
    if (caps == null || rows.isEmpty) return const [];
    return List.unmodifiable(<EdgeRole>{
      for (final row in rows)
        if (row.resolution case UnresolvedInput(reason: UnresolvedReason.slotNotUsed))
          row.edge.role,
    });
  }

  /// 提示词条用：任何一行是「此模型不使用」就提示——模型能力未知时也算，与检查器输入行同一口径。
  /// 节点卡读 [unusedRoles]（能力未知不标），两处有意不同。
  bool get hasUnusedImage => rows
      .map((row) => row.resolution)
      .whereType<UnresolvedInput>()
      .any((input) => input.reason == UnresolvedReason.slotNotUsed);
}

final nodeInputsProvider = Provider.autoDispose.family<NodeInputs, CanvasNode>(
  (ref, target) {
    final canvasId = target.canvasId;
    final nodesAsync = canvasId == null
        ? null
        : ref.watch(canvasNodesControllerProvider(canvasId));
    final edgesAsync = canvasId == null
        ? null
        : ref.watch(canvasEdgesControllerProvider(canvasId));
    final nodes = nodesAsync?.valueOrNull ?? const <CanvasNode>[];
    final byId = {for (final node in nodes) node.id: node};
    final config = byId[target.id] ?? target;
    final saved = ref.watch(inspectorPendingConfigProvider(target.id).select(
      (patch) => patch.containsKey('provider_id')
          ? patch['provider_id']
          : config.typeConfig['provider_id'],
    ));
    // 新边追加在末尾，同序时保留仓储顺序。
    final ordered = SplayTreeMap<int, List<CanvasEdge>>();
    for (final edge in edgesAsync?.valueOrNull ?? const <CanvasEdge>[]) {
      if (edge.targetNodeId != target.id || edge.edgeType != EdgeType.data) continue;
      (ordered[edge.sortOrder] ??= []).add(edge);
    }
    final incoming = ordered.values.expand((group) => group).toList();
    final wires = incoming.map(canvasInputEdge);
    final capabilities = ref.watch(providerCapabilitiesListProvider);
    final prefs = ref.watch(preferencesServiceProvider).current;
    final loadError = edgesAsync?.error ?? nodesAsync?.error;
    final ready = nodesAsync?.hasValue == true &&
        edgesAsync?.hasValue == true &&
        loadError == null;
    final id = resolveConfigProviderId(
      savedProviderId: saved is String ? saved : null,
      lastUsedProviderId: config.type == CanvasNodeType.video
          ? prefs.lastVideoProviderId
          : prefs.lastImageProviderId,
      candidates: configProviderCandidates(config.type, capabilities),
      imageRoles: ready && config.type == CanvasNodeType.video && saved == null
          ? videoImageRoles(wires, nodes)
          : const {},
    );
    final caps = capabilities.where((c) => c.providerId == id).firstOrNull;

    final inputs = ready && incoming.isNotEmpty
        ? resolveCanvasInputs(incoming: wires, nodes: nodes, caps: caps)
        : const <InputResolution>[];
    final numbers = inputs.isEmpty ? const <String, int>{} : takeNumbersOn(nodes);
    return (
      providerId: id,
      defaultProviderId: saved is String ? null : id,
      caps: caps,
      sourceNodeIds: edgesAsync?.hasError == true
          ? const <String>[]
          : [for (final edge in incoming) edge.sourceNodeId],
      rows: [
        for (final (index, input) in inputs.indexed)
          (
            edge: incoming[index],
            source: byId[input.sourceNodeId],
            nameNode: inputNameNode(byId[input.sourceNodeId], byId),
            resolution: input,
            takeNumber: input is ResolvedImage ? numbers[input.resolvedResultId] : null,
          ),
      ],
      refCount: inputs.resolvedReferenceCount,
      loadError: loadError,
    );
  },
  name: 'nodeInputsProvider',
);
