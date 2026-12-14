# Security

Sesori is designed around the idea that your source code, prompts, and AI responses should stay under your control. This page describes how we keep the data path private and what the relay can and cannot see.

## End-to-end encryption

All application data between your phone and the Bridge is encrypted with **XChaCha20-Poly1305**. In normal routing the relay sees only opaque binary frames for application data. The key exchange that sets this up is signed by both sides and checked against Sesori's key directory (below), so the relay can't place itself between an updated app and an updated Bridge. That is not yet the whole guarantee: while Sesori still serves older apps' unsigned exchange, the relay (or anyone with an access token) can pose as an older app, get the Bridge run's room key, and decrypt that run's traffic, an updated pair's included. See [What stays open](#what-stays-open).

### Compression

The app asks the Bridge to compress its responses, such as transcript pages and session lists. A Bridge that supports this compresses them with deflate **before** they are encrypted, so the relay still sees only opaque frames in the same format; an older Bridge ignores the request and replies uncompressed. The app also asks for its live events compressed: a Bridge that supports this deflates each event on its own, with no state shared between events, before encrypting it, and an older app that doesn't ask keeps receiving them uncompressed. Key exchange and rekey messages, app requests, the connection health check, attachment downloads, and shutdown rejections are never compressed. Compressing before encrypting means a frame's length can reveal a little about how compressible its content is. A CRIME/BREACH-style attack would need a secret and attacker-controlled text within 32 KB of each other in the same compressed message, an observer of frame lengths, and many adaptive re-sends of that same content, which the attacker cannot trigger. Each live event is compressed alone, so an event can only leak about its own content, and unlike a shared compression stream, earlier events can't be probed through later ones. Only the relay and network observers see lengths, and live events already expose fine-grained lengths of live content when uncompressed. Sesori's own credentials, the room key and auth tokens, never travel in compressed responses, but any secret that appears in transcript content, such as a pasted token or tool output, does. We accept this risk rather than mitigate it. The app does not cap how large a response may inflate: a frame is inflated only after it passes authentication, so only a peer that already holds the room key could send one.

## Key exchange

Each phone-to-Bridge connection uses a fresh **X25519 Diffie-Hellman** key exchange. The derived secret protects delivery of the room key, one random key per Bridge run, and the ephemeral keys are discarded afterward. The app stores the room key per computer so reconnects can resume without renegotiating; a `rekey_required` signal can force a fresh exchange at any time.

### Identity keys and the key directory

Each Bridge and each app install (phone or desktop) has its own **Ed25519** identity key. The Bridge keeps its key in `identity_key` in its data directory, owner-only like its sign-in token; the app keeps its device key in its encrypted secret storage.

The Sesori auth server keeps a directory of your account's public keys: one per computer and one per signed-in app install. This directory is the trust anchor. Adding, replacing or removing a key needs your account's **refresh token**, which goes only between your devices and the auth server over TLS and never through the relay. An access token, which the relay does see, can read the directory but never change it. A CLI Bridge registers its own key and waits for that first write before it connects; if the write fails, it connects anyway and retries every minute in the background; the desktop app registers the key of the Bridge it hosts. Existing sign-ins enroll silently before their first signed connection after the update. Signing out of the app removes its device key from the directory before the sign-out itself; this is best effort and never blocks signing out. The key stays on the device and is enrolled again at the next sign-in.

### The signed handshake

Between an updated app and an updated Bridge:

- The app signs its ephemeral key with its device key. The Bridge serves only a signature that verifies, from a device key the directory lists. It refetches the list after 10 minutes and when it sees an unknown key; if the directory can't be read, it refuses. A refused exchange gets a plaintext `key_exchange_rejected` with a reason and no room key, and a signed exchange that fails never falls back to the unsigned one.
- The Bridge's reply carries its bridge id, its identity key and a signature over both ephemeral keys, the app's device key and the bridge id. The app checks that key against the directory entry for that computer and stores the room key only after the signature verifies. It takes the computer's id from this signed reply, not from the relay.
- The app resumes only with the computer a stored room key was made for.

So the relay, or anyone holding an access token, can't swap keys in an updated pair's handshake and can't pose as an updated app: a device key they could not enroll is refused.

### What stays open

- **Older apps.** v1.16 apps can't sign. An updated Bridge still serves their unsigned exchange, and logs a warning line each time, until Sesori refuses older apps for every account (planned for around March 2027). Until then, anyone with an access token, including whoever runs the relay, can pose as an older app and receive the room key of the Bridge's current run. Every device shares that key for the run, so this exposes that run's traffic, updated apps' included, and lets them send requests to your agents.
- **Older Bridges.** An updated app connects unsigned only to the computer it targets itself, only when a fresh directory read shows that computer was registered before the key directory existed and has no key, and only if the app never completed a signed exchange with it. That room key is used for that one connection and never stored. Once a computer has a key in the directory, or the app has completed a signed exchange with it, it can't be downgraded. An older Bridge registered after that is never reached unsigned; the app says it couldn't connect securely to your computer, and updating Sesori on that computer fixes it.
- **Key changes are silent.** Reinstalling a Bridge creates a new key, and apps accept the new directory key without a notice. Any of your signed-in devices can replace a computer's key, and nothing tells you. Whoever runs the auth server could list a key of their choice; key fingerprints and QR checks are not part of Sesori yet.
- **Unsigned signals.** `rekey_required` and `key_exchange_rejected` are not signed. They can only force a new handshake or fail one, which the relay could also cause by dropping frames. A refused connection waits until you tap Reconnect.
- **No replay protection yet.** The relay could replay an encrypted frame it saw earlier, for example a request that sends a prompt. Replay protection is the next planned step.
- **Shared room key.** Signing out or removing a device doesn't rotate the room key: that device keeps the current run's key until the Bridge restarts. Your signed-in devices share the key, so one of them could pose as the Bridge to another.

## Local protection

By default, the Bridge protects its localhost connection to the AI assistant with a locally generated random 256-bit password. In the default loopback configuration, that password is injected into local HTTP requests and is not sent over the network.

You can change this behavior:

- `--opencode-password <value>` replaces the generated password with your own.
- `--opencode-no-password` disables authentication entirely (allowed only on loopback in managed mode). It works only with OpenCode v1: every OpenCode v2 server requires a password. With v2 the flag is ignored when the bridge uses the shared OpenCode 2 service, which brings its own password; with a private v2 server the bridge cannot authenticate and the plugin fails to start.

If you configure a non-loopback `--opencode-host`, the password crosses the network as Basic auth headers, and `--opencode-no-password` is rejected in managed mode because it would expose an unauthenticated server.

## What the relay sees

The relay is a stateless WebSocket router. It sees:

- Connection metadata required to route frames (access tokens, public keys and handshake signatures, device identifiers). Never refresh tokens.
- Opaque binary frames, which it can't decrypt in normal routing.

It does **not** see:

- Your source code.
- Your prompts or AI responses.
- Session contents, diffs, or commits.
- The room key or derived secrets, as long as it only routes frames. While older apps are still served, it can obtain the room key by posing as one (see [What stays open](#what-stays-open)), and then everything above is readable for that Bridge run.

## What Sesori stores

Sesori retains the minimum account-level data needed to make the service work while your account is active: your sign-in identity, a small amount of routing metadata, and push notification tokens. We do not store your code, prompts, or AI responses, except any text you paste into feedback you choose to send.

If you send private feedback from the app, the Sesori auth server stores it with your account: the issues you ticked, any text you wrote, where the sheet was opened, your platform, and the app version. Nothing is stored unless you choose to send it. Feedback text goes only to Sesori, never to an app store. It is deleted along with your account's other data when you ask us to delete your account ([hello@sesori.com](mailto:hello@sesori.com)).

## Push notifications

When something happens that can notify you, the Bridge sends Sesori's push service a notification with a short preview of the event: for example the text of a question an agent asks you, the description of a permission request, a To-do's title, a scheduled task's name, or the title and text of a notification an agent or Sesori sends you, with the sender's name. The Bridge sends it whether or not you have notifications turned on or any phone signed in: Sesori's push service receives it and forwards the previews that pass each device's notification settings to Apple or Google, even if the notification never reaches your phone. These previews are not end-to-end encrypted: they leave the encrypted channel between your phone and the Bridge and travel in plaintext through Sesori's push service and, once forwarded, Apple or Google. Your chats themselves, along with your code and prompts, stay end-to-end encrypted; only the preview needed for the notification goes this way.

## Account deletion

You can delete your account from the Sesori mobile app. Because we do not store message history, deletion removes account and routing metadata only. Feedback you sent is deleted manually on request. You can also email [hello@sesori.com](mailto:hello@sesori.com) for assistance or to request that deletion.

## Reporting issues

If you discover a security issue, please email [hello@sesori.com](mailto:hello@sesori.com) before opening a public issue. We will respond as quickly as we can and coordinate a responsible disclosure.

## Work laptop note

If you want to use Sesori on a work laptop, check with your security team first. Some organizations restrict outbound relay connections, even though the relay cannot read your data.
