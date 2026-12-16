import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginStartAbortedException, StartAbortSignal;
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart" show ManagedRuntimePathAuthority;

/// Antigravity never selects a PATH runtime (see `AntigravityRuntimeService`),
/// so nothing on PATH can block managed installs or upgrades.
class const AntigravityManagedRuntimePathAuthority() implements ManagedRuntimePathAuthority {
  @override
  Future<bool> isPathAbsent({
    required Map<String, String> environment,
    required StartAbortSignal abortSignal,
  }) async {
    if (abortSignal.isAborted) throw const PluginStartAbortedException();
    return true;
  }
}
