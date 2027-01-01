import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginStartAbortedException, StartAbortSignal;

import "managed_runtime_inventory.dart";
import "runtime_manifest.dart";
import "runtime_version.dart";
import "runtime_version_validator.dart";

/// Where the selected runtime came from; shown in the startup log.
enum ManagedRuntimeSource() {
  explicit,
  path,
  fallback,
  managed,
}

sealed class const ManagedRuntimeRejection();

final class const ManagedRuntimeProbeRejected({required final RuntimeProbeFailure outcome})
    extends ManagedRuntimeRejection;

final class const ManagedRuntimeVersionRejected({required final RuntimeVersion version})
    extends ManagedRuntimeRejection;

sealed class const ManagedRuntimeSelection();

final class const ManagedRuntimeSelected({
  required final String binaryPath,
  required final ManagedRuntimeSource source,
  required final RuntimeVersion version,
}) extends ManagedRuntimeSelection {
  /// The newer version to tell the user about when their own copy is behind.
  /// Sesori's managed copy never has one, since Sesori updates it itself.
  String? newerVersion({required RuntimeManifest manifest}) => switch (source) {
    ManagedRuntimeSource.explicit ||
    ManagedRuntimeSource.path ||
    ManagedRuntimeSource.fallback => manifest.newerVersionThan(installed: version)?.raw,
    ManagedRuntimeSource.managed => null,
  };
}

sealed class const ManagedRuntimeNotSelected() extends ManagedRuntimeSelection {
  ManagedRuntimeRejection get primaryRejection;
}

final class const ManagedRuntimeExplicitNotSelected({
  @override required final ManagedRuntimeRejection primaryRejection,
}) extends ManagedRuntimeNotSelected;

/// The ordinary PATH command exists but cannot safely run this plugin.
///
/// Its presence is authoritative: selection must not inspect or run any
/// Sesori-managed or app-bundled alternative.
final class const ManagedRuntimePathNotSelected({
  @override required final ManagedRuntimeRejection primaryRejection,
}) extends ManagedRuntimeNotSelected;

final class const ManagedRuntimeAutomaticNotSelected({
  @override required final ManagedRuntimeRejection primaryRejection,
  required final ManagedRuntimeRejection managedRejection,
}) extends ManagedRuntimeNotSelected;

/// Selects an existing runtime without installing or mutating runtime files.
class ManagedRuntimeSelectionService({
  required final RuntimeManifest _manifest,
  required final RuntimeVersionValidator _versionValidator,
  required final ManagedRuntimeInventory _inventory,
}) {
  Future<ManagedRuntimeSelection> select({
    required String? explicitExecutablePath,
    required List<String> fallbackExecutableCandidates,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal abortSignal,
  }) async {
    _throwIfAborted(abortSignal);
    if (explicitExecutablePath != null) {
      final probe = await _probe(
        executable: explicitExecutablePath,
        environment: environment,
        abortSignal: abortSignal,
      );
      return switch (probe) {
        RuntimeProbeReady(:final version) when version.compareTo(_manifest.minPathVersion) >= 0 =>
          ManagedRuntimeSelected(
            binaryPath: explicitExecutablePath,
            source: ManagedRuntimeSource.explicit,
            version: version,
          ),
        RuntimeProbeReady(:final version) => ManagedRuntimeExplicitNotSelected(
          primaryRejection: ManagedRuntimeVersionRejected(version: version),
        ),
        RuntimeProbeFailure() => ManagedRuntimeExplicitNotSelected(
          primaryRejection: ManagedRuntimeProbeRejected(outcome: probe),
        ),
      };
    }

    final pathProbe = await _probe(
      executable: _manifest.pathExecutableName,
      environment: environment,
      abortSignal: abortSignal,
    );
    switch (pathProbe) {
      case RuntimeProbeReady(:final version) when version.compareTo(_manifest.minPathVersion) >= 0:
        return ManagedRuntimeSelected(
          binaryPath: _manifest.pathExecutableName,
          source: ManagedRuntimeSource.path,
          version: version,
        );
      case RuntimeProbeReady():
        return ManagedRuntimePathNotSelected(primaryRejection: _rejectionFor(probe: pathProbe));
      case RuntimeProbeMissing():
        break;
      case RuntimeProbeFailure():
        return ManagedRuntimePathNotSelected(primaryRejection: _rejectionFor(probe: pathProbe));
    }
    final pathRejection = _rejectionFor(probe: pathProbe);

    ManagedRuntimeRejection? fallbackRejection;
    for (final candidate in fallbackExecutableCandidates) {
      final probe = await _probe(
        executable: candidate,
        environment: environment,
        abortSignal: abortSignal,
      );
      if (probe case RuntimeProbeReady(:final version) when version.compareTo(_manifest.minPathVersion) >= 0) {
        return ManagedRuntimeSelected(
          binaryPath: candidate,
          source: ManagedRuntimeSource.fallback,
          version: version,
        );
      }
      final rejection = _rejectionFor(probe: probe);
      if (fallbackRejection == null && !_isMissingRejection(rejection: rejection)) {
        fallbackRejection = rejection;
      }
    }

    // The pinned version is preferred, then any older managed version that is
    // still at or above the minimum — a bridge update that raises the target
    // leaves the previous install usable until its replacement is downloaded.
    final pinnedPath = _manifest.managedBinaryPath(
      stateDirectory: stateDirectory,
      version: _manifest.bundledVersion,
    );
    final pinnedProbe = await _probe(
      executable: pinnedPath,
      environment: environment,
      abortSignal: abortSignal,
    );
    if (pinnedProbe case RuntimeProbeReady(:final version) when _isSupported(version: version)) {
      return ManagedRuntimeSelected(
        binaryPath: pinnedPath,
        source: ManagedRuntimeSource.managed,
        version: version,
      );
    }
    final pinnedRejection = _rejectionFor(probe: pinnedProbe);

    ManagedRuntimeRejection? supersededRejection;
    for (final candidate in _supersededCandidates(stateDirectory: stateDirectory)) {
      final candidatePath = _manifest.managedBinaryPath(stateDirectory: stateDirectory, version: candidate);
      final probe = await _probe(
        executable: candidatePath,
        environment: environment,
        abortSignal: abortSignal,
      );
      if (probe case RuntimeProbeReady(:final version) when _isSupported(version: version)) {
        return ManagedRuntimeSelected(
          binaryPath: candidatePath,
          source: ManagedRuntimeSource.managed,
          version: version,
        );
      }
      final rejection = _rejectionFor(probe: probe);
      if (supersededRejection == null && !_isMissingRejection(rejection: rejection)) {
        supersededRejection = rejection;
      }
    }

    return ManagedRuntimeAutomaticNotSelected(
      primaryRejection: _isMissingRejection(rejection: pathRejection)
          ? fallbackRejection ?? pathRejection
          : pathRejection,
      managedRejection: _isMissingRejection(rejection: pinnedRejection)
          ? supersededRejection ?? pinnedRejection
          : pinnedRejection,
    );
  }

  /// Installed managed versions other than the pinned one that are still
  /// supported, newest first.
  Iterable<RuntimeVersion> _supersededCandidates({required String stateDirectory}) {
    final pinned = _manifest.bundledVersion.raw;
    return _inventory
        .installedVersions(stateDirectory: stateDirectory)
        .where((version) => version.raw != pinned && _isSupported(version: version));
  }

  Future<RuntimeProbeOutcome> _probe({
    required String executable,
    required Map<String, String> environment,
    required StartAbortSignal abortSignal,
  }) async {
    final outcome = await _versionValidator.probe(executable: executable, environment: environment);
    _throwIfAborted(abortSignal);
    return outcome;
  }

  ManagedRuntimeRejection _rejectionFor({required RuntimeProbeOutcome probe}) {
    return switch (probe) {
      RuntimeProbeReady(:final version) => ManagedRuntimeVersionRejected(version: version),
      RuntimeProbeFailure() => ManagedRuntimeProbeRejected(outcome: probe),
    };
  }

  bool _isMissingRejection({required ManagedRuntimeRejection rejection}) =>
      rejection is ManagedRuntimeProbeRejected && rejection.outcome is RuntimeProbeMissing;

  bool _isSupported({required RuntimeVersion version}) => version.compareTo(_manifest.minPathVersion) >= 0;

  void _throwIfAborted(StartAbortSignal abortSignal) {
    if (abortSignal.isAborted) throw const PluginStartAbortedException();
  }
}
