<div align="center">

<img src="docs/media/logo.png" alt="InkFrame logo" width="128">

# InkFrame

**English** | **[中文](./README.zh-CN.md)**

**Local-first AI filmmaking workstation — wire text, image, and video AI into one node canvas, on your own machine.**

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey.svg)]()
[![Flutter](https://img.shields.io/badge/Flutter-%E2%89%A5%203.41-blue.svg)](https://flutter.dev)
[![Status](https://img.shields.io/badge/status-alpha-orange.svg)](./ROADMAP.md)
[![Stars](https://img.shields.io/github/stars/KerroKapple/InkFrame?style=social)](https://github.com/KerroKapple/InkFrame/stargazers)

</div>

InkFrame is a desktop workstation for AI-driven filmmaking. A node-based canvas lets you chain
prompt → image → video through real providers — DashScope (Wanx), Kling, Gemini, and more (9
built-in) — while every project file and API key stays on **your disk**. No cloud account, no
upload, no SaaS lock-in. Start from a script: an AI director (Claude) breaks it into shots for
you to review, and the shot chain plays back as a sequence and exports to mp4.

<p align="center">
  <img src="docs/media/hero-canvas.png" alt="InkFrame node canvas — prompt, provider config and a generated cinematic still" width="100%">
</p>

<p align="center">
  <img src="docs/media/demo-generation.gif" alt="Generating an image on the canvas: submit, live queue progress, result lands on the node" width="70%">
</p>


## Why InkFrame

- **Local-first by design** — projects live in an embedded PostgreSQL on your machine; keys go to the OS Keychain / Credential Manager, never in a plaintext `.env`.
- **Node canvas** — compose shots visually: drop text / image / video nodes, wire them, and watch generation flow through the graph with live job progress. Style lanes, marquee selection, undo / redo, right-click and Tab menus, and a ⌘K command palette keep large boards manageable.
- **Script to sequence** — paste a script and split it into a shot chain (rule-based or with the AI director); shots carry shot size, camera angle, camera move and duration. Play the whole chain in the sequence view and export it to mp4 via ffmpeg.
- **AI director (Claude)** — Claude proposes the shot breakdown; nothing reaches the canvas until you edit and confirm it. Every model request and human decision is recorded in an append-only event log, with token usage and cost shown per session.
- **Consistent characters** — save characters with reference images and attach them to shots; a local reference library (poses / portraits / costumes) drops in as a reference with one click. Batch variants, take history and per-node cost estimates are built in.
- **Multi-provider** — mix and match image/video models from different vendors in one project. Adding a new one is a single file (see [`docs/PROVIDER-API.md`](docs/PROVIDER-API.md)).
- **One codebase, two desktops** — macOS + Windows from a single Dart/Flutter source, frameless neutral-gray desktop UI with a single amber accent.
- **Offline development mode** — built-in fake providers run the full app and the canvas without consuming any API quota.

## How it works

```mermaid
flowchart LR
    S["Script"] --> AI["AI director<br/>(Claude)"]
    AI -->|"you confirm"| A
    A["Shot / Prompt node"] --> B["Image node<br/>(Wanx · Gemini)"]
    B --> C["Video node<br/>(Kling · Wanx i2v)"]
    C --> D["Sequence / mp4 export"]
    subgraph Local["Your machine"]
      DB[("Embedded<br/>PostgreSQL")]
      KEY["OS Keychain"]
    end
    B -.persist.-> DB
    C -.persist.-> DB
    B -.auth.-> KEY
    C -.auth.-> KEY
```

Build a shot graph on the canvas and trigger generation; InkFrame dispatches the jobs to your configured
providers and persists results and project state locally.

## Providers

| Provider | Type | Status |
|----------|------|--------|
| Wanx (DashScope) | image · i2v · r2v · t2v | Implemented |
| Kling V3 / V3 Omni | video | Implemented |
| Gemini Image | image | Implemented |
| OpenAI GPT-Image (`gpt-image-2`) | image | Implemented |
| Stability Stable Image Core | image | Implemented |
| OpenAI-compatible custom endpoint (`custom_providers.json`) | image | Implemented |
| Claude (Anthropic) | LLM — AI director (script → shots) | Implemented |
| Stable Diffusion (local ComfyUI) | image | Help wanted |
| OpenAI DALL·E 3 (dedicated integration) | image | Help wanted |
| Runway Gen-3 / Gen-4 | video | Help wanted |
| Midjourney · Pika · Luma | image/video | Help wanted |

New provider integrations are the most accessible way to contribute. See [`docs/PROVIDER-API.md`](docs/PROVIDER-API.md) and the [Help Wanted](./ROADMAP.md#-help-wanted) list.

## Get started

Requirements: Flutter ≥ 3.41, Dart ≥ 3.11, PostgreSQL 17 binaries on disk. macOS also needs Xcode 16 + CocoaPods.

```bash
git clone https://github.com/KerroKapple/InkFrame.git
cd InkFrame
flutter pub get

# Run with fake providers (no API keys required)
INKFRAME_PG_BIN=/opt/homebrew/opt/postgresql@17/bin \
INKFRAME_FAKE_PROVIDERS=1 \
flutter run -d macos
```

For real generation, unset `INKFRAME_FAKE_PROVIDERS` and configure keys under **Settings → API keys** (the Claude key there enables the AI director). Keys are stored in Keychain / Credential Manager.

```bash
flutter analyze              # 0 warnings (CI uses --fatal-infos)
flutter test                 # full suite
flutter test --tags pg       # real-PG integration tests (need TEST_PG_URL; auto-skipped otherwise)
```

Environment variables, key storage, and data-directory layout: see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Tech stack

Flutter (desktop) · Riverpod (state + DI) · Freezed (immutable models) · embedded PostgreSQL via `postgres` · `dio` (provider HTTP, Claude Messages API streaming) · `flutter_secure_storage` (keys) · `media_kit` (video playback + frame extraction) · `window_manager` (frameless chrome).

## Status

**Alpha**. Latest release `v0.1.0-alpha.11`; `main` is well ahead of it. Single Dart codebase
shipping on macOS + Windows. M1 ("usable") and M2 ("what creators need" — character consistency,
batch variants, prompt presets, cost estimation) are complete. Since alpha.11 `main` has gained a
redesigned workspace (persistent tabs, canvas left rail, floating toolbar, notifications,
first-run onboarding), script-to-shot import with shot language, the sequence view and delivery
panel, canvas editing (undo / redo, marquee select, style lanes, media import), the local
reference library, and the first slice of the AI director (Claude script → shots). Next up: AI
prompt writing and review for each shot. Remaining beta gaps are tracked in
[docs/BOARD.md](docs/BOARD.md). See [ROADMAP.md](ROADMAP.md) for what's shipped and what's next.

## Project layout

```
InkFrame/
├── lib/                # App source (Dart)
│   ├── core/           #   Shared abstractions: interfaces, models, errors, DI wiring
│   ├── features/       #   Feature slices: canvas, storyboard, AI director, export, gallery, settings, studio…
│   ├── providers/      #   AI provider adapters (Gemini, OpenAI, Kling, Wanx, Stability…)
│   ├── services/       #   App-level services: job queue, backup/restore, ffmpeg export, updates, Claude client (anthropic/)
│   ├── storage/        #   Embedded PostgreSQL: lifecycle, repositories, forward migrations
│   ├── theme/          #   Design tokens + reusable Ink* components
│   └── l10n/           #   ARB strings (en / zh) + generated localizations
├── test/               # Tests mirroring lib/, plus quality/ (architecture guard tests) and _harness/
├── docs/               # Documentation
│   ├── adr/            #   Architecture Decision Records
│   ├── specs/          #   PRD and feature specs
│   ├── design/         #   Design notes and visual references
│   ├── research/       #   Market / model / release-engineering research
│   └── internal/       #   Maintainer notes: audits, tech debt, regression checklists
├── scripts/            # Tooling: git hooks, PG binary fetch, release, smoke, coverage
├── assets/             # Bundled fonts, license texts, sample media
├── macos/ · windows/   # Platform runners (Flutter desktop)
└── .github/            # CI, release, smoke, secret-scan workflows
```

## Documentation

- [ROADMAP.md](ROADMAP.md) — what's shipped, what's next
- [CONTRIBUTING.md](CONTRIBUTING.md) — workflow, hooks, commit rules
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — DI, layers, error model, degradation
- [docs/PROVIDER-API.md](docs/PROVIDER-API.md) — adding a provider
- [docs/DATABASE.md](docs/DATABASE.md) — schema and migrations
- [docs/TESTING.md](docs/TESTING.md) — TDD layering and mocks
- [SECURITY.md](SECURITY.md) — reporting and key handling

## Contributing

Maintainer-welcomed directions live in [ROADMAP.md](ROADMAP.md#-help-wanted) — providers, canvas UX,
i18n, and test infra. Please open an issue or post in [Discussions](https://github.com/KerroKapple/InkFrame/discussions)
to align on scope **before** submitting a large PR. New contributors can start with issues labelled
[`good first issue`](https://github.com/KerroKapple/InkFrame/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22).

## Reporting bugs

Open a [GitHub issue](https://github.com/KerroKapple/InkFrame/issues) or start a [Discussion](https://github.com/KerroKapple/InkFrame/discussions).

## License

[MIT](./LICENSE)
