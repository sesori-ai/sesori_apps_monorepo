import "package:acp_plugin/acp_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/antigravity_acp_api.dart";
import "../api/antigravity_login_api.dart";
import "../builders/antigravity_launch_spec_builder.dart";
import "../repositories/antigravity_authentication_repository.dart";
import "../repositories/antigravity_profile_repository.dart";
import "../repositories/antigravity_runtime_repository.dart";
import "../repositories/mappers/antigravity_stderr_mapper.dart";
import "../services/antigravity_authentication_service.dart";
import "../services/antigravity_profile_service.dart";
import "../services/antigravity_runtime_service.dart";
import "../storage/antigravity_profile_storage.dart";
import "../storage/antigravity_runtime_storage.dart";

/// Per-attempt composition seam for the descriptor.
class const AntigravityAuthenticationComposer() {
  PluginAuthenticationOperation compose({
    required HostProcessService processes,
    required String stateDirectory,
    required Map<String, String> environment,
    required PlatformTarget target,
    required String? explicitBinaryPath,
    required String managedBinaryPath,
    required StartAbortSignal aborted,
    required Duration timeout,
  }) {
    const launchSpecBuilder = AntigravityLaunchSpecBuilder();
    const stderrMapper = AntigravityStderrMapper();
    final commands = HostProcessCommandExecutor(
      processes: processes,
      runInShell: false,
      includeParentEnvironment: false,
      maxCapturedOutputCharactersPerStream: 4096,
    );
    final acpApi = AntigravityAcpApi(
      processFactory: hostProcessAcpFactory(
        processes: processes,
        environment: environment,
        sharedHelperArguments: const <String>{},
      ),
      stderrInterceptor: AcpOutputInterceptor(maxLineBytes: 65536, consumeLine: stderrMapper.consumeLine),
      commands: commands,
    );
    return AntigravityAuthenticationService(
      profile: AntigravityProfileService(
        repository: AntigravityProfileRepository(
          storage: AntigravityProfileStorage(
            geminiHome: p.join(stateDirectory, "profile"),
            commands: commands,
            target: target,
          ),
        ),
      ),
      runtime: AntigravityRuntimeService(
        runtimeRepository: AntigravityRuntimeRepository(
          runtimeStorage: const AntigravityRuntimeStorage(),
          acpApi: acpApi,
          launchSpecBuilder: launchSpecBuilder,
        ),
      ),
      repository: AntigravityAuthenticationRepository(
        api: AntigravityLoginApi(processes: processes),
        launchSpecBuilder: launchSpecBuilder,
      ),
      target: target,
      explicitBinaryPath: explicitBinaryPath,
      managedBinaryPath: managedBinaryPath,
      hostEnvironment: environment,
      aborted: aborted,
      preparationBudget: timeout,
    ).authenticate();
  }
}
