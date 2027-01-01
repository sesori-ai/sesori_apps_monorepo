/// Operations that Sesori may perform for a plugin under its current
/// configuration.
enum PluginControlCapability() {
  /// Enable, disable, and restart the plugin runtime.
  lifecycle,

  /// Re-run setup inspection and reconnect when appropriate.
  setupRefresh,

  /// Configure idle timeout defaults or per-plugin overrides.
  idleTimeout,

  /// Install the plugin's pinned managed runtime on request. Declared only
  /// when the descriptor can install under the current configuration and
  /// platform (never with an explicit binary override or an unsupported
  /// platform target).
  install,

  /// Run the descriptor's optional interactive authentication flow.
  authentication,

  /// Run the descriptor's authentication flow as a link the user opens:
  /// `PluginAuthenticationOperation.link`. Declared instead of
  /// [authentication], as older apps can't show a link.
  linkAuthentication,

  /// Sign in and run sessions on added harness accounts beside the computer's
  /// own login. The descriptor implements `PluginAccountsDescriptor`.
  accounts,

  /// Sign the computer's own login in again while the harness is ready. The
  /// descriptor implements `PluginSignInAgainDescriptor`.
  signInAgain,
}
