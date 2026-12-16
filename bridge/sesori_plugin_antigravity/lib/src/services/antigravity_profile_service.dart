import "../builders/antigravity_environment_builder.dart";
import "../foundation/antigravity_authentication_budget.dart";
import "../models/antigravity_profile.dart";
import "../repositories/antigravity_profile_repository.dart";

/// Owns isolated-profile policy; no ambient environment or credentials are read.
class AntigravityProfileService({required final AntigravityProfileRepository _repository}) {
  Future<AntigravityPreparedProfile> prepare({
    required Map<String, String> hostEnvironment,
    required AntigravityAuthenticationBudget budget,
  }) async {
    budget.remaining;
    final environment = const AntigravityEnvironmentBuilder().build(
      hostEnvironment: hostEnvironment,
      additions: const {},
    );
    await _repository.preparePrivateProfile(budget: budget, environment: environment);
    budget.remaining;
    return AntigravityPreparedProfile(geminiHome: _repository.geminiHome, environment: environment);
  }
}
