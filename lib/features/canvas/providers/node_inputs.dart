import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/preferences.dart';
import '../../../core/di/providers.dart';
import '../../../core/graph/input_resolver.dart';
import '../../../core/models/provider_capabilities.dart';
import '../models/canvas_edge.dart';
import '../models/canvas_node.dart';
import '../util/canvas_inputs.dart';
import '../util/generate_gate.dart';
import '../util/take_numbers.dart';
import 'canvas_edges_controller.dart';
import 'canvas_nodes_controller.dart';
import 'inspector_pending_config.dart';

typedef NodeInputRow = ({
  CanvasEdge edge,
  CanvasNode? source,
  InputResolution resolution,
  int? takeNumber,
});

typedef NodeInputs = ({
  ProviderCapabilities? caps,
  List<NodeInputRow> rows,
  int refCount,
  Object? loadError,
});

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
    final capabilities = ref.watch(providerCapabilitiesListProvider);
    final prefs = ref.watch(preferencesServiceProvider).current;
    final id = resolveConfigProviderId(
      savedProviderId: saved is String ? saved : null,
      lastUsedProviderId: config.type == CanvasNodeType.video
          ? prefs.lastVideoProviderId
          : prefs.lastImageProviderId,
      candidates: configProviderCandidates(config.type, capabilities),
    );
    final caps = capabilities.where((c) => c.providerId == id).firstOrNull;

    // 新边追加在末尾，同序时保留仓储顺序。
    final ordered = SplayTreeMap<int, List<CanvasEdge>>();
    for (final edge in edgesAsync?.valueOrNull ?? const <CanvasEdge>[]) {
      if (edge.targetNodeId != target.id || edge.edgeType != EdgeType.data) continue;
      (ordered[edge.sortOrder] ??= []).add(edge);
    }
    final loadError = edgesAsync?.error ?? nodesAsync?.error;
    if (nodesAsync?.valueOrNull == null || ordered.isEmpty || loadError != null) {
      return (caps: caps, rows: const <NodeInputRow>[], refCount: 0, loadError: loadError);
    }
    final incoming = ordered.values.expand((group) => group).toList();
    final inputs = resolveCanvasInputs(
      incoming: incoming.map((edge) => (
        sourceNodeId: edge.sourceNodeId,
        wireRole: CanvasEdgeMapping.roleToDb(edge.role),
      )),
      nodes: nodes,
      caps: caps,
    );
    final numbers = takeNumbersOn(nodes);
    return (
      caps: caps,
      rows: [
        for (final (index, input) in inputs.indexed)
          (
            edge: incoming[index],
            source: byId[input.sourceNodeId],
            resolution: input,
            takeNumber: input is ResolvedImage ? numbers[input.resolvedResultId] : null,
          ),
      ],
      refCount: inputs.resolvedReferenceCount,
      loadError: null,
    );
  },
  name: 'nodeInputsProvider',
);
