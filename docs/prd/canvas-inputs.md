# PRD · 画布输入：连线跟随当前 take（B′）

- **状态**：已实现（#324、#338、#341、#343、#344、#345，2026-12-25 收口；2026-12-30 落地三项产品决定：删视频来源保留连线、目标卡上标「此模型不使用」、中文输入口用词）。take 号改为生成时固定已定、待实现（§3）。各节末尾的「状态」写实现位置、已知偏差和待定项
- **决策记录**：[ADR-0016](../adr/0016-data-edges-follow-current-take.md)
- **来源**：2026-11-20 工程审计 G1 / G2 / TOPO-2（`docs/review/2026-11-20-engineering-audit.md`）；TC-Q1 在 2026-11-21 改选 B′
- **取代**：`.worktrees/handoff/briefs/tc-take-edge-follow.md` 的方案 A（任务成功后改写连线）。该派工单按它自己第 6 行的说明作废，改成本文的「生成时解析」

> 这是按模块拆分的活 PRD 的第一篇（索引见 [README](README.md)）。每个功能固定写四节：行为 / 错误态 / 验收标准 / 状态。
> 验收标准带 ID（`IN-…`），对应测试的名字里要写上这个 ID。

## 术语

| 词 | 含义 |
|---|---|
| 配置节点 | 图像 / 视频 / 镜头配置卡，role = config，自身不带产物 |
| take | 配置节点名下的一个产物（role = result 的节点），名下有 N 个就是 take 1…N |
| 当前 take | `固定的 ?? 最新的`：`type_config.pinned_result_id` 指向的产物还在世就用它，否则用名下 `created_at` 最新、且有图或视频的那个。唯一判据是 `lib/core/graph/input_resolver.dart` 的 `currentTakeFor`（画布侧 `node_artifacts.dart` 的 `currentResultFor` 委托给它） |
| 输入口 | 目标节点接收上游图的位置，就是数据边的 role：`reference` 参考图 / `first_frame` 首帧 / `last_frame` 尾帧 |
| 解析 | 把一条数据边换成这一次生成实际要用的一张图 |

## 1. 连线接在哪

### 行为

1. 数据边的两端是节点，不是某一个具体的 take：`source_node_id` 存上游节点 id，`role` 存输入口。线上不存 take id。
2. 上游是**配置节点**时，这条线的意思是「跟随它的当前 take」。
3. 上游是**产物节点**（某个具体 take）时，这条线的意思是「钉住这一个 take」。从历史里挑一张旧图来用，或者拿自己的产物做图生图，都走这一种。
4. 「设为当前」只改配置节点自己的 `pinned_result_id`，不改任何连线（与 #324 `SetCurrentTakeCommand` 一致：命令不碰边）。
5. 新出一个 take、删掉一个 take、撤销删除：都不改连线。当前 take 会按判据自然变化。删掉的卡（图片或视频，配置或产物）如果还被别的卡当输入用着，它连出去的数据边保留，那一行标「来源已删除」并拦住生成（图片 #345，视频 2026-12-30）；文本卡连出去的线照旧随它删除。删掉的卡自己的叙事边和入边随它一起软删，撤销时原样复原。

### 错误态

- 无。连线本身总是合法存储的；能不能用，到生成时再判（见第 2 节）。

### 验收标准

- **IN-1.1** Given 图像配置 A 有 take 1、take 2，A → 视频配置 V 连了一条 `first_frame`；When 对 A 执行「设为当前 · take 1」；Then `edges` 表里没有任何行变化，A 的 `pinned_result_id` = take 1。
- **IN-1.2** Given 同上；When A 又生成出 take 3（未固定）；Then `edges` 表没有任何行变化。
- **IN-1.3** Given A → V 的连线；When 删除 take 2 再撤销；Then `edges` 表没有任何行变化。
- **IN-1.4** Given 视频配置 B（或它的视频产物）→ V `first_frame`；When 删除 B；Then 连线保留，V 的输入行写「来源已删除」，各生成入口都拦住、不建 job（不会悄悄按文生视频提交）；撤销删除后回到删除前（「上游是视频」），重做再保留。

### 状态

- 已实现。边只存两端节点 id 和输入口（`edges` 表）；「设为当前」只写 `pinned_result_id`（`current_take_controller.dart`）；生成路径不写边。
- 测试：IN-1.1 在 `current_take_controller_test.dart`，IN-1.2 在 `generation_controller_test.dart`（经真实的 `JobMediaPersister` 落盘），IN-1.3 在 `generation_controller_video_test.dart`；IN-1.4 在 `node_soft_delete_test.dart`、`canvas_nodes_controller_test.dart`、`canvas_lanes_controller_test.dart`、`generation_controller_video_test.dart`、`node_inputs_section_test.dart`。
- 删视频来源（2026-12-30 产品决定）：视频配置 / 视频产物与图片来源一样，保留连出去的数据边（`node_soft_delete.dart` 的保留判据），下游标「来源已删除」并拦住。撤销回到删除前的状态：视频本来就解析不出图，所以回来后那一行仍写「上游是视频」、仍然拦着。文本卡连出去的线照旧随它删除。
- **待定**：来源删掉后，再接一张新图到同一个首帧 / 尾帧口，新线会接上，但那条「来源已删除」的线还在、照样拦着，要再手动移除（图片来源同样如此）。要不要让新接的线自动替掉它，等产品拍板。

## 2. 生成时解析

### 行为

1. 点「生成」时，对目标节点的每一条数据入边各解析一次：
   - 上游是配置节点：取 `currentTakeFor` 的结果；看是图还是视频由输入口决定，三个口都要图。
   - 上游是产物节点：取它自己此刻的 `image_url`。
   - 上游是文本节点：不出图，照旧把正文并进提示词，不在本篇范围内。
2. 只在点「生成」的那一刻解析，提交之后上游再出新 take，不影响已经提交的这一次。
3. 解析在一个函数里完成（`InputResolver`，放在 `lib/core/graph/`，纯 Dart）。生成侧（`GenerationController` 经 `generation_inputs.dart` 取参考图 / 首帧 / 尾帧、写快照）、检查器输入行、参考图计数、角色区配额、存为角色，都只读它的结果，不再各自去读源节点的 `type_config.image_url`。

### 错误态

| 情况 | 处理 |
|---|---|
| 首帧 / 尾帧解析不出图（上游配置还没有任何成片；上游是视频；钉住的那个 take 已删） | **阻断生成**。原因写在那一条输入行上。每个生成入口都拦：检查器和提示词条的「生成」按钮、节点右键「生成」、批量「重跑」置灰，快捷键 ⌘↵ / Ctrl+↵ 不提交并出一张说明卡。按钮提示和说明卡按原因写（上游还没有成片 / 上游是视频 / 来源已删除），与输入行一致。不许悄悄退化成文生视频 |
| 参考图解析不出图 | **也阻断**，与首帧同样处理。理由：用户特意连了参考，跳过它出来的结果和意图不符，而且照样收费 |
| 解析时上游节点读库失败 | 阻断，出错误卡（InkError 文案），记 warn，日志带 `config_node_id`、`source_node_ids`（目标的数据入边来源；入边本身读失败时为空）和 `reason`（错误码）。界面闸门放行、到生成侧才读失败的（比如画布还没加载完），检查器和提示词条在行内失败态之外同样弹这张卡 |
| 模型不支持某个输入口（如不支持尾帧） | 不阻断（2026-12-30 产品决定维持）：首帧 / 尾帧口按模型能力过滤、不让选，参考口总可选；已有的线在目标卡状态行（不选中卡片也看得见，IN-2.11）、检查器输入行和提示词条都标「此模型不使用」 |
| 同一个口连了两条线（两条首帧或两条尾帧） | 现状：按入边顺序只用第一条，第二条记 warn，不阻断；检查器里两行照常显示，没有提示 |

以上任何一种阻断都发生在提交之前：不建 job、不建产物占位、不扣费。

### 验收标准

- **IN-2.1** Given 图像配置 A 有 take 1、take 2（未固定），A → 视频配置 V `first_frame`；When 生成 V；Then 发给服务商的首帧是 take 2 的图，请求模式是图生视频。（这条就是审计 TOPO-2 的回归测试：拿掉解析器要变红。）
- **IN-2.2** Given 同上，A 固定在 take 1；When 生成 V；Then 首帧是 take 1。
- **IN-2.3** Given A 还没有任何 take，A → V `first_frame`；When 点生成；Then 不建 job，生成按钮置灰，输入行写「上游还没有成片」。
- **IN-2.4** Given A → 图像配置 B 连了 `reference`，A 没有 take；When 生成 B；Then 同 IN-2.3，被阻断。
- **IN-2.5** Given 产物节点 R（A 的 take 1）→ V `first_frame`，A 后来出了 take 2；When 生成 V；Then 首帧仍是 take 1（钉住语义）。
- **IN-2.6** Given V 提交后、服务商返回前，A 出了新 take；Then 这一次生成用的仍是提交时解析出的那张。
- **IN-2.7** 检查器参考图计数「N / max」只数解析得出图的线，与角色区配额提醒是同一个数（审计 TOPO-6）。
- **IN-2.8** Given A → V `first_frame`；When 读画布节点或入边失败时点生成，或闸门放行后生成侧读失败；Then 不建 job，出错误卡（InkError 文案），warn 带 `config_node_id`、`source_node_ids`、`reason`。
- **IN-2.9** Given V 选的模型不支持首帧，A → V `first_frame`；Then 那一行标「此模型不使用」，生成不被这条线拦住。
- **IN-2.11** Given V 选的模型只能文生视频（如 wanx-t2v），A → V `first_frame`，画布上什么都没选；Then V 卡的状态行写「! 首帧 · 此模型不使用」（悬停看全文），不用打开检查器；V 换成用首帧的模型或移除这条线后标记消失；生成中 / 排队时状态行照常显示进度。
- **IN-2.10** Given A → V `first_frame`，A 是视频配置，或 V 连的产物已删；Then 生成按钮的提示和说明卡写「上游是视频…」或「来源已删除…」，与那一条输入行写的原因一致；生成侧拦下时弹的卡也一样。

### 状态

- 已实现。解析器 `lib/core/graph/input_resolver.dart`（纯 Dart）；生成侧 `lib/features/generation/services/generation_inputs.dart`；检查器实时结果 `lib/features/canvas/providers/node_inputs.dart`；闸门 `generate_gate.dart` / `generate_feedback.dart`。
- 源码级闸门 `test/quality/canvas_input_boundaries_test.dart`：`core/graph` 不引 Flutter；生成侧不绕开解析器去读上游的 `image_url`。
- 画布还没加载完时，实时闸门拿不到入边、不拦；由生成侧再解析一次兜底（不建 job、不扣费，但检查器会先把终稿写进库）。
- 视频卡选了只能文生视频的模型、又连着首帧（2026-12-30 产品决定）：维持不拦，条件是点生成之前就看得见：目标卡状态行标「! 首帧 · 此模型不使用」（IN-2.11，`node_card.dart` 状态行，数据与门禁同一个 `nodeInputsProvider`）。模型已不在（能力表查不到）时卡片不标这一句。
- **待定**：图像卡没存模型时，默认模型可能不收参考图，从「当参考图」新建的图像卡会一出现就带这个标记。要不要让图像卡的默认模型也优先挑用得上所连输入的（视频卡已经这样），等产品拍板。

## 3. 记录这一次用了哪张

### 行为

1. 每个产物的 `type_config.gen_inputs.sources` 里，每条输入记下：输入口、上游节点 id、解析出的产物节点 id、**当时那张图的项目相对路径**。
2. 要记路径而不只是产物 id，是因为产物节点并非不可变：批量「转正」会改写它的 `image_url`（`batch_results_controller.dart` promote）。只记 id 的话，过后就复原不出当时用的是哪张。
3. 老产物没有这些字段，照常显示，不补写（ADR-0007：type_config 是 JSONB，不需要迁移）。

### 验收标准

- **IN-3.1** Given IN-2.1 的场景；When 生成成功；Then V 的新产物 `gen_inputs.sources` 里有一条 `{role: first_frame, source_node_id: A, resolved_result_id: take2, resolved_path: <take 2 的相对路径>}`。
- **IN-3.2** 产物检查器的参数组里显示「首帧 · 来自 A · take 2」，点它定位到 take 2。

### 状态

- 已实现：快照 `gen_inputs_snapshot.dart` / `lib/core/models/gen_inputs.dart`，项目包导入时由 `import_remapper.dart` 重映射两个节点 id 和路径里的画布段；产物检查器来源行 `result_input_sources.dart`。
- take 号（2026-12-30 产品决定）：改为生成时固定、只增不改，删掉留空号，任何地方都显示存下来的号。现有数据没有存号，显示时按名下现存的 take 现算（前面的删掉、或早提交的晚完成，号都会变）。改动中等：一次数据迁移补号、提交时加锁分号、旧项目包导入时补号；细节确认后开工，在此之前仍按现算。
- 用词（2026-12-30 产品决定）：中文界面的输入口统一叫「首帧 / 尾帧 / 参考图」（IN-4.4）。

## 4. 提交前就能看到会用哪张

### 行为

1. 检查器「输入」区每一行显示**此刻解析出的**那张图的缩略图和 take 号（「A · take 2」；名下只有一个时写「成片」）。上游换了当前 take，缩略图立刻跟着变。
2. 解析不出图的行不显示缩略图，改写原因（与第 2 节错误态同一份文案）。
3. 画布上的连线外观不变。线不画到具体的 take 上，画在两张卡之间。
4. 钉住一个具体 take 的行（上游是产物节点）写「上游配置名 · take N」：产物自己没有名字，取它的配置卡；配置卡也没有名字时写节点类型名（「图像 · take 1」）。任何时候不显示节点 id。名字按引用名写，去掉「 · 类型」尾段，与历史页标题同一规则。
5. 目标模型不用的输入口，在目标卡状态行就标出来（IN-2.11），不用先选中卡片。
6. 输入口的叫法：中文统一「首帧 / 尾帧 / 参考图」，检查器、产物检查器、视频卡摘要、画廊和新建菜单同一组词。画布连线上的参考标签写「参考」：文本卡连过来的线也走参考口，写「参考图」不对。

### 验收标准

- **IN-4.1** Given A → V 首帧，A 当前是 take 2；Then V 的检查器输入行显示 take 2 的缩略图和「take 2」。When 对 A「设为当前 · take 1」；Then 那一行当场变成 take 1，不用重新打开检查器。
- **IN-4.2** Given A 没有 take；Then 那一行显示「上游还没有成片」，没有缩略图。
- **IN-4.4** 中文界面的三个输入口叫「首帧 / 尾帧 / 参考图」，新建菜单的「当首帧 / 当尾帧 / 当参考图」与检查器同一组词；中文文案里不再出现「起始帧 / 结束帧 / 参考帧」。
- **IN-4.3** Given 产物节点 R（A 的 take 1，R 没有名字）→ V `first_frame`；Then 那一行写「A · take 1」；A 也没有名字时写「图像 · take 1」；任何时候不显示节点 id。

### 状态

- 已实现：`node_inputs_section.dart`；名字规则在 `lib/features/canvas/util/input_source_name.dart`，与产物检查器来源行共用。
- 用词守卫 `test/l10n/input_slot_wording_test.dart`（IN-4.4）；卡片上的「此模型不使用」在 `node_card.dart` 状态行（IN-2.11）。
- 钉住和跟随在行上写法相同（都是「A · take N」）。ADR-0016 后果第 3 条要求界面讲清楚两者的区别，还没做。

## 5. 不在本篇范围

- 批量运行时把缺图的上游一起生成（「跑这个 + 缺的上游」）：另见 batch-run-planner。本篇只负责「解析不出来就明确拒绝」。
- 过期标记（上游换了 take 后，下游产物显示「输入已变」）：要靠第 3 节记的数据，单独立项。
- 端口注册表和统一连接规则表（审计 G3，图层阶段 1）。本篇的 `InputResolver` 就是阶段 0，要放在以后那个图层模块里，不要写进 widget 或 controller。

## 6. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-11-21 | 初稿：TC-Q1 定 B′，写下行为、错误态、验收标准 |
| 2026-12-30 | 三项产品决定落地：删视频来源保留连线（IN-1.4）、目标卡标「此模型不使用」（IN-2.11）、中文输入口统一「首帧 / 尾帧 / 参考图」（IN-4.4）；take 号改为生成时固定（已定、待实现）；新记两个待定项（新接的线替掉「来源已删除」的线、图像卡默认模型） |
| 2026-12-25 | 实现收口：状态改为已实现；补 IN-2.8 / IN-2.9 / IN-2.10 / IN-4.3；错误态表写清各生成入口、日志字段、同一个口连两条线；当前 take 判据改指 `core/graph`；各节补「状态」和待定项 |
