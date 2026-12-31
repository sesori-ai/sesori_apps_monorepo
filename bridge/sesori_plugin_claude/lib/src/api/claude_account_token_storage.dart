import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// The `claude setup-token` token of each added account, one owner-only file
/// per account in the plugin's store. Never in the bridge's settings file.
final class ClaudeAccountTokenStorage({required final HostJsonStore _store}) {
  /// Throws [HostSecretStoreLockedException] while nobody knows the token.
  Future<String?> read({required String accountId}) async {
    final token = (await _store.readRestricted(name: _name(accountId: accountId)))?.trim();
    return token == null || token.isEmpty ? null : token;
  }

  /// Replaces [accountId]'s token, so signing an account in again keeps its id.
  Future<void> write({required String accountId, required String token}) => _store.writeRestricted(
    name: _name(accountId: accountId),
    contents: token,
  );

  /// A no-op when [accountId] has no token.
  Future<void> delete({required String accountId}) => _store.deleteRestricted(name: _name(accountId: accountId));

  static String _name({required String accountId}) => "account-token-$accountId";
}
