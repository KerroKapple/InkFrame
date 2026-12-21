// VideoConfigInspector：单选 video config 节点时的参数面板（Workspace v2 稿的三组）。
//
//   模型     供应商 / 片长 / 预估费用
//   关键帧   入边（起始帧 / 结束帧 / 参考帧 的连线 + 角色）
//   镜头运动 运镜方式 / 景别 / 机位角度 / 运镜幅度 / 焦段（P3 镜头语言：全量枚举，不按 provider 能力位隐藏）
// 之后是既有的角色区（maxRefImages>0 才挂）与生成状态。
//
// 提示词在画布底部编辑，生成时读取最新编辑。
// mode（t2v vs i2v）在 GenerationController 根据 incoming data edges 自动推断。
// 稿上的「模型 / 帧率 / 画幅」在 provider 能力表里没有对应字段，不画。
// camera 枚举经 `util/camera_labels.dart` 映射展示（SB-3 起与 shot 面板共享）。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/preferences.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/provider_capabilities.dart';
import '../../../core/models/shot_language.dart';
import '../../../l10n/l10n_x.dart';
import '../../../theme/tokens.dart';
import '../../generation/services/node_cost.dart';
import '../models/canvas_node.dart';
import '../providers/inspector_pending_config.dart';
import '../providers/inspector_submit_controller.dart';
import '../providers/node_inputs.dart';
import '../util/camera_labels.dart';
import '../util/generate_gate.dart';
import 'characters_section.dart';
import 'inspector_rows.dart';
import 'inspector_status_panel.dart';
import 'node_inputs_section.dart';

class VideoConfigInspector extends ConsumerStatefulWidget {
  const VideoConfigInspector({super.key, required this.node});

  final CanvasNode node;

  @override
  ConsumerState<VideoConfigInspector> createState() =>
      _VideoConfigInspectorState();
}

class _VideoConfigInspectorState extends ConsumerState<VideoConfigInspector> {
  CameraMovement? _camera;
  ShotLanguage _lang = ShotLanguage.empty;

  InspectorSubmitController get _submitCtrl =>
      ref.read(inspectorSubmitControllerProvider(widget.node.id).notifier);

  @override
  void initState() {
    super.initState();
    // 已存 + 本控制器还挂着的本地补丁（写失败等重试时控制器保活、补丁还在）：切走再切回来，初值与提示词条
    // 估价用的是同一份配置（W2 验收 #5）。
    final Map<String, Object?> tc = <String, Object?>{
      ...widget.node.typeConfig,
      ...ref.read(inspectorPendingConfigProvider(widget.node.id)),
    };

    // P3：运镜不再钳到 provider 的 supportedCameras——它是导演意图，落库 + 注入提示词；
    // 是否作为参数下发由 GenerationController 按能力位决定。
    _camera = parseCameraMovement(tc['camera']);
    _lang = ShotLanguage.fromTypeConfig(tc);
  }

  void _submit(String? providerId, int? durationSec) {
    final prompt = ref.read(inspectorPromptProvider(widget.node)).trim();
    if (prompt.isEmpty || providerId == null) return;
    _submitCtrl.submit(<String, Object?>{
      'prompt': prompt,
      'provider_id': providerId,
      if (durationSec != null) 'duration_ms': durationSec * 1000,
      if (_camera != null) 'camera': _camera!.name,
      ..._lang.toTypeConfigPatch(),
    });
  }

  /// 镜头语言四字段：改一项即落盘该项（空值写 null = 清除）。
  void _saveLang(ShotLanguage next) {
    setState(() => _lang = next);
    _submitCtrl.saveConfig(next.toTypeConfigPatch());
  }

  @override
  Widget build(BuildContext context) {
    final prompt = ref.watch(inspectorPromptProvider(widget.node));
    final all = ref.watch(providerCapabilitiesListProvider);
    final caps = configProviderCandidates(CanvasNodeType.video, all);
    final inputs = ref.watch(nodeInputsProvider(widget.node));
    final providerId = inputs.providerId;
    final selected = inputs.caps;
    // 连线改变默认模型时，片长也要落在新模型的可选范围内。
    final durations = selected?.supportedDurations ?? const <int>[];
    final savedMs = ref.watch(inspectorPendingConfigProvider(widget.node.id).select(
      (patch) => patch['duration_ms'] ?? widget.node.durationMs,
    ));
    final savedSec = savedMs is int ? savedMs ~/ 1000 : null;
    final durationSec = durations.contains(savedSec) ? savedSec : durations.firstOrNull;
    final l = context.l10n;
    final submitState = ref.watch(
      inspectorSubmitControllerProvider(widget.node.id),
    );
    final busy =
        submitState is InspectorSubmitSubmitting ||
        submitState is InspectorSubmitRunning;
    // 预估费用：与提示词条同一个函数；本地还没落库的供应商 / 时长盖在 typeConfig 上，改了即变。
    // 本面板没有分辨率控件：720p 只在 type_config 里本来就存了时才出现，否则按 1080p。
    final NodeCostEstimate? cost = estimateNodeCost(
      node: widget.node,
      capabilities: all,
      pending: <String, Object?>{
        'prompt': prompt,
        'provider_id': providerId,
        if (durationSec != null) 'duration_ms': durationSec * 1000,
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InspectorGroup(
          title: l.inspectorGroupModel,
          children: [
            InspectorRow(
              label: l.inspectorProviderLabel,
              child: InspectorDropdown<String>(
                value: providerId,
                items: [
                  for (final c in caps)
                    DropdownMenuItem(
                      value: c.providerId,
                      child: Text(c.displayName ?? c.providerId),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (v) {
                        if (v == null) return;
                        final next = caps.firstWhere((c) => c.providerId == v);
                        final newDuration = next.supportedDurations.isNotEmpty
                            ? next.supportedDurations.first
                            : null;
                        // 换 provider 不动运镜（导演意图与 provider 无关，P3）。
                        _submitCtrl.saveConfig(<String, Object?>{
                          'provider_id': v,
                          if (newDuration != null)
                            'duration_ms': newDuration * 1000,
                        });
                        // 记住上次使用（fire-and-forget，服务内部吞盘错误）。
                        ref.read(preferencesServiceProvider).update(
                              (p) => p.copyWith(lastVideoProviderId: v),
                            );
                      },
              ),
            ),
            InspectorRow(
              label: l.inspectorVideoDurationLabel,
              child: InspectorDropdown<int>(
                value: durationSec,
                items: [
                  if (selected != null)
                    for (final d in selected.supportedDurations)
                      DropdownMenuItem(
                        value: d,
                        child: Text(l.inspectorVideoDurationOption(d)),
                      ),
                ],
                onChanged: busy
                    ? null
                    : (v) {
                        if (v == null) return;
                        _submitCtrl.saveConfig(<String, Object?>{
                          'duration_ms': v * 1000,
                        });
                      },
              ),
            ),
            if (cost != null)
              InspectorRow(
                label: l.inspectorEstimatedCostLabel,
                child: InspectorValue(
                  formatNodeCost(cost),
                  mono: true,
                  accent: true,
                ),
              ),
          ],
        ),
        // 入边（首/尾帧、参考图连线）：i2v 的首尾帧语义由此处 role 切换驱动，
        // GenerationController 按 role 分流到 firstFramePath/lastFramePath。
        InspectorGroup(
          title: l.inspectorGroupKeyframes,
          children: [
            if (widget.node.canvasId != null)
              NodeInputsSection(targetNode: widget.node),
            Padding(
              padding: const EdgeInsets.fromLTRB(InkSpacing.s12, InkSpacing.xs, InkSpacing.s12, 0),
              child: InspectorValue(l.inspectorVideoModeAuto),
            ),
          ],
        ),
        // 镜头运动（P3，稿的五行）：运镜方式 / 景别 / 机位角度 / 运镜幅度（滑杆）/ 焦段。
        // 全部是导演意图：落库 + 英文注入提示词（shot_language_prompt.dart）；provider 不支持
        // camera 能力位时 GenerationController 只注入不下发参数，这里不再按能力位隐藏。
        InspectorGroup(
          title: l.inspectorGroupCamera,
          children: [
            InspectorRow(
              label: l.inspectorVideoCameraLabel,
              child: InspectorDropdown<CameraMovement>(
                value: _camera,
                hint: l.inspectorShotLanguageUnset,
                items: [
                  for (final c in CameraMovement.values)
                    DropdownMenuItem(
                      value: c,
                      child: Text(cameraMovementLabel(context, c)),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (v) {
                        if (v == null) return;
                        setState(() => _camera = v);
                        _submitCtrl.saveConfig(<String, Object?>{
                          'camera': v.name,
                        });
                      },
              ),
            ),
            InspectorRow(
              label: l.inspectorShotSizeLabel,
              child: InspectorDropdown<ShotSize>(
                value: _lang.shotSize,
                hint: l.inspectorShotLanguageUnset,
                items: [
                  for (final s in ShotSize.values)
                    DropdownMenuItem(value: s, child: Text(shotSizeLabel(context, s))),
                ],
                onChanged: busy ? null : (v) => _saveLang(_lang.copyWith(shotSize: v)),
              ),
            ),
            InspectorRow(
              label: l.inspectorCameraAngleLabel,
              child: InspectorDropdown<CameraAngle>(
                value: _lang.cameraAngle,
                hint: l.inspectorShotLanguageUnset,
                items: [
                  for (final a in CameraAngle.values)
                    DropdownMenuItem(value: a, child: Text(cameraAngleLabel(context, a))),
                ],
                onChanged: busy ? null : (v) => _saveLang(_lang.copyWith(cameraAngle: v)),
              ),
            ),
            InspectorRow(
              label: l.inspectorMotionStrengthLabel,
              child: InspectorSlider(
                value: _lang.motionStrength,
                divisions: (1 / kMotionStrengthStep).round(),
                label: _lang.motionStrength == null
                    ? l.inspectorShotLanguageUnset
                    : motionStrengthLabel(_lang.motionStrength!),
                onChanged: busy
                    ? null
                    : (v) => _saveLang(_lang.copyWith(
                          motionStrength: (v / kMotionStrengthStep).round() * kMotionStrengthStep,
                        )),
              ),
            ),
            InspectorRow(
              label: l.inspectorFocalLengthLabel,
              child: InspectorDropdown<int>(
                value: _lang.focalLengthMm,
                hint: l.inspectorShotLanguageUnset,
                items: [
                  for (final mm in kFocalLengthsMm)
                    DropdownMenuItem(value: mm, child: Text(focalLengthLabel(context, mm))),
                ],
                onChanged: busy ? null : (v) => _saveLang(_lang.copyWith(focalLengthMm: v)),
              ),
            ),
          ],
        ),
        // CH-2：角色区（CH-1 视频注入的用户入口）。门控对齐注入门：
        // 仅 maxRefImages>0 挂载——与 image 侧「常挂+警示文案」有意不同，
        // 视频多数 provider 无 ref 能力,常挂=一屏死区。
        if (selected != null && selected.maxRefImages > 0)
          InspectorGroup(
            title: l.inspectorCharactersLabel,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: InkSpacing.s12),
                child: CharactersSection(
                  targetNode: widget.node,
                  requireImageToImageMode: false,
                ),
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.all(InkSpacing.s12),
          child: InspectorStatusBinding(
            node: widget.node,
            providerId: providerId,
            promptEmpty: prompt.trim().isEmpty,
            generateLabel: l.inspectorVideoGenerate,
            onSubmit: () => _submit(providerId, durationSec),
            costEstimate: cost,
          ),
        ),
      ],
    );
  }
}
