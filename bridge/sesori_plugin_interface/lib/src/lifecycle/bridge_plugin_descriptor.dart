import "package:meta/meta.dart";

import "../host/host_process_service.dart";
import "../host/plugin_host.dart";
import "../models/plugin_catalog_snapshot.dart";
import "../models/plugin_quota_interruption.dart";
import "../models/plugin_session_activity.dart";
import "../models/plugin_session_history_store.dart";
import "bridge_plugin.dart";
import "plugin_activation_policy.dart";
import "plugin_busy_prompt_handling.dart";
import "plugin_config.dart";
import "plugin_control_capability.dart";
import "plugin_mcp_capability.dart";
import "plugin_mcp_scope_kind.dart";
import "plugin_option.dart";
import "plugin_project_ownership.dart";
import "plugin_residency_policy.dart";
import "plugin_session_branching.dart";
import "plugin_session_options_scope.dart";
import "plugin_setup_status.dart";
import "plugin_state_storage.dart";
import "runtime_in_use_signal.dart";
import "runtime_provision_progress.dart";
import "start_abort_signal.dart";

/// The registration unit for a bridge plugin.
///
/// Descriptors are const and inert: constructing or registering one has no
/// side effects. **Registered is not started** — eligibility, setup, and
/// residency are independent, and every descriptor contributes its [options]
/// to the CLI parser.
@immutable
abstract class const BridgePluginDescriptor() {
  /// Stable plugin identifier (e.g. `"opencode"`). Must match the id of the
  /// `BridgePluginApi` the started plugin exposes.
  String get id;

  /// Human-readable name for logs and help output.
  String get displayName;

  /// Whether this plugin exposes native projects or the bridge derives them
  /// from session directories.
  PluginProjectOwnership get projectOwnership;

  /// Scope under which this plugin's session options remain coherent.
  PluginSessionOptionsScope get sessionOptionsScope;

  /// Whether prompts can carry inline image attachments to this backend.
  bool get supportsPromptAttachments => false;

  /// Whether this plugin gives the sessions it launches Sesori's own MCP
  /// tools through [PluginHost.sesoriMcp]. Only then does a scheduled run's prompt ask the agent to use them.
  /// A started plugin whose backend can be too old for them says so through
  /// `SesoriToolsPluginApi`.
  bool get injectsSesoriTools => false;

  /// Whether this harness was seen to connect to Sesori's tools when a session
  /// starts, before its first turn. Sesori then says so in a chat whose harness
  /// never did. False for one that connects at the first call, or that nobody
  /// measured: that one would raise false alarms.
  bool get connectsSesoriToolsAtStart => false;

  /// Whether this backend echoes a sent command as a user turn that carries
  /// the send's prompt id, so the bridge can name the command on that turn.
  bool get namesCommandInvocations => false;

  /// Whether the started plugin answers side questions through
  /// `SideQuestionPluginApi`. Declared here so the bridge can say so before
  /// the plugin starts.
  bool get supportsSideQuestions => false;

  /// Whether the started plugin reports its weekly plan allowance through
  /// `WeeklyAllowancePluginApi`. Declared here so the bridge can say so before
  /// the plugin starts.
  bool get reportsWeeklyAllowance => false;

  /// Whether the started plugin's `compactSession` can compact a session, as
  /// verified for this harness. Declared here so the bridge can say so before
  /// the plugin starts; `compactSession` stays authoritative for the running
  /// version and may still return `PluginCompactionResult.unsupported`.
  bool get supportsCompactionOnRequest => false;

  /// What this backend does with a prompt sent while a session runs a turn,
  /// so a client can warn before a send stops that turn.
  PluginBusyPromptHandling get busyPromptHandling;

  /// Whether the bridge may import this backend's history while one of its
  /// sessions runs a turn. False when that replay holds the running turn under
  /// other message ids than the live stream, so the live reply would show
  /// beside its replayed copy, or cannot run until the turn ends. The bridge
  /// then keeps what the live stream stored and imports once the turn ends.
  bool get replaysHistoryDuringTurn => true;

  /// The id this backend's history gives the user message sent as [promptId],
  /// so a bridge started later can tell that the backend has it. Null, the
  /// default, when the history can't prove that.
  String? historyMessageId({required String promptId}) => null;

  /// Whether a used-up [PluginQuotaInterruption.limitedModel] keeps [modelId]
  /// from working too. Only a backend that reports such limits is asked, so it
  /// overrides this; the default counts the limit for every model.
  bool modelLimitCovers({required String limitedModel, required String modelId}) => true;

  /// Live terminal quota reporting, available only for verified plugin seams.
  PluginQuotaReportingSupport get quotaReportingSupport => PluginQuotaReportingSupport.unavailable;

  /// Layout used for the plugin's private host state.
  ///
  /// New plugins are isolated by default. Plugins with shipped state in the
  /// legacy shared runtime directory can preserve that location explicitly.
  PluginStateStorage get stateStorage => PluginStateStorage.isolated;

  /// Namespaced CLI options this plugin contributes.
  List<PluginOption> get options;

  /// Validates [config] before the bridge takes any irreversible step.
  ///
  /// Runs at argument-parse time — strictly *before* the startup mutex is
  /// acquired and before any already-running bridge could be replaced, so a
  /// config typo can never terminate a healthy resident bridge. Throw
  /// [PluginConfigException] to reject the configuration with a usage error.
  ///
  /// Must be pure: no I/O, no side effects. The default accepts everything.
  void validateConfig(PluginConfig config) {}

  /// Declares whether an activated plugin may be suspended after idle time.
  ///
  /// This is derived from validated plugin configuration without I/O. The
  /// default applies the bridge's configured timeout.
  PluginResidencyPolicy residencyPolicy({required PluginConfig config}) {
    return PluginResidencyPolicy.transient;
  }

  /// Declares whether this adapter starts on demand or with the bridge.
  ///
  /// Eager activation is for a backend whose lifecycle is independent from
  /// the bridge and can therefore produce events before any client request.
  /// The default keeps ordinary managed plugins demand-driven.
  PluginActivationPolicy activationPolicy({required PluginConfig config}) {
    return PluginActivationPolicy.onDemand;
  }

  /// Declares the management operations Sesori may perform under [config].
  ///
  /// This is independent from residency: a managed plugin may be configured
  /// never to idle, while an externally managed plugin may still support setup
  /// inspection. The default supports every bridge-owned operation.
  Set<PluginControlCapability> managementCapabilities({required PluginConfig config}) {
    return const {
      PluginControlCapability.lifecycle,
      PluginControlCapability.setupRefresh,
      PluginControlCapability.idleTimeout,
    };
  }

  /// The optional MCP interfaces the started plugin implements.
  ///
  /// Must match the plugin returned by [start], whatever the configuration.
  /// The bridge reads this while the plugin is dormant, so a harness without
  /// MCP support reports itself unsupported rather than inactive. The default
  /// declares none.
  Set<PluginMcpCapability> get mcpCapabilities => const {};

  /// The MCP scopes the started plugin's inventory answers.
  ///
  /// A descriptor that declares scopes must also declare management in
  /// [mcpCapabilities]; the bridge publishes this set as declared. Clients
  /// offer MCP only where the harness answers, so a harness that manages MCP
  /// per session shows no harness-wide entry. The default declares none.
  Set<PluginMcpScopeKind> get mcpScopes => const {};

  /// The message-level branching operations the started plugin implements.
  ///
  /// Must match the optional interfaces of the plugin returned by [start]
  /// ([PluginSessionBranching.rewind] for `SessionRewindPluginApi`). The
  /// bridge publishes this set to clients as declared and reads it while the
  /// plugin is dormant; each call is still gated on the interface itself. The
  /// default declares none.
  Set<PluginSessionBranching> get sessionBranching => const {};

  /// Whether [inspectSetup] looks at the harness's login. When it only looks at
  /// the program, a ready result says nothing about a sign-in the harness
  /// refused, so the bridge doesn't let it clear one by itself.
  bool get setupChecksLogin => false;

  /// Inspects whether this plugin's runtime and authentication are already set
  /// up without installing, starting, or initiating a login flow.
  ///
  /// A bounded, non-interactive helper command is allowed. Raw command output,
  /// account identifiers, credential paths, and secrets must not cross this
  /// boundary. [stateDirectory] is the descriptor-selected state root and is
  /// provided read-only so inspection can recognize an existing managed
  /// runtime without creating files. The default is ready for plugins with no
  /// local setup needs.
  Future<PluginSetupStatus> inspectSetup({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async => const PluginSetupReady();

  /// Reads a complete metadata-only catalog without starting the plugin.
  ///
  /// Called only while the runtime slot is dormant. Implementations must avoid
  /// process startup and backend mutation. Unavailable means the caller should
  /// use the normal live plugin path. Unexpected read/schema failures throw so
  /// the runtime can log the diagnostic before falling back.
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({
    required PluginConfig config,
    required Map<String, String> environment,
    required PluginCatalogCancellationSignal cancellation,
  }) async => const PluginCatalogSnapshotUnavailable();

  /// Reads one session's current backend activity time, whether or not the
  /// plugin is started, and never starts it.
  ///
  /// The bridge calls this when a session is opened, to notice turns made
  /// outside Sesori since its stored copy. [sessionId] is the backend's id and
  /// [directory] the bridge's stored working directory for the session. The
  /// read must stay bounded and local — a file stat, a small tail read or one
  /// database row — with no process start, no catalog-wide scan and no backend
  /// mutation. Unexpected failures throw so the runtime can log them.
  ///
  /// The default declares that the harness cannot answer cheaply; such a
  /// session is noticed only by a catalog import.
  Future<PluginSessionActivityResult> readSessionActivity({
    required PluginConfig config,
    required Map<String, String> environment,
    required String sessionId,
    required String directory,
  }) async => const PluginSessionActivityUnavailable();

  /// Where this harness keeps its session history on this computer, resolved
  /// from [environment] as the harness resolves it, so Sesori's first run can
  /// offer to read past sessions. Null when the harness keeps none the bridge
  /// can locate, or the store is missing or known to be empty.
  ///
  /// Read whether or not the plugin is started, so it must stay local and
  /// cheap: a path resolution and a look for a first session, with no process
  /// start.
  Future<PluginSessionHistoryStore?> sessionHistoryStore({
    required PluginConfig config,
    required Map<String, String> environment,
  }) async => null;

  /// Installs this plugin's pinned managed runtime into [stateDirectory] and
  /// reports progress.
  ///
  /// Only invoked for plugins whose [managementCapabilities] declare
  /// [PluginControlCapability.install]. Unlike [ensureRuntime] this seam is
  /// allowed to download, verify, extract, and place the managed binary, and
  /// to sweep superseded managed versions after success. It must never touch
  /// files outside the plugin's managed runtime area or start the backend.
  /// Claude Code is the exception: it may only be installed by its vendor's own
  /// installer, which picks the place and the version.
  ///
  /// The plugin may already be running from an older supported managed version
  /// while this install downloads its replacement; [runtimeInUse] reports that
  /// at sweep time so the sweep leaves a live generation's directory alone.
  ///
  /// The stream's final event is terminal: [ProvisionReady] carries the
  /// installed binary path, [ProvisionFailed] a sanitized user-facing message
  /// (no local paths or raw command output). Long phases must observe
  /// [startAborted] at phase boundaries and surface an abort as
  /// [PluginStartAbortedException].
  ///
  /// The default fails: a descriptor that declares the install capability must
  /// override this.
  Stream<RuntimeProvisionProgress> installRuntime({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal startAborted,
    required RuntimeInUseSignal runtimeInUse,
  }) {
    return Stream<RuntimeProvisionProgress>.value(
      ProvisionFailed(message: "$displayName does not support installing a managed runtime."),
    );
  }

  /// Runs the background upgrade that [needsManagedRuntimeUpgrade] asked for,
  /// under the contract of [installRuntime], which it is by default. Claude Code
  /// runs its vendor's updater instead, which may outlive [startAborted].
  Stream<RuntimeProvisionProgress> upgradeRuntime({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
    required StartAbortSignal startAborted,
    required RuntimeInUseSignal runtimeInUse,
  }) => installRuntime(
    config: config,
    processes: processes,
    environment: environment,
    stateDirectory: stateDirectory,
    startAborted: startAborted,
    runtimeInUse: runtimeInUse,
  );

  /// Whether a bridge start should install this plugin's pinned managed runtime
  /// in the background because Sesori already manages an older one.
  ///
  /// Claude Code has no managed runtime: it asks for its vendor's updater when
  /// the copy from Anthropic's installer is older than the plugin's target.
  ///
  /// True only when the plugin can install a managed runtime under [config],
  /// an outdated managed version exists under [stateDirectory], and the
  /// ordinary PATH command is genuinely absent. Every other bounded PATH probe
  /// result declines the upgrade. A machine that has never installed through
  /// Sesori keeps the explicit Install command. This check may probe PATH but
  /// must not mutate a runtime or use the network. The default declines, which
  /// suits every plugin without a managed runtime.
  Future<bool> needsManagedRuntimeUpgrade({
    required PluginConfig config,
    required HostProcessService processes,
    required Map<String, String> environment,
    required String stateDirectory,
  }) async => false;

  /// Resolves an already-present backend runtime and reports progress.
  ///
  /// Runs after setup inspection reports ready and immediately before [start].
  /// It must never download, install, sweep,
  /// or otherwise mutate a runtime. The stream's
  /// final event is terminal: [ProvisionReady] carries the resolved launch path,
  /// which the bridge exposes to [start] via [PluginHost.provisionedRuntimePath];
  /// [ProvisionFailed] is **non-fatal** — the bridge proceeds to [start], which
  /// reports a degraded status rather than terminating a healthy resident bridge.
  ///
  /// Resolution must observe [PluginHost.startAborted] at each phase boundary.
  /// The default emits nothing, which suits remote-server or attach-mode plugins.
  Stream<RuntimeProvisionProgress> ensureRuntime({required PluginHost host}) {
    return const Stream<RuntimeProvisionProgress>.empty();
  }

  /// Starts the plugin and returns its live instance.
  ///
  /// Contract:
  ///
  /// - The bridge holds no cross-instance lock during a start: another bridge
  ///   of the same user may be running or starting. It never abandons a start
  ///   with `Future.timeout` — long-running phases must observe
  ///   [PluginHost.startAborted] at every phase boundary and roll back when
  ///   aborted. An aborted start settles by throwing
  ///   `PluginStartAbortedException` after the rollback.
  /// - On failure, release *everything* acquired (processes, records,
  ///   sockets) before throwing — `PluginStartException` for expected
  ///   failure modes.
  /// - The returned plugin should already be usable; if full readiness is
  ///   established asynchronously, return with status `Starting`/`Degraded`
  ///   and let the status stream report progress.
  Future<BridgePlugin> start(PluginHost host);
}
