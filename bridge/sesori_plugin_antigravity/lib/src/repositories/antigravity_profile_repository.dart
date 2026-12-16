import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../foundation/antigravity_authentication_budget.dart";
import "../models/antigravity_profile.dart";
import "../storage/antigravity_profile_storage.dart";

class AntigravityProfileRepository({required final AntigravityProfileStorage _storage}) {
  String get geminiHome => _storage.geminiHome;

  Future<void> preparePrivateProfile({
    required AntigravityAuthenticationBudget budget,
    required Map<String, String> environment,
  }) async {
    try {
      await _storage.prepareDirectories(budget: budget, environment: environment);
      budget.remaining;
    } on TimeoutException {
      rethrow;
    } on PluginStartAbortedException {
      rethrow;
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        AntigravityProfileException(message: "Cannot prepare private profile at $geminiHome", cause: error),
        stackTrace,
      );
    }
  }
}
