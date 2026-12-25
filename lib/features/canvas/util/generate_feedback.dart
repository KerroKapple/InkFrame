import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/logger.dart';
import '../../../core/errors/ink_error.dart';
import '../../../core/graph/input_resolver.dart';
import '../../../core/interfaces/toast_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/l10n_x.dart';
import '../../notifications/providers/toast_service_provider.dart';
import '../models/canvas_node.dart';
import '../providers/inspector_pending_config.dart';
import '../providers/inspector_submit_controller.dart';
import '../providers/node_inputs.dart';
import 'generate_gate.dart';

String? generateDisabledText(
  AppLocalizations l,
  CanvasNode node,
  NodeInputs inputs,
  GenerateBlockReason? reason,
) {
  final video = node.type == CanvasNodeType.video;
  final error = inputs.loadError;
  return switch (reason) {
    GenerateBlockReason.emptyPrompt =>
      video ? l.inspectorVideoGenerateDisabledEmptyPrompt : l.inspectorGenerateDisabledEmptyPrompt,
    GenerateBlockReason.unresolvedInput when error is InkError => l10nErrorFor(l, error),
    GenerateBlockReason.unresolvedInput => switch (firstBlockingInput(
      inputs.rows.map((row) => row.resolution),
    )) {
      UnresolvedReason.video => l.errorUnresolvedInputVideo,
      UnresolvedReason.sourceMissing => l.errorUnresolvedInputDeleted,
      _ => l.errorUnresolvedInput,
    },
    GenerateBlockReason.missingApiKey =>
      video ? l.inspectorVideoGenerateDisabledNoKey : l.inspectorGenerateDisabledNoKey,
    null => null,
  };
}

/// 菜单和重跑可能没有挂载的生成按钮，要等首次 Key 查询。
Future<bool> allowGenerate(
  BuildContext context,
  WidgetRef ref,
  CanvasNode node,
  NodeInputs inputs, {
  String? prompt,
}) async {
  final l = context.l10n;
  final toast = ref.read(toastServiceProvider);
  final empty = (prompt ?? ref.read(inspectorPromptProvider(node)) ?? '').trim().isEmpty;
  final id = inputs.providerId;
  final reason = inputs.blockReason(promptEmpty: empty, hasApiKey: false);
  if (inputs.loadError case final InkError error when reason == GenerateBlockReason.unresolvedInput) {
    ref.read(loggerProvider).warn(
      'canvas.generate',
      'generation input read failed',
      extra: {
        'config_node_id': node.id,
        'source_node_ids': inputs.sourceNodeIds,
        'reason': error.code.wire,
      },
    );
  }
  if (reason == GenerateBlockReason.missingApiKey && id != null) {
    try {
      if (await ref.read(inspectorHasApiKeyProvider(id).future)) return true;
    } on InkError catch (error) {
      toast.show(l10nErrorFor(l, error), kind: ToastKind.error);
      return false;
    }
  }
  final message = generateDisabledText(l, node, inputs, reason);
  if (message == null) return true;
  toast.show(message, kind: ToastKind.error);
  return false;
}
