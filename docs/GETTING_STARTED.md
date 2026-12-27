# Getting Started

Install Sesori on your computer, set up an AI tool, and send Sesori your first message.

> [!NOTE]
> The 2.0 phone apps follow in the next few days. Until then, set up Sesori in Sesori Desktop. Your 1.16 phone app keeps working, but shows the old screens. On Windows and servers, the new chat starts with the phone update.
>
> Sesori Desktop 2.0 for Linux follows soon. Until then, it shows the old screens.

## What you need

- A Mac or Linux computer. On Windows, or on a server, [use the terminal](#windows-and-servers) instead of the desktop app.
- A GitHub, Google, Apple, or email account to sign in with.
- An account or plan with the maker of the AI tool you want to use, for example a Claude or ChatGPT plan. If you have none, OpenCode has free models.

## 1. Install Sesori Desktop

[Download Sesori Desktop](https://sesori.com/desktop/) for macOS or Linux, open it, and sign in.

On a Mac, Sesori shows **Keep agents going while you're away** and asks for Full Disk Access. Without it, macOS can stop an agent with a folder question that nobody can answer from the phone. Click **Open System Settings**, then:

- **macOS 27.3 and later:** press **+** under the list and choose Sesori in **Applications**. Choose **Bypass System Protections**, confirm each item, then turn on **Full Disk Access** and enter your password. The red warning is macOS's normal one for full access.
- **Before macOS 27.3:** turn on Sesori in the list. Not in the list? Press **+** and choose it. macOS may ask for your password.

Come back to Sesori; it notices on its own. You can also choose **Not now** and turn it on later in **Settings › Bridge**.

## 2. Set up an AI tool

Sesori shows the AI tools it found on your computer.

- **You have one:** click **Use** next to its name. If it asks you to sign in, do that first.
- **You have none:** on the **Claude Code or Codex** card, click **Set up** and pick the one you have a plan for. Sesori runs the maker's own installer or official release, then you sign in on the maker's page. To start without an account, pick **OpenCode**.

The chat opens by itself. For Google's Antigravity, see the [Antigravity guide](ANTIGRAVITY.md).

## 3. Send your first message

Sesori starts with one or two short questions. If this computer has past sessions, it asks whether to learn from them or start fresh; nothing is read before you choose.

Then write what you need in plain words, for example: "Look at the project in my Documents/shop folder and tell me what you would improve first. Don't change anything yet."

Sesori creates agents when there is ongoing work. What needs you arrives in your Inbox.

## 4. Get it on your phone

- **iOS:** [App Store](https://apps.apple.com/app/sesori/id6760642500)
- **Android:** [Google Play](https://play.google.com/store/apps/details?id=com.sesori.app)

Requires iOS 15 or later, or Android 7.0 or later. Sign in with the **same account** as on your computer. The phone finds your computer by itself and shows the same chat.

Your computer has to stay on, awake, and online. The Bridge stops it from falling asleep on its own, but some laptops still sleep when you close the lid.

## Windows and servers

Sesori Desktop isn't available for Windows yet. On Windows, and on a computer without a screen, install the Bridge from the terminal and use the phone app for the chat.

**macOS / Linux:**

```bash
curl -fsSL https://sesori.com/install.sh | bash
```

**Windows (PowerShell):**

```powershell
irm https://sesori.com/install.ps1 | iex
```

The installer puts a `sesori-bridge` command on your PATH. If PATH has not refreshed yet, you can run the binary directly:

- macOS / Linux: `~/.local/share/sesori/bin/sesori-bridge`
- Windows (PowerShell): `& "$env:LOCALAPPDATA\sesori\bin\sesori-bridge.exe"`

**Prefer npm or bun?** You can also bootstrap the Bridge with `npx @sesori/bridge` or `bunx @sesori/bridge`. It installs the same managed runtime as the shell installer.

> If `sesori-bridge` is not found right after install, open a new terminal so the PATH update takes effect, or run the binary directly using the paths above.

Then start the Bridge and sign in:

```bash
sesori-bridge
```

Sign in to the phone app with the same account and set up an AI tool there, as in step 2.

The Bridge has to keep running. For a longer setup, run it in the background with `nohup`, `tmux`, or a launchd/systemd unit. See the [headless VM guide](SETUP_HEADLESS_VM.md) for a full systemd example. Technical details go to `~/.local/share/sesori/logs/bridge.log` (Windows: `%LOCALAPPDATA%\sesori\logs\bridge.log`).

## Updating the Bridge

Sesori Desktop updates its Bridge together with the app. The steps below are for a Bridge you installed from the terminal.

When the app says a feature needs a newer bridge, update it on the computer running the Bridge. The app shows these same steps under **How to update**.

1. Update the Bridge:

   ```bash
   sesori-bridge update
   ```

2. Restart the Bridge:

   - If it runs in a terminal, stop it with `Ctrl+C`, then run:

     ```bash
     sesori-bridge
     ```

   - If it runs under a service manager, restart the service instead (for example, `systemctl restart sesori-bridge`).

If step 1 fails or `sesori-bridge update` is not found (Bridges released before 2026-06-23 do not have it), reinstall with the same command you installed with, then start the Bridge again:

- macOS / Linux: `curl -fsSL https://sesori.com/install.sh | bash`
- Windows (PowerShell): `irm https://sesori.com/install.ps1 | iex`
- npm or bun: `npx @sesori/bridge` or `bunx @sesori/bridge`

The Bridge also updates itself in the background, but a running Bridge keeps using its old version until you restart it. Set the `SESORI_NO_UPDATE` environment variable to turn off background updates; `sesori-bridge update` still works when it is set.

## Troubleshooting

- **"Port already in use"** — another Bridge is already running. Close the other one, or on macOS/Linux run `pkill sesori-bridge`.
- **"Could not reach relay"** — check your internet connection. The Bridge needs outbound HTTPS (port 443) to the Sesori relay.
- **An AI tool doesn't respond** — run it once in a terminal to confirm it works and is signed in, then restart the Bridge.
- **App and Bridge do not pair** — make sure you signed in with the same account on both devices.

Stuck? Reach out on [Discord](https://discord.gg/5KBC8dV9uR) or email [hello@sesori.com](mailto:hello@sesori.com).
