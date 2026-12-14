/// The auth server's base URL, scheme included. Production by default; a
/// test build overrides it with `--dart-define=SESORI_AUTH_BASE_URL=http://localhost:<port>`.
const authBaseUrl = String.fromEnvironment("SESORI_AUTH_BASE_URL", defaultValue: "https://api.sesori.com");
