import "dart:math";

import "package:sesori_bridge/src/api/database/daos/harness_account_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/harness_account_repository.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/plugin_sign_in_target.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Records each sign-in started, answering with a pasted-code challenge, and
/// each account removal, which forgets before deleting, into [events].
class FakeSignInLifecycleService({required final List<String> events}) implements PluginLifecycleService {
  final List<({String pluginId, PluginSignInTarget target})> started = [];
  Object? error;
  Object? forgetError;

  @override
  Future<PluginAuthenticationChallengeResponse> authenticate({
    required bool acceptsBrowserReturn,
    required String pluginId,
    required PluginSignInTarget target,
  }) async {
    if (error case final error?) throw error;
    started.add((pluginId: pluginId, target: target));
    return const PluginAuthenticationChallengeResponse.pastedCode(authorizationUrl: "https://example.test/auth");
  }

  @override
  Future<void> removeAccount({
    required String pluginId,
    required String accountId,
    required Future<void> Function() deleteRow,
  }) async {
    if (forgetError case final forgetError?) throw forgetError;
    events.add("forget $pluginId/$accountId");
    await deleteRow();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [HarnessAccountService] on [database] for tests that only check
/// accounts, not sign-ins.
HarnessAccountService harnessAccountServiceForTest({required AppDatabase database}) => HarnessAccountService(
  repository: HarnessAccountRepository(dao: HarnessAccountDao(database: database)),
  pluginLifecycleService: FakeSignInLifecycleService(events: []),
  random: Random(0),
);
