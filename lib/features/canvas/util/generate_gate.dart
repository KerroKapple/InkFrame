// 检查器、提示词条和画布命令共用的生成判据。
import '../../../core/graph/input_resolver.dart';
import '../../../core/models/provider_capabilities.dart';
import '../models/canvas_node.dart';
import 'canvas_inputs.dart';

/// 「生成」点不动的原因。按就近原则分层：提示词、输入、Key。
enum GenerateBlockReason {
  /// 提示词为空（去掉首尾空白后）。
  emptyPrompt,
  unresolvedInput,

  /// 供应商没解析出来，或它没配 API Key。
  missingApiKey,
}

/// 第一条拦住生成的输入（按入边顺序）的原因；「此模型不使用」不拦，跳过。null = 输入都能用。
UnresolvedReason? firstBlockingInput(Iterable<InputResolution> inputs) => inputs
    .whereType<UnresolvedInput>()
    .where((input) => input.reason != UnresolvedReason.slotNotUsed)
    .firstOrNull
    ?.reason;

/// 「生成」点不动的原因；null = 可以点。
///
/// 在途（提交中 / 生成中）不在这里判：检查器在途时整块换成进度视图，提示词条自己按在途置灰——
/// 那是「这一刻正忙」，不是「这样配不能生成」。
GenerateBlockReason? generateBlockReason({
  required bool promptEmpty,
  required bool hasApiKey,
  Iterable<InputResolution> inputs = const [],
  bool inputReadFailed = false,
}) {
  if (promptEmpty) return GenerateBlockReason.emptyPrompt;
  if (inputReadFailed || firstBlockingInput(inputs) != null) {
    return GenerateBlockReason.unresolvedInput;
  }
  if (!hasApiKey) return GenerateBlockReason.missingApiKey;
  return null;
}

/// [type] 类型的 config 节点可选的供应商（与对应检查器的下拉同一份）。
///
/// 视频：能文生视频或图生视频的；图像：全部（图像检查器的下拉本来就列全部）。
List<ProviderCapabilities> configProviderCandidates(
  CanvasNodeType type,
  List<ProviderCapabilities> all,
) {
  if (type != CanvasNodeType.video) return all;
  return all
      .where(
        (ProviderCapabilities c) =>
            c.modes.contains(GenerationMode.textToVideo) ||
            c.modes.contains(GenerationMode.imageToVideo),
      )
      .toList(growable: false);
}

/// 已存模型始终优先，只有默认选择看输入口。
String? resolveConfigProviderId({
  required String? savedProviderId,
  required String? lastUsedProviderId,
  required List<ProviderCapabilities> candidates,
  Set<InputRole> imageRoles = const {},
}) {
  if (savedProviderId != null) return savedProviderId;
  // 优先覆盖更多已连输入口，同分按上次使用、候选顺序选。
  String? best;
  int bestCount = -1;
  for (final candidate in candidates) {
    final count = imageRoles.isEmpty
        ? 0
        : supportedImageRoles(candidate).intersection(imageRoles).length;
    if (count > bestCount || (count == bestCount && candidate.providerId == lastUsedProviderId)) {
      bestCount = count;
      best = candidate.providerId;
    }
  }
  return best;
}
