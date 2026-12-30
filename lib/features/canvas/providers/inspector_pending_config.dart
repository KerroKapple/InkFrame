// inspectorPendingConfigProvider — 某个配置节点「检查器本地已改、可能还没落盘」的 type_config 补丁（按 nodeId 分族）。
//
// 为什么要有它（W2 验收 #5）：检查器改服务商 / 画质 / 批量 / 时长走 InspectorSubmitController.saveConfig
// （立即写，排在同一条串行写链上；只有提示词 / 镜头备注 / 文本走防抖），写进库之前画布节点内存还是旧值；提示词条估价、节点卡的输入口判定读内存，就会和检查器对不上。把这份补丁做成
// 可监听的状态，读的一方并进「已存 typeConfig + 补丁」——与检查器同一份。
//
// 唯一写入者是同 nodeId 的 [InspectorSubmitController]：saveConfig / 防抖排队 / submit 的终稿发起时合进来
// （每键留最新值，与写入链同一条规则）。提示词条、节点卡只读，不反过来写。
//
// 落盘成功时不清：保存成功后控制器经 adoptSavedConfig 把这些键同步进画布节点内存，补丁里的值与内存相等，
// 并进去不改变任何结果。补丁的寿命跟着订阅者走：控制器在 build 里订阅，有挂起写入（防抖未发射 / 写失败等
// 重试）时自己 keepAlive，补丁跟着留下——那正是用户还想要、但库里可能还没有的值；图像 / 视频配置卡经
// nodeInputsProvider 也订阅它，卡片挂着时选中切走也不清。两边都不订了才回收。
//
// 所以补丁可能比一次检查器会话活得久。检查器之外改配置卡 type_config 的路径（「设为当前」只写
// pinned_result_id）不碰补丁里的键；以后要从别处改服务商等检查器也写的键，得同时改写这里的补丁，
// 否则补丁会盖住新值。

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/canvas_node.dart';

final inspectorPendingConfigProvider = AutoDisposeNotifierProviderFamily<
    InspectorPendingConfig, Map<String, Object?>, String>(
  InspectorPendingConfig.new,
  name: 'inspectorPendingConfigProvider',
);

/// 提示词条的本地编辑优先，清空也算编辑。
ProviderListenable<String> inspectorPromptProvider(CanvasNode node) =>
    inspectorPendingConfigProvider(node.id).select((patch) {
      if (!patch.containsKey('prompt')) return node.promptText ?? '';
      final prompt = patch['prompt'];
      return prompt is String ? prompt : '';
    });

class InspectorPendingConfig
    extends AutoDisposeFamilyNotifier<Map<String, Object?>, String> {
  @override
  Map<String, Object?> build(String configNodeId) => const <String, Object?>{};

  /// 按键合并（每键留最新值）。唯一调用方是同 nodeId 的 InspectorSubmitController。
  void merge(Map<String, Object?> patch) {
    if (patch.isEmpty) return;
    state = Map<String, Object?>.unmodifiable(<String, Object?>{...state, ...patch});
  }
}
