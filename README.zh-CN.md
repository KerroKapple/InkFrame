<div align="center">

<img src="docs/media/logo.png" alt="InkFrame logo" width="128">

# InkFrame

**[English](./README.md)** | **中文**

**本地优先的 AI 影视创作工作站 —— 在你自己的机器上，用一张节点画布串起文本、图片、视频 AI。**

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey.svg)]()
[![Flutter](https://img.shields.io/badge/Flutter-%E2%89%A5%203.41-blue.svg)](https://flutter.dev)
[![Status](https://img.shields.io/badge/status-alpha-orange.svg)](./ROADMAP.md)
[![Stars](https://img.shields.io/github/stars/KerroKapple/InkFrame?style=social)](https://github.com/KerroKapple/InkFrame/stargazers)

</div>

InkFrame 是一个面向 AI 影视创作的桌面工作站。节点画布让你把 prompt → 图片 → 视频串成一条链，
接到真实的 provider —— DashScope（Wanx）、Kling、Gemini 等 9 款内置 —— 而每一个工程文件和 API Key
都留在**你自己的磁盘**上。无需云账号，不上传，不绑定 SaaS。也可以从剧本开始：AI 导演（Claude）
把剧本拆成镜头交你审，镜头链能按序列连播，并导出为 mp4。

<p align="center">
  <img src="docs/media/hero-canvas.png" alt="InkFrame 节点画布——prompt、provider 配置与真实生成的电影感画面" width="100%">
</p>

<p align="center">
  <img src="docs/media/demo-generation.gif" alt="画布上生成图像：提交、队列实时进度、结果落到节点" width="70%">
</p>


## 为什么是 InkFrame

- **本地优先** —— 工程数据存在本机的嵌入式 PostgreSQL；Key 落到系统 Keychain / 凭据管理器，不以明文 `.env` 存储。
- **节点画布** —— 可视化编排镜头：拖入文本 / 图片 / 视频节点，连线后，生成任务沿图依次执行并实时显示进度。风格泳道、框选、撤销 / 重做、右键与 Tab 菜单、⌘K 命令面板，大画布也好管理。
- **从剧本到序列** —— 粘贴剧本即可拆成镜头链（按规则拆，或交给 AI 导演拆），每镜带景别、机位角度、运镜和时长；整条链可在序列视图里从头连播，并经 ffmpeg 导出为 mp4。
- **AI 导演（Claude）** —— Claude 给出拆镜方案，你改过、确认后才写进画布。每一次模型请求和人工决定都记进只追加的事件日志，每个会话的 token 用量与费用可查。
- **角色一致性** —— 角色带参考图存进角色库、挂到镜头上；本机参考库（姿势 / 人像 / 服装）一键当参考。批量变体、take 历史、按节点预估费用都已内置。
- **多 Provider** —— 在同一个工程里混搭不同厂商的图像/视频模型。新增一个 provider 只需写一个文件（见 [`docs/PROVIDER-API.md`](docs/PROVIDER-API.md)）。
- **一份代码，两个桌面** —— 单份 Dart/Flutter 源码同时支持 macOS 与 Windows，无边框中性灰桌面 UI，单一琥珀强调色。
- **离线开发模式** —— 内置 fake provider，无需消耗 API 配额即可运行完整应用并调试画布。

## 工作原理

```mermaid
flowchart LR
    S["剧本"] --> AI["AI 导演<br/>(Claude)"]
    AI -->|"你确认"| A
    A["镜头 / Prompt 节点"] --> B["图片节点<br/>(Wanx · Gemini)"]
    B --> C["视频节点<br/>(Kling · Wanx i2v)"]
    C --> D["序列 / 导出 mp4"]
    subgraph Local["你的机器"]
      DB[("嵌入式<br/>PostgreSQL")]
      KEY["系统 Keychain"]
    end
    B -.持久化.-> DB
    C -.持久化.-> DB
    B -.鉴权.-> KEY
    C -.鉴权.-> KEY
```

在画布上构建镜头图并触发生成后，InkFrame 会将任务提交至已配置的 provider，
并将结果与工程状态持久化在本地。

## Provider

| Provider | 类型 | 状态 |
|----------|------|------|
| Wanx (DashScope) | image · i2v · r2v · t2v | 已实现 |
| Kling V3 / V3 Omni | video | 已实现 |
| Gemini Image | image | 已实现 |
| OpenAI GPT-Image（`gpt-image-2`） | image | 已实现 |
| Stability Stable Image Core | image | 已实现 |
| OpenAI 兼容自定义端点（`custom_providers.json`） | image | 已实现 |
| Claude（Anthropic） | LLM —— AI 导演（剧本 → 镜头） | 已实现 |
| Stable Diffusion (本地 ComfyUI) | image | Help wanted |
| OpenAI DALL·E 3（专用接入） | image | Help wanted |
| Runway Gen-3 / Gen-4 | video | Help wanted |
| Midjourney · Pika · Luma | image/video | Help wanted |

接入新的 provider 是门槛最低的贡献方式，详见 [`docs/PROVIDER-API.md`](docs/PROVIDER-API.md) 和 [Help Wanted](./ROADMAP.md#-help-wanted) 列表。

## 快速开始

依赖：Flutter ≥ 3.41、Dart ≥ 3.11、本地 PostgreSQL 17 二进制。macOS 还需要 Xcode 16 + CocoaPods。

```bash
git clone https://github.com/KerroKapple/InkFrame.git
cd InkFrame
flutter pub get

# 使用 fake provider 运行，无需 API Key
INKFRAME_PG_BIN=/opt/homebrew/opt/postgresql@17/bin \
INKFRAME_FAKE_PROVIDERS=1 \
flutter run -d macos
```

接入真实服务时，移除 `INKFRAME_FAKE_PROVIDERS`，并在 **设置 → API 密钥** 中配置 Key（填了 Claude Key 才能用 AI 导演）。Key 存储于 Keychain / 凭据管理器。

```bash
flutter analyze              # 0 warning（CI 使用 --fatal-infos）
flutter test                 # 全量测试
flutter test --tags pg       # 真 PG 集成测试（需 TEST_PG_URL，未设自动跳过）
```

环境变量、密钥后端、数据目录布局见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

## 技术栈

Flutter（桌面）· Riverpod（状态 + DI）· Freezed（不可变模型）· 嵌入式 PostgreSQL（`postgres`）· `dio`（provider HTTP、Claude Messages API 流式）· `flutter_secure_storage`（密钥）· `media_kit`（视频播放 + 首帧抽帧）· `window_manager`（无边框窗口）。

## 状态

**Alpha**。最新发布版 `v0.1.0-alpha.11`，`main` 已领先它很多。单份 Dart 代码同时发布 macOS 与
Windows。M1（可用）与 M2（创作者核心需求：角色一致性、批量变体、预设库、成本估算）已完成。
alpha.11 之后 `main` 新增：重做的工作区（常驻标签、画布左栏、浮动工具条、通知、首启向导）、
带镜头语言的剧本拆镜导入、序列视图与交付面板、画布编辑（撤销 / 重做、框选、风格泳道、媒体导入）、
本机参考库，以及 AI 导演首切片（Claude 剧本 → 镜头）。下一步是逐镜的 AI 写提示词与审片。剩余 beta 缺口见
[docs/BOARD.md](docs/BOARD.md)；已发布与待办见 [ROADMAP.md](ROADMAP.md)。

## 目录速览

```
InkFrame/
├── lib/                # 应用源码（Dart）
│   ├── core/           #   共享抽象：接口、模型、错误体系、依赖注入接线
│   ├── features/       #   功能切片：画布、分镜、AI 导演、导出、素材库、设置、工作台……
│   ├── providers/      #   AI 服务适配器（Gemini、OpenAI、可灵、通义万相、Stability……）
│   ├── services/       #   应用级服务：任务队列、备份还原、ffmpeg 导出、更新检查、Claude 客户端（anthropic/）
│   ├── storage/        #   嵌入式 PostgreSQL：生命周期、仓储、前向迁移
│   ├── theme/          #   设计令牌 + 可复用 Ink* 组件
│   └── l10n/           #   ARB 文案（中 / 英）+ 生成的本地化代码
├── test/               # 测试，结构对应 lib/；另有 quality/（架构守护测试）和 _harness/
├── docs/               # 文档
│   ├── adr/            #   架构决策记录
│   ├── specs/          #   PRD 与功能规格
│   ├── design/         #   设计笔记与视觉参考
│   ├── research/       #   市场 / 模型 / 发布工程调研
│   └── internal/       #   维护者笔记：审计、技术债、回归清单
├── scripts/            # 工具脚本：git hooks、PG 二进制拉取、发布、烟测、覆盖率
├── assets/             # 内置字体、许可证文本、示例素材
├── macos/ · windows/   # 平台工程（Flutter 桌面）
└── .github/            # CI、发布、烟测、密钥扫描工作流
```

## 文档

- [ROADMAP.md](ROADMAP.md) — 已发布与待办
- [CONTRIBUTING.md](CONTRIBUTING.md) — 流程、hook、commit 规范
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — DI、分层、错误模型、降级
- [docs/PROVIDER-API.md](docs/PROVIDER-API.md) — 接入新 Provider
- [docs/DATABASE.md](docs/DATABASE.md) — schema 与迁移
- [docs/TESTING.md](docs/TESTING.md) — TDD 分层与 mock
- [SECURITY.md](SECURITY.md) — 漏洞报告与密钥处理

## 参与贡献

维护者欢迎的方向见 [ROADMAP.md](ROADMAP.md#-help-wanted) —— provider、画布 UX、i18n、测试基建。
提交较大的 PR **之前**，请先开 issue 或在 [Discussions](https://github.com/KerroKapple/InkFrame/discussions)
对齐范围。首次贡献可从带有
[`good first issue`](https://github.com/KerroKapple/InkFrame/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22) 标签的 issue 入手。

## Bug 反馈

请提交 [GitHub issue](https://github.com/KerroKapple/InkFrame/issues) 或发起 [Discussion](https://github.com/KerroKapple/InkFrame/discussions)。

## License

[MIT](./LICENSE)
