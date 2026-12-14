/// The relay server's base URL, scheme included. The app connects to
/// `$relayUrl/ws` and authenticates with its JWT. Production by default; a test
/// build overrides it with `--dart-define=SESORI_RELAY_URL=ws://localhost:<port>`.
const relayUrl = String.fromEnvironment("SESORI_RELAY_URL", defaultValue: "wss://relay.sesori.com");
