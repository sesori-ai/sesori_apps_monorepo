<p align="center">
  <a href="https://sesori.com" target="_blank" rel="noopener">
    <strong>Sesori</strong>
  </a>
</p>

<h1 align="center">A team of AI agents on your computer, run through one chat.</h1>

<p align="center">
  Tell Sesori what you need. It sets up agents, keeps their work moving and brings you only what needs you.<br/>
  It runs on <a href="https://claude.com" target="_blank" rel="noopener">Claude Code</a>, <a href="https://github.com/openai/codex" target="_blank" rel="noopener">Codex</a>, <a href="https://opencode.ai" target="_blank" rel="noopener">OpenCode</a> and <a href="#supported-ai-assistants">more</a>, on your own computer. Use it from desktop, iPhone and Android.
</p>

<p align="center">
  <img src=".github/assets/banner.png" width="800" alt="Sesori banner" />
</p>

<p align="center">
  <a href="https://apps.apple.com/app/sesori/id6760642500">
    <img src="https://img.shields.io/badge/Download-App%20Store-0D96F6?style=for-the-badge&logo=apple&logoColor=white" alt="Download on the App Store" />
  </a>
  <a href="https://play.google.com/store/apps/details?id=com.sesori.app">
    <img src="https://img.shields.io/badge/Install-Google%20Play-414141?style=for-the-badge&logo=google-play&logoColor=white" alt="Get it on Google Play" />
  </a>
  <a href="https://github.com/sesori-ai/sesori_apps_monorepo/releases">
    <img src="https://img.shields.io/github/v/release/sesori-ai/sesori_apps_monorepo?style=for-the-badge" alt="GitHub release" />
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-FSL--1.1--ALv2-blue?style=for-the-badge" alt="License" />
  </a>
</p>

<p align="center">
  <a href="https://discord.gg/5KBC8dV9uR">
    <img src="https://img.shields.io/badge/Discord-Join-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Join Discord" />
  </a>
  <a href="https://x.com/sesori_ai">
    <img src="https://img.shields.io/badge/Follow-%40sesori__ai-000000?style=for-the-badge&logo=x&logoColor=white" alt="Follow on X" />
  </a>
</p>

<p align="center">
  <a href="#install">Get started</a> ·
  <a href="https://docs.sesori.com" target="_blank" rel="noopener">Docs</a> ·
  <a href="docs/HOW_IT_WORKS.md">How it works</a> ·
  <a href="docs/ARCHITECTURE.md">Architecture</a> ·
  <a href="docs/SECURITY.md">Security</a> ·
  <a href="docs/CONTRIBUTING.md">Contribute</a>
</p>

---

<a id="install"></a>

## Install in 3 steps

> [!NOTE]
> The 2.0 phone apps follow in the next few days. Until then, set up Sesori in Sesori Desktop. Your 1.16 phone app keeps working, but shows the old screens. On Windows and servers, the new chat starts with the phone update.
>
> Sesori Desktop 2.0 for Linux follows soon. Until then, it shows the old screens.

### 1. Install Sesori on your computer

**macOS and Linux:** download [Sesori Desktop](https://sesori.com/desktop/), open it and sign in.

**Windows, servers and headless VMs:** install the Bridge CLI, then run `sesori-bridge` and sign in.

```powershell
# Windows (PowerShell)
irm https://sesori.com/install.ps1 | iex
```

```bash
# macOS / Linux
curl -fsSL https://sesori.com/install.sh | bash
```

Prefer npm or bun? `npx @sesori/bridge` or `bunx @sesori/bridge` installs the same managed runtime.

### 2. Get the phone app

<a href="https://apps.apple.com/app/sesori/id6760642500">
  <img src="https://img.shields.io/badge/App_Store-0D96F6?style=for-the-badge&logo=apple&logoColor=white" alt="Download on the App Store" />
</a>
<a href="https://play.google.com/store/apps/details?id=com.sesori.app">
  <img src="https://img.shields.io/badge/Google_Play-414141?style=for-the-badge&logo=google-play&logoColor=white" alt="Get it on Google Play" />
</a>

Requires iOS 15 or later, or Android 7.0 or later. Sign in with the **same account**. The phone and the computer find each other over the encrypted relay, even on different networks.

### 3. Pick the AI tool Sesori runs on

Sesori shows the AI tools it found on your computer. Pick one, or let Sesori install Claude Code or Codex and sign in on the same page. Your first chat then opens by itself.

You need a plan or account for the tool you pick; OpenCode has free models. Sesori itself is free.

> **Full walkthrough:** the first setup, Windows and servers, updates, and troubleshooting are in [docs/GETTING_STARTED.md](docs/GETTING_STARTED.md).

---

## What you can do

| Feature | What it means |
|---|---|
| **One chat** | Ask Sesori by text or voice. It creates agents and gives them the work. |
| **Agents** | Each has its own name, work list, instructions and skills. Stop, pause or resume any of them. |
| **One Inbox** | Question pages and To-dos in one list, sorted by priority. Answer from your phone or computer. |
| **Duties and Calendar** | Recurring work runs on a schedule, or when a check spots something new. |
| **Check-ins** | Sesori keeps work moving on its own, within a daily limit you set. |
| **Pull requests** | Agents watch their pull requests and handle reviews and failing checks. |
| **Any AI tool** | Give each agent a different one, and switch without losing its work list, duties or skills. |
| **Profiles** | Separate Sesoris on one computer, each with its own agents and Inbox. |
| **End-to-end encrypted** | The relay between your phone and your computer can't read your messages. |


---

## How it works

Sesori and its agents run on your computer, on the AI tools you choose. The Bridge connects them to your phone. The Bridge and your phone both connect to a relay server over WebSocket. The relay routes encrypted traffic between them — it never sees your application data.

```mermaid
graph LR
  OC["Sesori and its agents<br/>on your AI tools"] -- "Local transport" --> B["Bridge<br/>your computer"]
  B -- "WSS · E2E encrypted" --> R["Relay Server<br/>cloud router"]
  R -- "WSS · E2E encrypted" --> M["Sesori App<br/>your phone"]
```

Your laptop and phone perform an ephemeral X25519 key exchange, then encrypt every message with XChaCha20-Poly1305. The relay only routes opaque binary frames.

> **Dive deeper:** [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md)

---

## Why you can trust it

- **End-to-end encryption.** All application data between your phone and laptop is encrypted with XChaCha20-Poly1305.
- **Ephemeral key exchange.** Each connection uses a fresh X25519 Diffie-Hellman keypair; the relay never holds the room key.
- **Local-first.** Your files stay on your computer, and Sesori doesn't collect or store your session histories. The AI providers you choose process what your agents send them. Notification previews pass through our push service and Apple or Google; see [docs/SECURITY.md](docs/SECURITY.md) for details.
- **Agents act without asking.** Sesori and its agents approve tool permissions automatically. Run Sesori only on a computer you trust it with.
- **Source-available bridge.** The Bridge and the client protocol are in this repo. You can audit the code that runs on your machine.
- **Source-available license.** Released under the Functional Source License, Version 1.1, Apache 2.0 Future License (`FSL-1.1-ALv2`).

> **Security details:** [docs/SECURITY.md](docs/SECURITY.md)

---

## Supported AI assistants

| Assistant | Install from the app | Integration |
|---|---|---|
| [OpenCode](https://opencode.ai) | ✅ | Deep native integration with a bridge-managed runtime. |
| [OpenAI Codex CLI](https://github.com/openai/codex) | ✅ | Native integration over Codex's local protocol. |
| [GitHub Copilot CLI](https://github.com/github/copilot-cli) | ✅ | ACP-based integration using official CLI releases. |
| [Google Antigravity](https://antigravity.google) | ✅ | Official Antigravity CLI over ACP, personal Google login with a pasted code. |
| [Cursor](https://cursor.com) | ✅ macOS, Linux | ACP-based integration. |
| [Claude Code](https://claude.com) | ✅ | Native stream-json integration. |
| [Hermes Agent](https://github.com/NousResearch/hermes-agent) | – | ACP-based integration with Nous Research's coding agent. |
| [Pi](https://github.com/badlogic/pi-mono) | ✅ | Native JSONL RPC integration. |
| [Oh My Pi](https://github.com/can1357/oh-my-pi) | ✅ | ACP-based integration. |
| [DeepSeek Harness](https://github.com/deepseek-ai/DeepSeek-Harness) | ✅ | ACP-based integration through Sesori's managed adapter. |
| [Grok Build](https://x.ai/cli) | – | ACP-based integration with xAI's user-installed CLI. |
| [Muse Code](https://dev.meta.ai/docs/muse-code) | ✅ | Integration over Muse's own `muse serve` protocol, using Meta's pinned release. |

Sesori and its agents run on any of these, and several can run at once on the same computer.

<details>
<summary><strong>GitHub Copilot CLI notes</strong></summary>

- **Install:** the Bridge can install the pinned official CLI release, use a
  compatible `copilot` from your PATH, or use an explicit
  `--copilot-bin <path>`.
- **Login and providers:** authenticate locally with `copilot login`, a
  supported GitHub token environment variable, or Copilot BYOK configuration.
  Sesori never sends credentials to phone clients.
- **License and access:** managed installation downloads an unmodified upstream
  binary under the [GitHub Copilot CLI License](https://github.com/github/copilot-cli/blob/main/LICENSE.md).
  It does not include Copilot service access; an eligible account and
  organization policy are still required.
- **Questions:** Copilot CLI does not currently forward `ask_user` interactions
  over ACP, so Sesori does not claim question support for this harness.

</details>

<details>
<summary><strong>Google Antigravity notes</strong></summary>

- **Runtime and license:** uses Google's proprietary official Antigravity CLI in ACP mode, pinned to `1.5.29`.
  Review [Google's terms](https://antigravity.google/terms) and
  [documentation](https://antigravity.google/docs/) before downloading or authenticating.
- **Hosts:** macOS x64/arm64, Linux x64/arm64 and Windows x64/arm64.
- **Setup:** choose Install in Antigravity's harness detail after reviewing its guidance, or download the official
  `antigravity` binary yourself and pass `--antigravity-bin <path>`, which is authoritative and disables managed
  installation. An `antigravity` on PATH is never used. Setup runs only a bounded sanitized `--version` probe; it does
  not initialize ACP or validate a login.
- **Login:** personal Google OAuth from a mobile/desktop client, separate from Sesori account login. Sesori shows the
  Google sign-in link; sign in in any browser and paste the code back into Sesori. Credentials live in an isolated
  bridge-side profile. Upgrading from `1.5.2` requires a fresh login, and `1.5.2` conversations are not migrated.
- **Sessions:** supervised `default` mode only, no persistent approvals. Before a real session supplies model choices,
  a new session in a fresh process uses the account default. Local deletion does not erase Google's retained history.
- **Evidence:** all six `1.5.29` asset hashes and sizes are pinned, and the version, initialize identity and login
  prompts were checked live. Authenticated sessions and native managed installs on each target remain unverified.
  See the [Antigravity guide](docs/ANTIGRAVITY.md) for setup, images/history behavior, safety boundaries and verification
  limits.

</details>

<details>
<summary><strong>DeepSeek Harness notes</strong></summary>

- **Install:** the Bridge can install the pinned Sesori DeepSeek ACP adapter, or
  it uses a compatible `sesori-deepseek-acp` from your PATH. Point
  `--deepseek-bin <path>` at a specific adapter to make it authoritative.
- **Profile and state:** your normal `DSH_HOME` provider credentials and skills
  remain local and available to DeepSeek Harness. Provider settings belong in
  `$DSH_HOME/profiles/sesori/cordis.patch.yml`; the adapter ignores
  `settings.yaml`, and a custom provider URL must speak the Anthropic Messages API. Sesori-owned
  session mutations are isolated under the Bridge's DeepSeek plugin state.
- **Security:** telemetry is forced off. The default sandbox is workspace-write
  and approval behavior is ask; only open projects whose code you trust.
- **Login:** provider setup and login happen locally through DeepSeek Harness;
  Sesori does not expose provider credentials to phone clients.

</details>

<details>
<summary><strong>Grok Build notes</strong></summary>

- **Install:** install Grok Build through [xAI's official CLI](https://x.ai/cli).
  Grok Build 2.0 and 1.x (`1.0.5` or newer) both work. Sesori uses `grok` from your PATH by
  default. Point `--grok-bin <path>` at a specific binary to make it
  authoritative. Sesori does not install or update Grok.
- **Authentication:** sign in locally with `grok login` or configure a supported
  API key, enterprise account, or custom model. Credentials stay on the bridge
  machine and are never sent to phone clients.
- **Permissions:** Sesori runs a dedicated no-leader ACP process with in-process
  update checks disabled and Grok's normal ask mode. It never enables
  `--always-approve` or `--yolo`; supported
  permission requests remain available on connected clients.
- **Models and reasoning:** selectable model IDs and reasoning effort values come
  directly from Grok and are sent back unchanged before a turn.
- **Content:** accepts text, embedded context and images.
- **Sessions and deletion:** persisted Grok sessions can be imported and
  continued. Deleting one from Sesori closes the live session and removes
  Sesori's catalog/transcript, but the upstream row remains in Grok storage
  because ACP exposes close rather than delete.

</details>

<details>
<summary><strong>Pi notes</strong></summary>

- **Trust model:** Sesori always launches Pi with `--approve` — project-local Pi
  settings, extensions, skills, and prompt templates are trusted and applied
  without prompts. Only open projects whose code you trust.
- **Install:** the Bridge can install a pinned Pi release for you, or it uses a
  suitable `pi` from your PATH. Point `--pi-bin <path>` at a specific binary to
  make it authoritative (managed install is then disabled).
- **Profile:** your normal Pi data and configuration are used —
  `PI_CODING_AGENT_DIR`, session directories, and provider credentials are
  inherited, never replaced with a Sesori-only profile.
- **Login:** provider login happens locally via Pi's `/login`; there is no
  phone-driven provider login.
- **Terminal handoff:** terminal-created sessions can be continued from Sesori,
  but exit the terminal Pi first. Running the same session concurrently from a
  terminal and Sesori is unsupported.

</details>

<details>
<summary><strong>Oh My Pi notes</strong></summary>

- **Approval policy:** Sesori inherits your OMP `tools.approvalMode`. The
  default `yolo` mode asks nothing; configure a stricter mode locally to get
  standard approval prompts.
- **Install:** the Bridge can install a pinned OMP release, or it uses a
  suitable `omp` from your PATH. Point `--omp-bin <path>` at a specific binary
  to make it authoritative (managed install is then disabled).
- **Profile:** your normal OMP profile, models, plugins, and credentials are
  used — `OMP_PROFILE`, legacy `PI_PROFILE`, and XDG roots are inherited.
- **Login:** provider login happens locally; there is no phone-driven provider
  login.
- **Protocol scope:** Sesori talks to OMP over standard ACP (`omp acp`).
  OMP-specific features outside ACP — host tools, subagent frames, terminal
  handoff frames — are not available from Sesori. Parent/child session lineage
  is not shown because ACP session listings do not expose it.
- **Terminal handoff:** as with Pi, exit a terminal OMP session before
  continuing it from Sesori.

</details>

<details>
<summary><strong>Hermes Agent notes</strong></summary>

- **Version:** requires Hermes Agent 0.20.0 or later.
- **Install:** Sesori never installs or updates Hermes. It uses the `hermes`
  CLI from your PATH; point `--hermes-bin <path>` at a specific binary to make
  it authoritative.
- **Model & login:** pick your model and provider, and log in, with the Hermes
  CLI itself — Sesori inherits that configuration and never handles provider
  credentials.
- **Sessions:** sessions you start from Sesori are always visible, and other
  persisted ACP sessions can be imported explicitly. Ordinary Hermes CLI/TUI
  sessions are not discovered automatically.
- **Deletion:** deleting a Hermes session removes Sesori's copy of it; Hermes
  keeps its own record until upstream offers a delete API.

</details>

<details>
<summary><strong>Muse Code notes</strong></summary>

- **Version:** requires Muse Code 1.4.28 or later.
- **Install:** the Bridge can install the pinned Muse Code 1.5.1 release, or it
  uses a suitable `muse` from your PATH. Point `--muse-bin <path>` at a specific
  binary to make it authoritative (managed install is then disabled).
- **Login:** run `muse login` on the Bridge machine, or set `META_API_KEY` in
  the Bridge's environment. There is no phone-driven login.
- **Model:** pick a Muse model, from the models your account can use, per
  session in Sesori. New sessions start on the model Muse's own settings name.
- **Workspace trust:** Sesori runs `muse serve` untrusted (no `--trust-workspace`),
  so a checkout's own Muse rules, skills, hooks and MCP servers never load. Each
  session admits only Sesori's own MCP server, so Muse sessions get Sesori's tools.
- **Commands:** `/compact` is the one Muse command Sesori offers. Reasoning effort
  is set per session from the model's own levels.

</details>

---

## Repository overview

```
sesori_apps_monorepo/
├── bridge/     # Pure Dart workspace — Bridge CLI + backend plugins
├── client/     # Flutter workspace — mobile & desktop shells
├── shared/     # Cross-product crypto & protocol primitives
└── docs/       # Deep-dive guides
```

- `bridge/app` is the headless CLI that runs on your laptop.
- `bridge/sesori_plugin_*` packages implement support for each AI assistant backend.
- `client/app` is the Flutter mobile shell.
- `client/desktop` is the desktop app for macOS and Linux.
- `shared/sesori_shared` holds the encryption primitives and wire types used by both sides.

> **Full architecture:** repo structure, dependency graph, and layered design are in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

---

## Built for developers

- **Plugin system.** New AI assistant backends live in their own plugin package without touching the mobile app or core bridge.
- **Headless bridge.** The Bridge is usable without a GUI, ideal for remote machines, VMs, and server setups.
- **Cross-platform.** Mobile apps run on iOS and Android. Bridge CLI runs on macOS, Linux, and Windows.
- **Encrypted by default.** No optional VPN, no tunnel setup, no exposed ports on your laptop.

For where the project is headed, see [docs/VISION.md](docs/VISION.md) and [docs/ROADMAP.md](docs/ROADMAP.md).

> **Want to hack on it?** See [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md).

---

## License & support

This repository is source-available under the [Functional Source License, Version 1.1, Apache 2.0 Future License](LICENSE) (`FSL-1.1-ALv2`).

- **Docs:** [docs.sesori.com](https://docs.sesori.com)
- **Discord:** [discord.gg/5KBC8dV9uR](https://discord.gg/5KBC8dV9uR)
- **Email:** [hello@sesori.com](mailto:hello@sesori.com)
- **Issues:** [GitHub Issues](https://github.com/sesori-ai/sesori_apps_monorepo/issues)

---

<p align="center">
  <a href="https://apps.apple.com/app/sesori/id6760642500">Download for iOS</a> ·
  <a href="https://play.google.com/store/apps/details?id=com.sesori.app">Download for Android</a> ·
  <a href="https://docs.sesori.com/get-started/quickstart">Read the Quickstart</a>
</p>
