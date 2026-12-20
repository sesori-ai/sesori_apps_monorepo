import "../lifecycle/plugin_config.dart";
import "../lifecycle/start_abort_signal.dart";
import "../process/server_clock.dart";
import "bridge_host_info.dart";
import "host_json_store.dart";
import "host_port_service.dart";
import "host_process_service.dart";
import "path_access_guard.dart";
import "sesori_mcp_access.dart";

/// Services the bridge offers to a starting plugin.
///
/// Handed to `BridgePluginDescriptor.start`. Every service is opt-in: a
/// plugin that talks to a remote server may only ever touch [config], while
/// a plugin that manages a local runtime uses processes, ports, and the
/// JSON store. Plugins must not reach around the host (spawning processes or
/// writing state files directly) — the host's seams are what make plugin
/// lifecycles testable and let the bridge enforce its cross-version on-disk
/// contracts.
abstract class PluginHost() {
  /// Parsed values of the options this plugin declared.
  PluginConfig get config;

  /// Absolute path of this plugin's descriptor-selected state root. Created by
  /// the bridge before `start()` runs. Storage is isolated by default; legacy
  /// descriptors can share a frozen root and therefore keep their filenames
  /// and managed-runtime subdirectories plugin-specific.
  String get stateDirectory;

  /// The runtime launch path resolved by `BridgePluginDescriptor.ensureRuntime`
  /// (an absolute managed-binary path, an explicit override, or a PATH-resolved
  /// command), or `null` when the plugin did no provisioning or it failed. The
  /// bridge sets this between `ensureRuntime` and `start`; `start` reads it to
  /// launch the backend.
  String? get provisionedRuntimePath;

  /// The process environment the bridge was started with.
  Map<String, String> get environment;

  /// Clock seam — plugins should use this (not `DateTime.now` /
  /// `Future.delayed`) so lifecycle timing is testable.
  ServerClock get clock;

  /// Cooperative abort signal for the current `start()` call.
  ///
  /// The bridge holds its cross-instance startup mutex until `start()`
  /// settles — it never abandons a start with `Future.timeout`. Instead it
  /// asks the plugin to abort through this signal; `start()` must check it
  /// at every phase boundary and roll back everything acquired so far.
  StartAbortSignal get startAborted;

  /// Identity facts about the hosting bridge process, including the
  /// live-bridge classification capability used to authorize stale-runtime
  /// cleanup.
  BridgeHostInfo get bridge;

  /// Spawn, inspect, and signal OS processes.
  HostProcessService get processes;

  /// Probe loopback ports.
  HostPortService get ports;

  /// Atomic JSON-file persistence under [stateDirectory], with a locked
  /// read-modify-write primitive.
  HostJsonStore get store;

  /// The user-configured idle timeout for this plugin, or null when idle
  /// cleanup is disabled.
  ///
  /// A live getter over the bridge's runtime-mutable settings. Read it when
  /// arming an idle timer rather than caching it, so settings changes reach
  /// plugins without a restart.
  Duration? get pluginIdleTimeout;

  /// Emits the newly effective timeout whenever it changes at runtime.
  ///
  /// The stream does not emit an initial value; read [pluginIdleTimeout] for
  /// the current value when starting. A null event disables idle cleanup.
  Stream<Duration?> get pluginIdleTimeoutChanges;

  /// Per-launch access to Sesori's own MCP server, which a plugin injects
  /// through its harness's per-session launch seam.
  SesoriMcpAccess get sesoriMcp;

  /// Whether a path can be read without an OS privacy prompt. Work the user
  /// did not start (catalog listing, project lookups for activity) checks it
  /// before reading or resolving a project folder, and keeps a refused path as
  /// reported.
  PathAccessGuard get pathAccess;
}
