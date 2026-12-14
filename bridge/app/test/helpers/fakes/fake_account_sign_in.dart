import "dart:math";

import "package:sesori_bridge/src/api/database/daos/harness_account_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/harness_account_repository.dart";
import "package:sesori_bridge/src/repositories/plugin_lifecycle_repository.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/plugin_sign_in_target.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Records each sign-in started, and answers with a pasted-code challenge.
class FakeSignInLifecycleService() implements PluginLifecycleService {
  final List<({String pluginId, PluginSignInTarget target})> started = [];
  Object? error;

  @override
  Future<PluginAuthenticationChallengeResponse> authenticate({
    required String pluginId,
    required PluginSignInTarget target,
  }) async {
    if (error case final error?) throw error;
    started.add((pluginId: pluginId, target: target));
    return const PluginAuthenticationChallengeResponse.pastedCode(authorizationUrl: "https://example.test/auth");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records each account the plugins were told to forget into [events].
class FakeAccountsLifecycleRepository({required final List<String> events}) implements PluginLifecycleRepository {
  Object? error;

  @override
  Future<void> forgetAccount({required String pluginId, required String accountId}) async {
    if (error case final error?) throw error;
    events.add("forget $pluginId/$accountId");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [HarnessAccountService] on [database] for tests that only check
/// accounts, not sign-ins.
HarnessAccountService harnessAccountServiceForTest({required AppDatabase database}) => HarnessAccountService(
  repository: HarnessAccountRepository(dao: HarnessAccountDao(database: database)),
  pluginLifecycleService: FakeSignInLifecycleService(),
  pluginLifecycleRepository: FakeAccountsLifecycleRepository(events: []),
  random: Random(0),
);
