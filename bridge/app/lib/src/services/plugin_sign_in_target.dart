import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Whose login a harness sign-in started through `PluginLifecycleService`
/// is for.
sealed class const PluginSignInTarget() {
  /// The computer's own harness login.
  const factory computer() = PluginComputerSignInTarget;

  /// An added account. [onSignedIn] runs once the plugin has stored the login
  /// and before the sign-in reports completed; when it throws, the sign-in
  /// reports failed.
  const factory account({
    required String accountId,
    required Future<void> Function({required String? suggestedLabel}) onSignedIn,
  }) = PluginAccountSignInTarget;

  /// The target the plugin is told about.
  PluginAuthenticationTarget get pluginTarget;

  /// Whether a sign-in for [other] is this same sign-in, so a repeated start
  /// returns the running one's challenge.
  bool isSameLoginAs(PluginSignInTarget other);
}

final class const PluginComputerSignInTarget() extends PluginSignInTarget {
  @override
  PluginAuthenticationTarget get pluginTarget => const PluginAuthenticationTarget.computer();

  @override
  bool isSameLoginAs(PluginSignInTarget other) => other is PluginComputerSignInTarget;
}

final class const PluginAccountSignInTarget({
  required final String accountId,
  required final Future<void> Function({required String? suggestedLabel}) onSignedIn,
}) extends PluginSignInTarget {
  @override
  PluginAuthenticationTarget get pluginTarget => PluginAuthenticationTarget.account(accountId: accountId);

  @override
  bool isSameLoginAs(PluginSignInTarget other) => other is PluginAccountSignInTarget && other.accountId == accountId;
}
