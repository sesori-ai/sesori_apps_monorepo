/// Optional API of a plugin whose running processes are bound to an added
/// account.
abstract interface class AccountProcessesPluginApi() {
  /// Stops every process of the added account [accountId], which was just
  /// removed. Its sessions start again on their next turn, on whatever
  /// account they then have.
  Future<void> stopAccountProcesses({required String accountId});
}
