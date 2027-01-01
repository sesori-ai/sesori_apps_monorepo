import "dart:async";
import "dart:convert";
import "dart:math";

import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/harness_account_repository.dart";
import "harness_account_not_found_exception.dart";
import "plugin_lifecycle_service.dart";
import "plugin_sign_in_target.dart";

/// The added accounts of each harness, and the email of each ready harness's
/// computer login, as the plugin management snapshot lists them.
typedef HarnessAccountsSnapshot = ({
  Map<String, List<HarnessAccountSummary>> accountsByPluginId,
  Map<String, String> computerAccountEmails,
});

/// Owns the accounts added for a harness beside the computer's own login: a
/// session may run only on an account of its own harness, and removing an
/// account returns everything on it to the computer's login.
class HarnessAccountService({
  required final HarnessAccountRepository _repository,
  required final PluginLifecycleService _pluginLifecycleService,
  required final Random _random,
}) {
  static const int _idBytes = 16;
  static final RegExp _defaultLabel = RegExp(r"^Account (\d{1,9})$");

  final StreamController<String> _sessionsOffRemovedAccounts = StreamController<String>.broadcast(sync: true);

  /// Each session whose account was just removed, now on the computer's own login.
  Stream<String> get sessionsOffRemovedAccounts => _sessionsOffRemovedAccounts.stream;

  /// The added accounts of each harness, oldest first, with the email each
  /// login keeps on this computer. Again whenever the accounts or the ready
  /// harnesses change and whenever a sign-in completes, so a login that
  /// changed shows its new email.
  Stream<HarnessAccountsSnapshot> watchAccounts() => Rx.combineLatest3(
    _repository.watchAccountsByPluginId(),
    _pluginLifecycleService.readyPluginIds,
    _pluginLifecycleService.authenticationProgress
        .where((update) => update.progress is PluginAuthenticationCompletedProgress)
        .map((_) => null)
        .startWith(null),
    (accounts, readyPluginIds, _) => (accounts: accounts, readyPluginIds: readyPluginIds),
  ).asyncMap((state) => _withEmails(accountsByPluginId: state.accounts, readyPluginIds: state.readyPluginIds));

  Future<HarnessAccountsSnapshot> _withEmails({
    required Map<String, List<HarnessAccountSummary>> accountsByPluginId,
    required List<String> readyPluginIds,
  }) async => (
    accountsByPluginId: {
      for (final MapEntry(key: pluginId, value: accounts) in accountsByPluginId.entries)
        pluginId: [
          for (final account in accounts)
            account.copyWith(
              email: await _pluginLifecycleService.accountEmail(pluginId: pluginId, accountId: account.id),
            ),
        ],
    },
    computerAccountEmails: {
      for (final pluginId in readyPluginIds)
        pluginId: ?await _pluginLifecycleService.accountEmail(pluginId: pluginId, accountId: null),
    },
  );

  /// The added accounts of [pluginId], oldest first, read once.
  Future<List<HarnessAccountSummary>> accountsOf({required String pluginId}) =>
      _repository.accountsOf(pluginId: pluginId);

  /// Throws [HarnessAccountNotFoundException] unless [accountId] is an account
  /// added for [pluginId].
  Future<void> requireAccount({required String pluginId, required String accountId}) async {
    if (await _repository.exists(pluginId: pluginId, accountId: accountId)) return;
    throw HarnessAccountNotFoundException(pluginId: pluginId, accountId: accountId);
  }

  /// Starts signing a new account into [pluginId]. The account is added only
  /// once its sign-in completes, named [label], else the name the harness
  /// suggests, else "Account N".
  Future<PluginAuthenticationChallengeResponse> addAccount({
    required String pluginId,
    required String? label,
    required bool acceptsBrowserReturn,
  }) {
    final accountId = "account-${base64Url.encode(List.generate(_idBytes, (_) => _random.nextInt(256)))}";
    return _pluginLifecycleService.authenticate(
      pluginId: pluginId,
      target: PluginSignInTarget.account(
        accountId: accountId,
        onSignedIn: ({required suggestedLabel}) async {
          final name =
              label ??
              _usableLabel(label: suggestedLabel) ??
              _nextDefaultLabel(labels: await _repository.labels(pluginId: pluginId));
          await _repository.add(accountId: accountId, pluginId: pluginId, label: name);
        },
      ),
      acceptsBrowserReturn: acceptsBrowserReturn,
    );
  }

  /// Starts signing [accountId] into [pluginId] again, for a login that
  /// expired. The account keeps its id and name, so its sessions stay on it.
  Future<PluginAuthenticationChallengeResponse> signInAgain({
    required String pluginId,
    required String accountId,
    required bool acceptsBrowserReturn,
  }) async {
    await requireAccount(pluginId: pluginId, accountId: accountId);
    return await _pluginLifecycleService.authenticate(
      pluginId: pluginId,
      // The account may have been removed while it signed in; failing here
      // makes the plugin forget the login again.
      target: PluginSignInTarget.account(
        accountId: accountId,
        onSignedIn: ({required suggestedLabel}) => requireAccount(pluginId: pluginId, accountId: accountId),
      ),
      acceptsBrowserReturn: acceptsBrowserReturn,
    );
  }

  /// How many sessions that are not archived run on [pluginId]'s account
  /// [accountId]: the ones its removal moves to the computer's own login.
  Future<int> countUnarchivedSessions({required String pluginId, required String accountId}) async {
    await requireAccount(pluginId: pluginId, accountId: accountId);
    return await _repository.countUnarchivedSessions(accountId: accountId);
  }

  /// Names [pluginId]'s account [accountId] [label]. Only the name changes:
  /// its login and the sessions on it stay as they are.
  Future<void> renameAccount({required String pluginId, required String accountId, required String label}) async {
    await requireAccount(pluginId: pluginId, accountId: accountId);
    await _repository.rename(accountId: accountId, label: label);
  }

  /// Removes [accountId] from [pluginId]. The plugin forgets its secret
  /// first, so a failure never leaves a secret without its account; this is
  /// refused while the account is signing in. Its
  /// sessions and the harness's remembered pick fall back to the computer's
  /// own login on their next turn.
  Future<void> removeAccount({required String pluginId, required String accountId}) async {
    await requireAccount(pluginId: pluginId, accountId: accountId);
    await _pluginLifecycleService.removeAccount(
      pluginId: pluginId,
      accountId: accountId,
      deleteRow: () async {
        // The delete clears the account of its sessions.
        final sessionIds = await _repository.sessionIds(accountId: accountId);
        await _repository.delete(accountId: accountId);
        sessionIds.forEach(_sessionsOffRemovedAccounts.add);
      },
    );
  }

  Future<void> dispose() => _sessionsOffRemovedAccounts.close();

  /// [label] trimmed, or null when that is empty or longer than an account
  /// name may be.
  static String? _usableLabel({required String? label}) {
    final trimmed = label?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed.length > AddHarnessAccountRequest.maxLabelLength) return null;
    return trimmed;
  }

  /// The next free "Account N" name among [labels]: one past the highest N in
  /// use, so a removal never brings a name back.
  static String _nextDefaultLabel({required List<String> labels}) {
    var highest = 0;
    for (final label in labels) {
      final number = int.tryParse(_defaultLabel.firstMatch(label)?.group(1) ?? "");
      if (number != null && number > highest) highest = number;
    }
    return "Account ${highest + 1}";
  }
}
