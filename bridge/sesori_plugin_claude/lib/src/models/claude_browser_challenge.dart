/// The sign-in page Claude Code opened, and the local address its return goes
/// to. Kept in memory for the running sign-in only, never in logs.
final class const ClaudeBrowserChallenge._({
  required final Uri authorizationUri,
  required final Uri callbackUri,
  required final String _state,
}) {
  static const int _maxLength = 16384;

  /// Null when [value] isn't a sign-in page that returns to this computer.
  static ClaudeBrowserChallenge? tryParse({required String value}) {
    final authorization = value.length > _maxLength ? null : Uri.tryParse(value);
    if (authorization == null ||
        authorization.scheme != "https" ||
        authorization.host.isEmpty ||
        authorization.userInfo.isNotEmpty ||
        authorization.hasFragment) {
      return null;
    }
    final state = _only(uri: authorization, name: "state");
    final callback = Uri.tryParse(_only(uri: authorization, name: "redirect_uri") ?? "");
    if (state == null ||
        callback == null ||
        callback.scheme != "http" ||
        !const {"localhost", "127.0.0.1"}.contains(callback.host) ||
        !callback.hasPort ||
        callback.userInfo.isNotEmpty ||
        callback.hasQuery ||
        callback.hasFragment) {
      return null;
    }
    return ClaudeBrowserChallenge._(authorizationUri: authorization, callbackUri: callback, state: state);
  }

  /// Whether [uri] is this sign-in's return: its exact address and state, with
  /// either a code or an error. Claude Code ends the sign-in on a wrong state,
  /// so nothing else may reach it.
  bool accepts({required Uri uri}) =>
      uri.toString().length <= _maxLength &&
      uri.hasAuthority &&
      uri.userInfo.isEmpty &&
      !uri.hasFragment &&
      uri.scheme == callbackUri.scheme &&
      uri.host == callbackUri.host &&
      uri.port == callbackUri.port &&
      uri.path == callbackUri.path &&
      _only(uri: uri, name: "state") == _state &&
      (_only(uri: uri, name: "code") == null) != (_only(uri: uri, name: "error") == null);

  /// The one non-empty value of [name], or null.
  static String? _only({required Uri uri, required String name}) => switch (uri.queryParametersAll[name]) {
    [final value] when value.isNotEmpty => value,
    _ => null,
  };

  @override
  String toString() => "Claude Code sign-in page";
}
