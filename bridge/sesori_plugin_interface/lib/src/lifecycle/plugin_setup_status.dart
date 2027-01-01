import "package:meta/meta.dart";

/// Read-only result of inspecting whether a plugin can be activated.
///
/// Setup inspection runs before availability, provisioning, or plugin start. It
/// must never install a runtime, start a backend, or initiate authentication.
@immutable
sealed class const PluginSetupStatus() {
  /// Generic, user-facing guidance authored by the plugin.
  String? get actionHint;

  /// Display-ready version of the usable runtime selected by inspection.
  ///
  /// Null means inspection did not select a versioned local runtime. Raw
  /// command output must never be exposed through this field.
  String? get runtimeVersion;

  /// Display-ready newer version the plugin knows, when the user's own copy is
  /// usable but behind it.
  ///
  /// Null means nothing to say: the copy is current, can't be compared, or is
  /// the one Sesori installed and updates itself.
  String? get newerRuntimeVersion => null;
}

/// Setup was not inspected because the plugin is disabled, or its first check
/// since the bridge started still runs.
final class const PluginSetupNotInspected() extends PluginSetupStatus {
  @override
  String? get actionHint => null;

  @override
  String? get runtimeVersion => null;

  @override
  bool operator ==(Object other) => other is PluginSetupNotInspected;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => "PluginSetupNotInspected";
}

/// The required runtime and authentication are already available.
base class const PluginSetupReady() extends PluginSetupStatus {
  const factory versioned({required String runtimeVersion, required String? newerRuntimeVersion}) =
      _VersionedPluginSetupReady;

  @override
  String? get actionHint => null;

  @override
  String? get runtimeVersion => null;

  @override
  bool operator ==(Object other) =>
      other is PluginSetupReady &&
      other.runtimeVersion == runtimeVersion &&
      other.newerRuntimeVersion == newerRuntimeVersion;

  @override
  int get hashCode => Object.hash(runtimeVersion, newerRuntimeVersion);

  @override
  String toString() => "PluginSetupReady(runtimeVersion: $runtimeVersion, newerRuntimeVersion: $newerRuntimeVersion)";
}

final class const _VersionedPluginSetupReady({
  @override required final String runtimeVersion,
  @override required final String? newerRuntimeVersion,
}) extends PluginSetupReady {
  this
    : assert(runtimeVersion != "", "PluginSetupReady.runtimeVersion must not be empty"),
      assert(newerRuntimeVersion != "", "PluginSetupReady.newerRuntimeVersion must not be empty"),
      super();
}

/// No usable backend runtime was found.
///
/// [actionHint] is null when Sesori's own install is all there is to do, since
/// apps show every hint they get next to that install.
final class const PluginSetupRuntimeMissing({@override required final String? actionHint}) extends PluginSetupStatus {
  this : assert(actionHint != "", "PluginSetupRuntimeMissing.actionHint must not be empty");

  @override
  String? get runtimeVersion => null;

  @override
  bool operator ==(Object other) => other is PluginSetupRuntimeMissing && other.actionHint == actionHint;

  @override
  int get hashCode => actionHint.hashCode;

  @override
  String toString() => "PluginSetupRuntimeMissing(actionHint: $actionHint)";
}

/// The ordinary PATH runtime exists but is too old for this plugin.
///
/// [runtimeVersion] is null only when incompatibility is positively identified
/// without a displayable scalar version, such as a missing required subcommand.
final class const PluginSetupRuntimeOutdated({
  @override required final String? actionHint,
  @override required final String? runtimeVersion,
}) extends PluginSetupStatus {
  this
    : assert(actionHint != "", "PluginSetupRuntimeOutdated.actionHint must not be empty"),
      assert(runtimeVersion != "", "PluginSetupRuntimeOutdated.runtimeVersion must not be empty");

  @override
  bool operator ==(Object other) =>
      other is PluginSetupRuntimeOutdated && other.actionHint == actionHint && other.runtimeVersion == runtimeVersion;

  @override
  int get hashCode => Object.hash(actionHint, runtimeVersion);

  @override
  String toString() => "PluginSetupRuntimeOutdated(actionHint: $actionHint, runtimeVersion: $runtimeVersion)";
}

/// Setup is unknown and managed installation cannot safely repair it.
///
/// [runtimeVersion] is null when no sanitized label was recovered. This marker
/// preserves the existing wire unknown state while suppressing a misleading
/// managed-install action.
final class const PluginSetupManagedInstallBlockedUnknown({
  @override required final String? actionHint,
  @override required final String? runtimeVersion,
}) extends PluginSetupStatus {
  this
    : assert(actionHint != "", "PluginSetupManagedInstallBlockedUnknown.actionHint must not be empty"),
      assert(runtimeVersion != "", "PluginSetupManagedInstallBlockedUnknown.runtimeVersion must not be empty");

  @override
  bool operator ==(Object other) =>
      other is PluginSetupManagedInstallBlockedUnknown &&
      other.actionHint == actionHint &&
      other.runtimeVersion == runtimeVersion;

  @override
  int get hashCode => Object.hash(actionHint, runtimeVersion);

  @override
  String toString() =>
      "PluginSetupManagedInstallBlockedUnknown(actionHint: $actionHint, runtimeVersion: $runtimeVersion)";
}

/// The runtime exists, but the backend requires authentication.
base class const PluginSetupAuthenticationRequired({@override required final String? actionHint})
    extends PluginSetupStatus {
  this : assert(actionHint != "", "PluginSetupAuthenticationRequired.actionHint must not be empty");

  const factory versioned({
    required String? actionHint,
    required String runtimeVersion,
    required String? newerRuntimeVersion,
  }) = _VersionedPluginSetupAuthenticationRequired;

  @override
  String? get runtimeVersion => null;

  @override
  bool operator ==(Object other) =>
      other is PluginSetupAuthenticationRequired &&
      other.actionHint == actionHint &&
      other.runtimeVersion == runtimeVersion &&
      other.newerRuntimeVersion == newerRuntimeVersion;

  @override
  int get hashCode => Object.hash(actionHint, runtimeVersion, newerRuntimeVersion);

  @override
  String toString() =>
      "PluginSetupAuthenticationRequired(actionHint: $actionHint, runtimeVersion: $runtimeVersion, "
      "newerRuntimeVersion: $newerRuntimeVersion)";
}

final class const _VersionedPluginSetupAuthenticationRequired({
  required super.actionHint,
  @override required final String runtimeVersion,
  @override required final String? newerRuntimeVersion,
}) extends PluginSetupAuthenticationRequired {
  this
    : assert(runtimeVersion != "", "PluginSetupAuthenticationRequired.runtimeVersion must not be empty"),
      assert(newerRuntimeVersion != "", "PluginSetupAuthenticationRequired.newerRuntimeVersion must not be empty"),
      super();
}

/// The backend is present but unsupported or otherwise unusable.
final class const PluginSetupUnavailable({@override required final String? actionHint}) extends PluginSetupStatus {
  this : assert(actionHint != "", "PluginSetupUnavailable.actionHint must not be empty");

  @override
  String? get runtimeVersion => null;

  @override
  bool operator ==(Object other) => other is PluginSetupUnavailable && other.actionHint == actionHint;

  @override
  int get hashCode => actionHint.hashCode;

  @override
  String toString() => "PluginSetupUnavailable(actionHint: $actionHint)";
}

/// Setup could not be determined safely after a transient or ambiguous probe.
base class const PluginSetupUnknown({@override required final String? actionHint}) extends PluginSetupStatus {
  this : assert(actionHint != "", "PluginSetupUnknown.actionHint must not be empty");

  const factory versioned({required String? actionHint, required String runtimeVersion}) = _VersionedPluginSetupUnknown;

  @override
  String? get runtimeVersion => null;

  @override
  bool operator ==(Object other) =>
      other is PluginSetupUnknown && other.actionHint == actionHint && other.runtimeVersion == runtimeVersion;

  @override
  int get hashCode => Object.hash(actionHint, runtimeVersion);

  @override
  String toString() => "PluginSetupUnknown(actionHint: $actionHint, runtimeVersion: $runtimeVersion)";
}

final class const _VersionedPluginSetupUnknown({
  required super.actionHint,
  @override required final String runtimeVersion,
}) extends PluginSetupUnknown {
  this : assert(runtimeVersion != "", "PluginSetupUnknown.runtimeVersion must not be empty"), super();
}
