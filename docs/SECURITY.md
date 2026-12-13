# Security

Sesori is designed around the idea that your source code, prompts, and AI responses should stay under your control. This page describes how we keep the data path private and what the relay can and cannot see.

## End-to-end encryption

All application data between your phone and the Bridge is encrypted with **XChaCha20-Poly1305**. The relay sees only opaque binary frames for application data and cannot decrypt them. The X25519 public keys used for the initial key exchange are delivered through the relay unauthenticated, so the design treats the relay as a trusted routing and key-delivery endpoint. A compromised relay could replace both public keys and mount a man-in-the-middle attack; we do not harden against a malicious relay.

### Compression

The app asks the Bridge to compress its responses, such as transcript pages and session lists. A Bridge that supports this compresses them with deflate **before** they are encrypted, so the relay still sees only opaque frames in the same format; an older Bridge ignores the request and replies uncompressed. The app also asks for its live events compressed: a Bridge that supports this deflates each event on its own, with no state shared between events, before encrypting it, and an older app that doesn't ask keeps receiving them uncompressed. Key exchange and rekey messages, app requests, the connection health check, attachment downloads, and shutdown rejections are never compressed. Compressing before encrypting means a frame's length can reveal a little about how compressible its content is. A CRIME/BREACH-style attack would need a secret and attacker-controlled text within 32 KB of each other in the same compressed message, an observer of frame lengths, and many adaptive re-sends of that same content, which the attacker cannot trigger. Each live event is compressed alone, so an event can only leak about its own content, and unlike a shared compression stream, earlier events can't be probed through later ones. Only the relay and network observers see lengths, and live events already expose fine-grained lengths of live content when uncompressed. Sesori's own credentials, the room key and auth tokens, never travel in compressed responses, but any secret that appears in transcript content, such as a pasted token or tool output, does. We accept this risk rather than mitigate it. The app does not cap how large a response may inflate: a frame is inflated only after it passes authentication, so only a peer that already holds the room key could send one.

## Ephemeral key exchange

Each phone-to-Bridge connection uses an **X25519 Diffie-Hellman** key exchange. The derived secret protects delivery of a per-session room key, and the ephemeral keys are discarded afterward. The room key itself is persisted on the phone so reconnects can resume without renegotiating, but a `rekey_required` signal can force a fresh exchange at any time.

## Local protection

By default, the Bridge protects its localhost connection to the AI assistant with a locally generated random 256-bit password. In the default loopback configuration, that password is injected into local HTTP requests and is not sent over the network.

You can change this behavior:

- `--opencode-password <value>` replaces the generated password with your own.
- `--opencode-no-password` disables authentication entirely (allowed only on loopback in managed mode). It works only with OpenCode v1: every OpenCode v2 server requires a password. With v2 the flag is ignored when the bridge uses the shared OpenCode 2 service, which brings its own password; with a private v2 server the bridge cannot authenticate and the plugin fails to start.

If you configure a non-loopback `--opencode-host`, the password crosses the network as Basic auth headers, and `--opencode-no-password` is rejected in managed mode because it would expose an unauthenticated server.

## What the relay sees

The relay is a stateless WebSocket router. It sees:

- Connection metadata required to route frames (auth tokens, public keys, device identifiers).
- Opaque binary frames whose contents it cannot decrypt.

It does **not** see:

- Your source code.
- Your prompts or AI responses.
- Session contents, diffs, or commits.
- The room key or derived secrets.

## What Sesori stores

Sesori retains the minimum account-level data needed to make the service work while your account is active: your sign-in identity, a small amount of routing metadata, and push notification tokens. We do not store your code, prompts, or AI responses, except any text you paste into feedback you choose to send.

If you send private feedback from the app, the Sesori auth server stores it with your account: the issues you ticked, any text you wrote, where the sheet was opened, your platform, and the app version. Nothing is stored unless you choose to send it. Feedback text goes only to Sesori, never to an app store. It is deleted along with your account's other data when you ask us to delete your account ([hello@sesori.com](mailto:hello@sesori.com)).

## Push notifications

When something happens that can notify you, the Bridge sends Sesori's push service a notification with a short preview of the event: for example the text of a question an agent asks you, the description of a permission request, a To-do's title, a scheduled task's name, or the title and text of a notification an agent or Sesori sends you, with the sender's name. The Bridge sends it whether or not you have notifications turned on or any phone signed in: Sesori's push service receives it and then decides, from each device's notification settings, which devices get it. Only those pushes go on to Apple or Google. These previews are not end-to-end encrypted: they leave the encrypted channel between your phone and the Bridge and travel in plaintext through Sesori's push service, and through Apple or Google when a device receives them. Your chats themselves, along with your code and prompts, stay end-to-end encrypted; only the preview needed for the notification goes this way.

## Account deletion

You can delete your account from the Sesori mobile app. Because we do not store message history, deletion removes account and routing metadata only. Feedback you sent is deleted manually on request. You can also email [hello@sesori.com](mailto:hello@sesori.com) for assistance or to request that deletion.

## Reporting issues

If you discover a security issue, please email [hello@sesori.com](mailto:hello@sesori.com) before opening a public issue. We will respond as quickly as we can and coordinate a responsible disclosure.

## Work laptop note

If you want to use Sesori on a work laptop, check with your security team first. Some organizations restrict outbound relay connections, even though the relay cannot read your data.
