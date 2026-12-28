# How it works

You talk to **Sesori** in one chat. Sesori runs a team of AI agents on your computer, hands them work, and brings you what needs a decision. The Bridge connects them to the apps on your phone and desktop, end-to-end encrypted.

## The pieces

| Piece | What it does | Where it runs |
|---|---|---|
| **Sesori** | The chat you talk to. It plans the work, creates agents, and keeps them moving. | Your computer |
| **Agents** | Each looks after one area, with its own work list, instructions, and skills. | Your computer |
| **AI tools** | Sesori and its agents think and work through tools such as Claude Code, Codex, or OpenCode. The code calls them harnesses. | Your computer |
| **Sesori Bridge** | Runs Sesori and its agents on the AI tools, keeps their state, and connects them to the apps. Part of Sesori Desktop, or installed from the terminal. | Your computer |
| **Sesori apps** | The chat, Inbox, agents, and calendar. | iOS, Android, macOS, Linux |
| **Sesori relay server** | Routes encrypted traffic between the apps and the Bridge. | Cloud |

The AI tools are separate projects. Sesori supports 12 of them through its plugin system; see [Supported AI assistants](../README.md#supported-ai-assistants).

## What happens when you ask for something

1. You write to Sesori in the chat.
2. Sesori does small things itself. For ongoing work it gives an agent the job, or creates a new one.
3. The agent works on your computer and keeps a list of what it is doing and what comes next.
4. If something needs you, it arrives in your Inbox as a question or a To-do. Other work goes on meanwhile.
5. Sesori tells you the result in the chat.

Work can also start without you: duties run on a schedule or when a check spots something new, and Sesori checks in by itself within a daily limit you set.

## Runtime topology

At runtime, the pieces form a pipeline:

```mermaid
graph LR
  OC["Sesori and its agents<br/>on your AI tools"] -- "Local transport" --> B["Bridge<br/>(your computer)"]
  B -- "WSS · E2E encrypted" --> R["Relay Server<br/>(cloud)"]
  R -- "WSS · E2E encrypted" --> M["Sesori App<br/>(your phone or desktop)"]
```

## How each hop works

### Bridge ↔ AI tools (on your computer)

Each AI tool has a plugin that speaks the tool's own local protocol: HTTP and Server-Sent Events for OpenCode, a loopback WebSocket for Codex, stream-json for Claude Code, and the Agent Client Protocol (ACP) over stdio for most others. The plugin hides these details from the rest of the Bridge.

For OpenCode, a locally generated random 256-bit password protects the local connection by default. You can override this with `--opencode-password <value>` or disable it with `--opencode-no-password` (loopback only in managed mode; OpenCode v1 only, because OpenCode v2 always requires a password: the flag is ignored with the OpenCode 2 shared service and a private v2 server fails to start).

### Agents ↔ Bridge (on your computer)

Sesori and its agents create work, ask you questions, and message each other through the Bridge's own tools. The Bridge serves them over the Model Context Protocol (MCP) on `127.0.0.1` and refuses requests without a valid token.

### Bridge ↔ Relay (WebSocket)

The Bridge opens a persistent WebSocket to the relay server and authenticates with an OAuth access token. All application data sent over this connection is encrypted. The relay sees routing and auth metadata (access tokens, public keys, device identifiers) and opaque binary application frames, and routes them by user identity.

### App ↔ Relay (WebSocket)

The app opens its own WebSocket to the same relay, authenticates the same way, and receives binary frames destined for it. The relay is a stateless router.

### App ↔ Bridge (end-to-end, through the relay)

When an app connects, it performs an **X25519 Diffie-Hellman key exchange** with the Bridge. Both sides derive a shared secret via HKDF-SHA256, and the Bridge sends a random **room key** encrypted with that secret. Both sides sign the exchange with an Ed25519 identity key, and each checks the other's key against the key directory on the Sesori auth server, which only your signed-in devices can change. An app that isn't enrolled on your account gets no room key, and the app stores the room key only from the computer it targets. v1.16 apps and Bridges can't sign and still connect unsigned for now; [SECURITY.md](SECURITY.md) lists what that leaves open. Once the room key is delivered, every message — HTTP requests, responses, and SSE events — is encrypted with **XChaCha20-Poly1305** using the room key. In normal routing the relay never has access to the key material; while older apps are still served, it could obtain a run's room key by posing as one (see [SECURITY.md](SECURITY.md#what-stays-open)). A Bridge that supports it compresses responses to the app's requests with deflate before encrypting them, except the connection health check, attachment downloads, and shutdown rejections; SSE events and requests are sent uncompressed.

## Message types

| Direction | What travels | Example |
|---|---|---|
| App → Bridge | HTTP requests (encrypted) | `GET /project`, `GET /session/:id/message` |
| Bridge → App | HTTP responses (encrypted) | Project list, session messages |
| Bridge → App | SSE events (encrypted) | New message, session status change, question asked |
| App → Bridge | SSE subscribe/unsubscribe | Start/stop receiving events for a session |
| Both | Key exchange, resume, rekey | Connection lifecycle |

## Session resume and rekeying

The room key is persisted by the app, one per computer, so reconnects can skip the key exchange while the same Bridge run is still going. An app resumes only with the computer the key was made for. A Bridge restart, a `rekey_required` signal, or a failed resume forces a fresh exchange. A room key from an unsigned exchange with an older Bridge is never stored.

## Why a Bridge is needed

- **Your computer does the work.** Agents need your files, your tools, and a computer that stays on. Your phone can be off; the work goes on.
- **Any network.** The Bridge registers with the relay, so your phone can connect from anywhere, not just the same Wi-Fi as your computer.
- **Push notifications.** The Bridge knows when something needs you, and triggers the push that reaches your phone.
- **Plugin updates.** New AI tools and compatibility fixes ship in the Bridge, outside Apple or Google review cycles.
- **Source-available.** You can audit exactly what is running on your computer.

For the cryptography details, see [SECURITY.md](SECURITY.md). For the repository layout, see [ARCHITECTURE.md](ARCHITECTURE.md).
