# How it works

Sesori connects the AI coding assistant on your laptop or desktop to a mobile app on your phone through a lightweight Bridge. Everything stays local-first and end-to-end encrypted.

## The three pieces

| Piece | What it does | Where it runs |
|---|---|---|
| **Sesori app** | The mobile interface you interact with. | iOS, Android |
| **Sesori Bridge CLI** | Sits between the relay and the assistant, handles auth, and forwards encrypted requests. | Your laptop or desktop |
| **Sesori relay server** | Routes encrypted traffic between app and Bridge. | Cloud |

The AI coding assistant itself is a separate project. Today Sesori connects to [OpenCode](https://opencode.ai), and **OpenAI Codex CLI** and **Cursor** are available in beta; support for more assistants lives in the plugin system.

## Runtime topology

At runtime, four components form a pipeline:

```mermaid
graph LR
  OC["AI Assistant<br/>(localhost)"] -- "HTTP + SSE" --> B["Bridge CLI<br/>(your machine)"]
  B -- "WSS · E2E encrypted" --> R["Relay Server<br/>(cloud)"]
  R -- "WSS · E2E encrypted" --> M["Mobile App<br/>(your phone)"]
```

## How each hop works

### Bridge ↔ AI Assistant (localhost)

The Bridge talks to the AI assistant over plain HTTP on `127.0.0.1` (for OpenCode). It fetches projects and sessions via REST, and subscribes to a Server-Sent Events (SSE) stream for real-time updates (new messages, status changes, questions). Other assistants use different local transports — for example, Codex uses a loopback WebSocket and Cursor uses ACP over stdio. The plugin abstracts these details from the rest of the app.

For OpenCode, a locally generated random 256-bit password protects the local connection by default. You can override this with `--opencode-password <value>` or disable it with `--opencode-no-password` (loopback only in managed mode; OpenCode v1 only, because OpenCode v2 always requires a password: the flag is ignored with the OpenCode 2 shared service and a private v2 server fails to start).

### Bridge ↔ Relay (WebSocket)

The Bridge opens a persistent WebSocket to the relay server and authenticates with an OAuth access token. All application data sent over this connection is encrypted. The relay sees routing and auth metadata (access tokens, public keys, device identifiers) and opaque binary application frames, and routes them by user identity.

### Phone ↔ Relay (WebSocket)

The mobile app opens its own WebSocket to the same relay, authenticates the same way, and receives binary frames destined for it. The relay is a stateless router.

### Phone ↔ Bridge (end-to-end, through the relay)

When a phone connects, it performs an **X25519 Diffie-Hellman key exchange** with the Bridge. Both sides derive a shared secret via HKDF-SHA256, and the Bridge sends a random **room key** encrypted with that secret. Both sides sign the exchange with an Ed25519 identity key, and each checks the other's key against the key directory on the Sesori auth server, which only your signed-in devices can change. A phone that isn't enrolled on your account gets no room key, and the phone stores the room key only from the computer it targets. v1.16 apps and Bridges can't sign and still connect unsigned for now; [SECURITY.md](SECURITY.md) lists what that leaves open. Once the room key is delivered, every message — HTTP requests, responses, and SSE events — is encrypted with **XChaCha20-Poly1305** using the room key. In normal routing the relay never has access to the key material; while older apps are still served, it could obtain a run's room key by posing as one (see [SECURITY.md](SECURITY.md#what-stays-open)). A Bridge that supports it compresses responses to the phone's requests with deflate before encrypting them, except the connection health check, attachment downloads, and shutdown rejections; SSE events and requests are sent uncompressed.

## Message types

| Direction | What travels | Example |
|---|---|---|
| Phone → Bridge | HTTP requests (encrypted) | `GET /project`, `GET /session/:id/message` |
| Bridge → Phone | HTTP responses (encrypted) | Project list, session messages |
| Bridge → Phone | SSE events (encrypted) | New message, session status change, question asked |
| Phone → Bridge | SSE subscribe/unsubscribe | Start/stop receiving events for a session |
| Both | Key exchange, resume, rekey | Connection lifecycle |

## Session resume and rekeying

The room key is persisted on the phone, one per computer, so reconnects can skip the key exchange while the same Bridge run is still going. A phone resumes only with the computer the key was made for. A Bridge restart, a `rekey_required` signal, or a failed resume forces a fresh exchange. A room key from an unsigned exchange with an older Bridge is never stored.

## Why a Bridge is needed

The app on your phone cannot talk directly to OpenCode for a few reasons:

- **Any network.** The Bridge registers with the relay, so your phone can connect from anywhere, not just the same Wi-Fi as your laptop.
- **Push notifications.** The Bridge knows when a session needs input or finishes, and triggers the push that wakes your phone.
- **Plugin updates.** New assistants and compatibility fixes ship in the Bridge, outside Apple or Google review cycles.
- **Source-available.** You can audit exactly what is running on your machine.

For the cryptography details, see [SECURITY.md](SECURITY.md). For the repository layout, see [ARCHITECTURE.md](ARCHITECTURE.md).
