// InspectorStatusPanel：image/video Inspector 共用的四态生成视图。
//
// 直接消费 InspectorSubmitController 的 sealed 状态：
//   idle 渲染 Generate 按钮（带 disabled 原因 tooltip），其它三态接管按钮位置
//   显示进度 / 本地化错误 + Retry。错误文案在本文件统一映射 ARB——
//   原始错误结构留在 InspectorSubmitError，UI 绝不直出 toString / 枚举名。
//
// InspectorStatusBinding：再包一层 hasApiKey（FutureProvider 缓存）+
// 提示词、输入、Key 的置灰原因，两个检查器共用。
//
// idle 按钮可点且给了 costEstimate 时，悬停出花费明细（CostBreakdownTooltip，与提示词条同一张卡）；
// 置灰时只出原有的原因 tooltip，不叠明细。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/interfaces/toast_service.dart';
import '../../../l10n/l10n_x.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/tokens.dart';
import '../../generation/models/job_state.dart';
import '../../generation/providers/jobs_registry.dart';
import '../../generation/services/node_cost.dart';
import '../../notifications/providers/toast_service_provider.dart';
import '../models/canvas_node.dart';
import '../providers/inspector_submit_controller.dart';
import '../providers/node_inputs.dart';
import '../util/generate_feedback.dart';
import 'cost_breakdown_tooltip.dart';

/// 该 config 节点当前活跃（非终态）的 job——从注册表镜像取最近一条。
JobState? _activeJobFor(List<JobState> jobs, String nodeId) {
  JobState? found;
  for (final e in jobs) {
    if (e.sourceNodeId == nodeId && !e.isTerminal) found = e;
  }
  return found;
}

/// 把真实 job 状态映射成 Inspector 视图态：队列/提交→Submitting，运行→带真实进度。
InspectorSubmitState _jobToInspectorView(JobState job) => switch (job) {
      JobQueued() || JobSubmitting() => const InspectorSubmitSubmitting(),
      JobRunning(:final progress) =>
        InspectorSubmitRunning(progress: progress > 0 ? progress : null),
      _ => const InspectorSubmitIdle(),
    };

/// InspectorSubmitError → 用户可读文案。exhaustive switch，新错误类型漏映射编译期报错。
String inspectorSubmitErrorText(BuildContext context, InspectorSubmitError e) {
  final l = context.l10n;
  return switch (e) {
    InspectorMissingApiKey() => l.generationMissingKey,
    InspectorInvalidConfig(reason: final r) => l.generationInvalidConfig(r),
    InspectorProviderNotRegistered() => l.generationProviderNotRegistered,
    InspectorInkFailure(error: final err) => l10nError(context, err),
  };
}

/// 检查器和提示词条共用一张输入错误卡，只在提交失败时弹出。
InspectorSubmitState watchInspectorSubmit(BuildContext context, WidgetRef ref, String nodeId) {
  final provider = inspectorSubmitControllerProvider(nodeId);
  ref.listen(provider, (_, next) {
    if (next case InspectorSubmitFailure(error: final InspectorInkFailure failure)
        when failure.blocksInput) {
      ref.read(toastServiceProvider).show(
        inspectorSubmitErrorText(context, failure),
        kind: ToastKind.error,
        dedupeKey: 'generation-input:$nodeId',
      );
    }
  });
  return ref.watch(provider);
}

/// hasApiKey 解析 + disabled 原因分层，再委托 InspectorStatusPanel。
/// image / video Inspector 复用。
class InspectorStatusBinding extends ConsumerWidget {
  const InspectorStatusBinding({
    super.key,
    required this.node,
    required this.providerId,
    required this.promptEmpty,
    required this.generateLabel,
    required this.onSubmit,
    this.costEstimate,
  });

  final CanvasNode node;
  final String? providerId;
  final bool promptEmpty;
  final String generateLabel;
  final VoidCallback onSubmit;

  /// 这一次生成的花费估算（estimateNodeCost）；null = 不出明细。
  final NodeCostEstimate? costEstimate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nodeId = node.id;
    final state = watchInspectorSubmit(context, ref, nodeId);
    // 真实进度来源：注册表里该节点的活跃 job（覆盖提交控制器的瞬时态）；
    // 无活跃 job 时回落到提交控制器态（idle 按钮 / 提交前的失败）。
    final activeJob = ref.watch(
      jobsRegistryProvider.select((jobs) => _activeJobFor(jobs, nodeId)),
    );
    final pid = providerId;
    final hasKey = pid != null &&
        (ref.watch(inspectorHasApiKeyProvider(pid)).valueOrNull ?? false);

    // 能不能点与画布底部提示词条同一个判据（util/generate_gate.dart）。
    final inputs = ref.watch(nodeInputsProvider(node));
    final block = inputs.blockReason(promptEmpty: promptEmpty, hasApiKey: hasKey);
    return InspectorStatusPanel(
      view: activeJob != null ? _jobToInspectorView(activeJob) : state,
      generateLabel: generateLabel,
      canSubmit: block == null,
      disabledReason: generateDisabledText(context.l10n, node, inputs, block),
      onSubmit: onSubmit,
      costEstimate: costEstimate,
    );
  }
}

class InspectorStatusPanel extends StatelessWidget {
  const InspectorStatusPanel({
    super.key,
    required this.view,
    required this.generateLabel,
    required this.canSubmit,
    required this.onSubmit,
    this.disabledReason,
    this.costEstimate,
  });

  final InspectorSubmitState view;
  final String generateLabel;
  final bool canSubmit;
  final VoidCallback onSubmit;

  /// idle 态按钮 disabled 时的 tooltip；canSubmit=true 则忽略。
  final String? disabledReason;

  /// idle 态按钮可点时悬停出的花费明细；null = 不出。按钮置灰时忽略。
  final NodeCostEstimate? costEstimate;

  @override
  Widget build(BuildContext context) {
    return switch (view) {
      InspectorSubmitIdle() => _IdleButton(
          label: generateLabel,
          canSubmit: canSubmit,
          disabledReason: disabledReason,
          costEstimate: costEstimate,
          onPressed: onSubmit,
        ),
      InspectorSubmitSubmitting() => _ProgressRow(
          label: context.l10n.inspectorStatusSubmitting,
        ),
      InspectorSubmitRunning(progress: final p) => _RunningPanel(progress: p),
      InspectorSubmitFailure(error: final e) => _ErrorPanel(
          message: inspectorSubmitErrorText(context, e),
          onRetry: canSubmit ? onSubmit : null,
        ),
    };
  }
}

class _IdleButton extends StatelessWidget {
  const _IdleButton({
    required this.label,
    required this.canSubmit,
    required this.disabledReason,
    required this.costEstimate,
    required this.onPressed,
  });

  final String label;
  final bool canSubmit;
  final String? disabledReason;
  final NodeCostEstimate? costEstimate;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: canSubmit ? onPressed : null,
      child: Text(label),
    );
    if (!canSubmit) {
      // 置灰：只出原因，不叠明细（点不动时报价没有意义）。
      return disabledReason == null ? button : Tooltip(message: disabledReason!, child: button);
    }
    return CostBreakdownTooltip(estimate: costEstimate, child: button);
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.inkColors;
    final typo = context.inkTypography;
    return Row(
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: InkSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: typo.body.copyWith(color: colors.fg2),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _RunningPanel extends StatelessWidget {
  const _RunningPanel({required this.progress});
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.inkColors;
    final typo = context.inkTypography;
    final p = progress;
    final label = p == null
        ? context.l10n.inspectorStatusRunning
        : context.l10n.inspectorStatusRunningWithProgress((p * 100).round());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(InkRadius.sm),
          child: LinearProgressIndicator(
            value: p?.clamp(0.0, 1.0),
            minHeight: 4,
            backgroundColor: colors.surface3,
          ),
        ),
        const SizedBox(height: InkSpacing.xs),
        Text(label, style: typo.meta.copyWith(color: colors.fg3)),
      ],
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  /// 已本地化的错误描述（inspectorSubmitErrorText 产出）。
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.inkColors;
    final typo = context.inkTypography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(InkSpacing.sm),
          decoration: BoxDecoration(
            color: colors.surface2,
            borderRadius: BorderRadius.circular(InkRadius.sm),
            border: Border.all(color: colors.danger),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 16, color: colors.danger),
              const SizedBox(width: InkSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.inspectorStatusErrorTitle,
                      style: typo.body.copyWith(color: colors.fg1),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: typo.meta.copyWith(color: colors.fg3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: InkSpacing.sm),
        FilledButton.tonalIcon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh, size: 16),
          label: Text(context.l10n.inspectorRetry),
        ),
      ],
    );
  }
}
