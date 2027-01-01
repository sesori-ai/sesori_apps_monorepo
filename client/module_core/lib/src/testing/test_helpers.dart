import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/client/relay_http_client.dart";
import "../api/filesystem_api.dart";
import "../api/project_api.dart";
import "../api/session_api.dart";
import "../api/storage/composer_draft_storage.dart";
import "../api/storage/queued_message_storage.dart";
import "../api/storage/session_launch_storage.dart";
import "../capabilities/relay/bridge_key_lookup.dart";
import "../capabilities/relay/relay_client.dart";
import "../capabilities/relay/relay_device_signer.dart";
import "../capabilities/relay/room_key_record_storage.dart";
import "../capabilities/relay/target_bridge_storage.dart";
import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../capabilities/server_connection/server_connection_config.dart";
import "../capabilities/voice/voice_api.dart";
import "../cubits/bridge_kind/bridge_kind_cubit.dart";
import "../cubits/desktop_restart_offer/desktop_restart_offer_cubit.dart";
import "../cubits/desktop_restart_offer/desktop_restart_offer_state.dart";
import "../cubits/host_update/host_update_cubit.dart";
import "../cubits/host_update/host_update_state.dart";
import "../foundation/models/composer/composer_attachment.dart";
import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../foundation/models/session_options/session_options_request_mode.dart";
import "../foundation/platform/active_bridge_locality.dart";
import "../platform/lifecycle_source.dart";
import "../platform/notification_canceller.dart";
import "../platform/route_source.dart";
import "../platform/url_launcher.dart";
import "../repositories/bridge_repository.dart";
import "../repositories/composer_draft_repository.dart";
import "../repositories/harness_text_draft_repository.dart";
import "../repositories/models/agent_account_switch.dart";
import "../repositories/models/agent_harness_switch.dart";
import "../repositories/models/plugin_discovery_snapshot.dart";
import "../repositories/models/plugin_management_result.dart";
import "../repositories/models/session_options_repository_result.dart";
import "../repositories/page_draft_repository.dart";
import "../repositories/permission_repository.dart";
import "../repositories/plugin_repository.dart";
import "../repositories/project_repository.dart";
import "../repositories/pull_request_watch_repository.dart";
import "../repositories/registered_bridges_store.dart";
import "../repositories/session_launch_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/side_chat_repository.dart";
import "../repositories/todo_note_draft_repository.dart";
import "../routing/app_routes.dart";
import "../services/bridge_settings_service.dart";
import "../services/catalog_rescan_service.dart";
import "../services/feedback_prompt_service.dart";
import "../services/file_reference_open_service.dart";
import "../services/founder_call_service.dart";
import "../services/message_composer_restore_service.dart";
import "../services/models/catalog_rescan_state.dart";
import "../services/models/sesori_agent_loads.dart";
import "../services/models/sesori_chat_match.dart";
import "../services/models/session_activity_info.dart";
import "../services/plugin_management_service.dart";
import "../services/product_analytics_service.dart";
import "../services/registered_bridges_service.dart";
import "../services/selected_computer_service.dart";
import "../services/sesori_agents_service.dart";
import "../services/sesori_ai_write_service.dart";
import "../services/sesori_funnel_analytics_service.dart";
import "../services/session_detail_load_service.dart";
import "../services/session_launch_service.dart";
import "../services/session_viewing_service.dart";
import "../services/sse_event_tracker.dart";

const String? _noString = null;
const int? _noInt = null;
const DateTime? _noDateTime = null;
const AppRouteDef? _noAppRouteDef = null;
const Session? _noSession = null;
const SessionPromptDefaults? _noSessionPromptDefaults = null;

/// A [LifecycleSource] seeded as resumed, for cubits that subscribe to
/// lifecycle. Call [emitState] to drive transitions in tests.
class FakeLifecycleSource() implements LifecycleSource {
  final BehaviorSubject<LifecycleState> _state = BehaviorSubject.seeded(LifecycleState.resumed);

  @override
  ValueStream<LifecycleState> get lifecycleStateStream => _state.stream;

  void emitState(LifecycleState state) => _state.add(state);

  Future<void> close() async {
    if (!_state.isClosed) await _state.close();
  }

  Future<void> dispose() => close();
}

class MockPluginManagementService() extends Mock implements PluginManagementService {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

/// Legacy management support keeps unrelated session tests focused on their
/// existing behavior. Availability tests supply an explicit management stream.
MockPluginManagementService stubbedPluginManagementService() {
  final mock = MockPluginManagementService();
  const result = PluginManagementLoadResult.unsupported();
  final snapshots = Stream.value(result).shareValueSeeded(result);
  when(() => mock.snapshots).thenAnswer((_) => snapshots);
  when(mock.refresh).thenAnswer((_) async {});
  stubSetupCheck(service: mock, onCheck: () {});
  when(mock.onDispose).thenAnswer((_) async {});
  return mock;
}

/// An agent's AI state and write queue whose model and account writes take
/// and whose moves fail, unless the test hands in its own. It holds [read]
/// once that lands, a microtask on; nothing without one. [models] is every
/// harness's catalog.
// ignore: no_slop_linter/prefer_required_named_parameters, tests name only what they check
SesoriAiWrites testAiWrites({
  SesoriAiRead? read,
  List<ProviderInfo> models = const [],
  Future<bool> Function({required AgentModel model})? setModel,
  Future<AgentAccountSwitchOutcome> Function({required String? accountId})? setAccount,
  SesoriHarnessSwitch? move,
}) => SesoriAiWrites(
  read: ({required known}) async => read,
  loadModels: ({required projectId, required pluginId}) async => models,
  setModel: setModel ?? ({required model}) async => true,
  setAccount: setAccount ?? ({required accountId}) async => AgentAccountSwitchOutcome.done,
  move:
      move ??
      ({required pluginId, required model, required accountId}) async =>
          const AgentHarnessSwitchNotDone(outcome: AgentHarnessSwitchOutcome.failed),
)..reload();

/// A [stubbedPluginManagementService] whose snapshot lists harness
/// [pluginId] with the added [accounts].
MockPluginManagementService pluginManagementServiceWithAccounts({
  required String pluginId,
  required List<HarnessAccountSummary> accounts,
}) {
  final mock = stubbedPluginManagementService();
  final result = PluginManagementLoadResult.supported(
    response: PluginManagementResponse(
      snapshotToken: "token",
      bridgeId: "computer-a",
      defaultPluginId: pluginId,
      defaultIdleTimeoutMins: 10,
      plugins: [
        PluginManagementMetadata(
          setup: PluginSetupMetadata(
            id: pluginId,
            displayName: pluginId,
            state: PluginSetupState.ready,
            runtimeVersion: null,
            newerRuntimeVersion: null,
            actionHint: null,
          ),
          runtimeState: PluginRuntimeState.dormant,
          workState: PluginManagementWorkState.idle,
          installActivity: PluginInstallActivity.idle,
          installProgress: null,
          idleTimeoutMins: 10,
          hasIdleTimeoutOverride: false,
          managementCapabilities: const {PluginManagementCapability.accounts},
          mcpScopes: null,
          actionHint: null,
          failureReason: null,
          accounts: accounts,
          accountsSupport: HarnessAccountsSupport.supported,
          accountDefaultName: null,
          accountRemovalNotice: null,
          computerAccountEmail: null,
        ),
      ],
    ),
    refreshError: null,
  );
  final snapshots = Stream.value(result).shareValueSeeded(result);
  when(() => mock.snapshots).thenAnswer((_) => snapshots);
  return mock;
}

/// Answers a harness setup check on [service] by running [onCheck], which may
/// publish the snapshot the inspection finds.
void stubSetupCheck({required MockPluginManagementService service, required void Function() onCheck}) {
  when(() => service.checkSetup(pluginId: any(named: "pluginId"))).thenAnswer((_) async => onCheck());
}

class MockSesoriAgentsService() extends Mock implements SesoriAgentsService;

/// A [MockSesoriAgentsService] that finds no orchestrator chat it can switch
/// the account of, for session tests that do not exercise it.
MockSesoriAgentsService stubbedSesoriAgentsService() {
  final mock = MockSesoriAgentsService();
  when(() => mock.accountSwitchAgentOf(sessionId: any(named: "sessionId"))).thenAnswer((_) => Stream.value(null));
  when(
    () => mock.sesoriChatMatch(sessionId: any(named: "sessionId")),
  ).thenAnswer((_) => Stream.value(SesoriChatMatch.otherSession));
  return mock;
}

class MockBridgeSettingsService() extends Mock implements BridgeSettingsService;

/// A [MockBridgeSettingsService] whose YOLO setting stays off, for session
/// tests that do not exercise it.
MockBridgeSettingsService stubbedBridgeSettingsService() {
  final mock = MockBridgeSettingsService();
  final yoloSettings = BehaviorSubject.seeded(const YoloSettingsResponse(enabled: false));
  when(() => mock.yoloSettings).thenAnswer((_) => yoloSettings.stream);
  when(() => mock.droppedCheckIns).thenAnswer((_) => const Stream.empty());
  return mock;
}

class MockSessionViewingService() extends Mock implements SessionViewingService;

/// A [MockSessionViewingService] with its void methods pre-stubbed, for cubits
/// that declare a viewing session on load/close.
MockSessionViewingService stubbedSessionViewingService() {
  final mock = MockSessionViewingService();
  when(() => mock.setViewingSession(any())).thenReturn(null);
  when(() => mock.clearViewingSession(any())).thenReturn(null);
  return mock;
}

class MockProjectApi() extends Mock implements ProjectApi;

class MockOAuthFlowProvider() extends Mock implements OAuthFlowProvider;

class MockAuthTokenProvider() extends Mock implements AuthTokenProvider;

class MockAuthenticatedHttpApiClient() extends Mock implements AuthenticatedHttpApiClient;

class MockHttpApiClient() extends Mock implements HttpApiClient;

class MockRelayCryptoService() extends Mock implements RelayCryptoService;

class MockRelayClient() extends Mock implements RelayClient;

class MockVoiceApi() extends Mock implements VoiceApi;

class MockSecureStorageRepository() extends Mock implements SecureStorageRepository;

class MockUrlLauncher() extends Mock implements UrlLauncher;

class MockLifecycleSource() extends Mock implements LifecycleSource {
  final BehaviorSubject<LifecycleState> _state = BehaviorSubject.seeded(LifecycleState.resumed);

  @override
  ValueStream<LifecycleState> get lifecycleStateStream => _state.stream;

  void emitState(LifecycleState state) => _state.add(state);
}

class MockFilesystemApi() extends Mock implements FilesystemApi;

class MockFileReferenceOpenService() extends Mock implements FileReferenceOpenService;

class MockMessageComposerRestoreService() extends Mock implements MessageComposerRestoreService;

class MockProjectRepository() extends Mock implements ProjectRepository;

class MockSessionApi() extends Mock implements SessionApi;

class MockSessionRepository() extends Mock implements SessionRepository;

class MockPullRequestWatchRepository() extends Mock implements PullRequestWatchRepository;

class MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

/// String preferences only, kept in [strings].
class InMemoryStringPersister() extends Fake implements PersisterRepository {
  final Map<String, String> strings = {};

  @override
  Future<String?> readString({required StringPersistenceKey key}) async => strings[key.storageKey];

  @override
  Future<void> writeString({required StringPersistenceKey key, required String value}) async =>
      strings[key.storageKey] = value;

  @override
  Future<void> deleteString({required StringPersistenceKey key}) async => strings.remove(key.storageKey);
}

ComposerDraftRepository inMemoryComposerDraftRepository() =>
    composerDraftRepositoryOver(persister: InMemoryStringPersister(), authSession: null);

PageDraftRepository inMemoryPageDraftRepository({required AuthSession authSession}) => PageDraftRepository(
  storage: ComposerDraftStorage(persister: InMemoryStringPersister()),
  authSession: authSession,
);

TodoNoteDraftRepository inMemoryTodoNoteDraftRepository({required AuthSession authSession}) => TodoNoteDraftRepository(
  storage: ComposerDraftStorage(persister: InMemoryStringPersister()),
  authSession: authSession,
);

/// The repository over [persister], for tests that reopen the app.
ComposerDraftRepository composerDraftRepositoryOver({
  required PersisterRepository persister,
  required AuthSession? authSession,
}) {
  final connectionService = MockConnectionService();
  when(() => connectionService.events).thenAnswer((_) => const Stream.empty());
  return ComposerDraftRepository(
    storage: ComposerDraftStorage(persister: persister),
    queuedMessages: QueuedMessageStorage(persister: persister),
    authSession: authSession ?? FakeAuthSession(initialState: const AuthState.initial()),
    connectionService: connectionService,
  );
}

SessionLaunchRepository inMemorySessionLaunchRepository() => SessionLaunchRepository(storage: SessionLaunchStorage());

/// A launch service over [launchRepository] whose own sends go to an unstubbed
/// mock, for tests that drive launches through the repository.
SessionLaunchService inMemorySessionLaunchService({required SessionLaunchRepository launchRepository}) =>
    SessionLaunchService(
      sessionRepository: MockSessionRepository(),
      launchRepository: launchRepository,
      feedbackPromptService: FakeFeedbackPromptService(),
      productAnalyticsService: MockProductAnalyticsService(),
      authSession: FakeAuthSession(initialState: const AuthState.initial()),
    );

/// A launch service with no launches, for widget tests that render a list
/// with launching rows.
SessionLaunchService idleSessionLaunchService() =>
    inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository());

class MockBridgeRepository() extends Mock implements BridgeRepository;

class MockPluginRepository() extends Mock implements PluginRepository;

MockPluginRepository stubbedPluginRepository({
  List<PluginMetadata> plugins = const <PluginMetadata>[],
  bool supportsFileUploads = false,
  bool supportsSideQuestions = false,
}) {
  final mock = MockPluginRepository();
  when(mock.listPlugins).thenAnswer(
    (_) async => ApiResponse.success(
      PluginDiscoverySnapshot(
        bridgeId: "bridge-test",
        supportsSessionOptions: true,
        supportsFileUploads: supportsFileUploads,
        supportsSideQuestions: supportsSideQuestions,
        plugins: plugins,
      ),
    ),
  );
  return mock;
}

class MockRegisteredBridgesStore() extends Mock implements RegisteredBridgesStore;

class MockRegisteredBridgesService() extends Mock implements RegisteredBridgesService {
  final BehaviorSubject<List<BridgeSummary>> _bridges = BehaviorSubject.seeded(const []);

  @override
  ValueStream<List<BridgeSummary>> get bridges => _bridges.stream;

  void emitBridges({required List<BridgeSummary> bridges}) => _bridges.add(bridges);
}

class MockFailureReporter() extends Mock implements FailureReporter;

class MockFounderCallService() extends Mock implements FounderCallService;

/// Takes the transcripts session pages show Sesori's funnel, and reports
/// nothing.
class FakeSesoriFunnelAnalyticsService() extends Fake implements SesoriFunnelAnalyticsService {
  @override
  void observeTranscript({
    required String sessionId,
    required List<MessageWithParts> messages,
    required bool isIdle,
  }) {}
}

/// Records what the automatic rating prompt was told, without storing anything.
class FakeFeedbackPromptService() extends Fake implements FeedbackPromptService {
  final StreamController<void> promptsController = StreamController<void>.broadcast();
  final List<String> _failedSessions = [];
  final List<String> _stoppedSessions = [];
  final List<String> _refusedStops = [];
  final List<String> _requestedSessions = [];
  int _showChecks = 0;
  int _yesAnswers = 0;

  /// The session of each recorded failure, in order.
  List<String> get failedSessions => List.unmodifiable(_failedSessions);

  /// The session of each recorded user stop, in order.
  List<String> get stoppedSessions => List.unmodifiable(_stoppedSessions);

  /// The session of each accepted message, in order.
  List<String> get requestedSessions => List.unmodifiable(_requestedSessions);

  /// The session of each stop refused without changing anything, in order.
  List<String> get refusedStops => List.unmodifiable(_refusedStops);
  int get yesAnswers => _yesAnswers;

  @override
  Stream<void> get prompts => promptsController.stream;

  @override
  Future<void> recordFailure({required String sessionId}) async => _failedSessions.add(sessionId);

  @override
  Future<void> recordYes() async => _yesAnswers++;

  /// How often the Inbox asked for a due showing.
  int get showChecks => _showChecks;

  @override
  Future<void> showIfDue() async => _showChecks++;

  @override
  void recordRequest({required String sessionId}) => _requestedSessions.add(sessionId);

  @override
  void recordUserStop({required String sessionId}) => _stoppedSessions.add(sessionId);

  @override
  void recordUserStopRefused({required String sessionId}) => _refusedStops.add(sessionId);
}

class MockConnectionService() extends Mock implements ConnectionService {
  this {
    when(() => currentStatus).thenReturn(const ConnectionStatus.disconnected());
  }

  final StreamController<void> _dataMayBeStale = StreamController<void>.broadcast();
  final StreamController<BridgePresenceMessage> _bridgePresence = StreamController<BridgePresenceMessage>.broadcast();

  @override
  Stream<void> get dataMayBeStale => _dataMayBeStale.stream;

  void emitDataMayBeStale() => _dataMayBeStale.add(null);

  @override
  Stream<BridgePresenceMessage> get bridgePresence => _bridgePresence.stream;

  void emitBridgePresence({required String bridgeId, required bool online}) =>
      _bridgePresence.add(BridgePresenceMessage(bridgeId: bridgeId, online: online));
}

class MockRouteSource({
  AppRouteDef? initialRoute = _noAppRouteDef,
  @override var String? currentLocation = _noString,
}) extends Mock implements RouteSource {
  final BehaviorSubject<AppRouteDef?> _currentRoute = BehaviorSubject.seeded(initialRoute);

  @override
  ValueStream<AppRouteDef?> get currentRouteStream => _currentRoute.stream;

  AppRouteDef? get currentRoute => _currentRoute.value;

  void emitRoute(AppRouteDef? route) => _currentRoute.add(route);

  Future<void> dispose() async {
    if (!_currentRoute.isClosed) await _currentRoute.close();
  }
}

class MockSseEventTracker() extends Mock implements SseEventTracker {
  final BehaviorSubject<Map<String, Map<String, SessionActivityInfo>>> _sessionActivity = BehaviorSubject.seeded(
    const {},
  );
  final BehaviorSubject<Map<String, int>> _projectTimestampUpdates = BehaviorSubject.seeded(const {});

  @override
  ValueStream<Map<String, Map<String, SessionActivityInfo>>> get sessionActivity => _sessionActivity.stream;

  @override
  Map<String, Map<String, SessionActivityInfo>> get currentSessionActivity => _sessionActivity.value;

  @override
  ValueStream<Map<String, int>> get projectTimestampUpdates => _projectTimestampUpdates.stream;

  @override
  Map<String, int> get currentProjectTimestampUpdates => _projectTimestampUpdates.value;

  void emitSessionActivity(Map<String, Map<String, SessionActivityInfo>> activity) => _sessionActivity.add(activity);

  void emitProjectTimestampUpdate(Map<String, int> update) => _projectTimestampUpdates.add(update);

  @override
  Future<void> onDispose() async {
    await Future.wait([
      if (!_sessionActivity.isClosed) _sessionActivity.close(),
      if (!_projectTimestampUpdates.isClosed) _projectTimestampUpdates.close(),
    ]);
  }
}

class FakeUri() extends Fake implements Uri;

T _namedArgument<T>({required Invocation invocation, required Symbol name}) {
  final value = invocation.namedArguments[name];
  if (value is T) return value;
  throw StateError(
    "Named argument ${name.toString()} must be ${T.toString()}, got ${value.runtimeType.toString()}",
  );
}

void delegateSessionRepository({
  required MockSessionRepository repository,
  required MockSessionRepository source,
  required MockSessionApi optionsSource,
}) {
  when(
    () => repository.abortSession(
      computer: any(named: "computer"),
      sessionId: any(named: "sessionId"),
      subAgents: any(named: "subAgents"),
    ),
  ).thenAnswer(
    (invocation) => source.abortSession(
      computer: _namedArgument<OnlyComputer>(invocation: invocation, name: #computer),
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
      subAgents: _namedArgument<SessionAbortSubAgentPolicy>(invocation: invocation, name: #subAgents),
    ),
  );
  when(
    () => repository.replyToQuestion(
      computer: any(named: "computer"),
      requestId: any(named: "requestId"),
      sessionId: any(named: "sessionId"),
      answers: any(named: "answers"),
    ),
  ).thenAnswer(
    (invocation) => source.replyToQuestion(
      computer: _namedArgument<OnlyComputer>(invocation: invocation, name: #computer),
      requestId: _namedArgument<String>(invocation: invocation, name: #requestId),
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
      answers: _namedArgument<List<ReplyAnswer>>(invocation: invocation, name: #answers),
    ),
  );
  when(
    () => repository.rejectQuestion(
      computer: any(named: "computer"),
      requestId: any(named: "requestId"),
      sessionId: any(named: "sessionId"),
    ),
  ).thenAnswer(
    (invocation) => source.rejectQuestion(
      computer: _namedArgument<OnlyComputer>(invocation: invocation, name: #computer),
      requestId: _namedArgument<String>(invocation: invocation, name: #requestId),
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
    ),
  );
  when(
    () => repository.getMessages(
      sessionId: any(named: "sessionId"),
      limit: any(named: "limit"),
      before: any(named: "before"),
      storedOnly: any(named: "storedOnly"),
    ),
  ).thenAnswer(
    (invocation) => source.getMessages(
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
      limit: _namedArgument<int?>(invocation: invocation, name: #limit),
      before: _namedArgument<int?>(invocation: invocation, name: #before),
      storedOnly: _namedArgument<bool>(invocation: invocation, name: #storedOnly),
    ),
  );
  when(
    () => repository.getPendingQuestions(sessionId: any(named: "sessionId")),
  ).thenAnswer(
    (invocation) => source.getPendingQuestions(
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
    ),
  );
  when(
    () => repository.getPendingPermissions(sessionId: any(named: "sessionId")),
  ).thenAnswer(
    (invocation) => source.getPendingPermissions(
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
    ),
  );
  when(
    () => repository.getQueuedPrompts(sessionId: any(named: "sessionId")),
  ).thenAnswer((_) async => ApiResponse.success(const QueuedPromptResponse(data: <QueuedSessionPrompt>[])));
  when(
    () => repository.getChildren(
      computer: any(named: "computer"),
      sessionId: any(named: "sessionId"),
    ),
  ).thenAnswer(
    (invocation) => source.getChildren(
      computer: _namedArgument<OnlyComputer>(invocation: invocation, name: #computer),
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
    ),
  );
  when(() => repository.getSessionStatuses()).thenAnswer((_) => source.getSessionStatuses());
  delegateSessionOptionsRepository(repository: repository, source: optionsSource);
  when(
    () => repository.sendMessage(
      computer: any(named: "computer"),
      promptId: any(named: "promptId"),
      attachments: any(named: "attachments"),
      sessionId: any(named: "sessionId"),
      text: any(named: "text"),
      agent: any(named: "agent"),
      model: any(named: "model"),
      variant: any(named: "variant"),
      fastMode: any(named: "fastMode"),
      command: any(named: "command"),
      commandSource: any(named: "commandSource"),
    ),
  ).thenAnswer(
    (invocation) => source.sendMessage(
      computer: _namedArgument<OnlyComputer>(invocation: invocation, name: #computer),
      promptId: "prompt-1",
      attachments: _namedArgument<List<ComposerAttachment>>(invocation: invocation, name: #attachments),
      sessionId: _namedArgument<String>(invocation: invocation, name: #sessionId),
      text: _namedArgument<String>(invocation: invocation, name: #text),
      agent: _namedArgument<String?>(invocation: invocation, name: #agent),
      model: _namedArgument<PromptModel?>(invocation: invocation, name: #model),
      variant: _namedArgument<SessionVariant?>(invocation: invocation, name: #variant),
      fastMode: _namedArgument<bool>(invocation: invocation, name: #fastMode),
      command: _namedArgument<String?>(invocation: invocation, name: #command),
      commandSource: _namedArgument<CommandSource?>(invocation: invocation, name: #commandSource),
    ),
  );
}

/// Adapts tests that stub the three legacy option API calls to the aggregate
/// repository seam used by the modern client flow.
void delegateSessionOptionsRepository({
  required MockSessionRepository repository,
  required MockSessionApi source,
}) {
  Future<SessionOptionsRepositoryResult> loadOptions(Invocation invocation) async {
    final projectId = _namedArgument<String>(invocation: invocation, name: #projectId);
    final pluginId = _namedArgument<String>(invocation: invocation, name: #pluginId);
    final (agents, providers, commands) = await (
      source.listAgents(projectId: projectId, pluginId: pluginId),
      source.listProviders(projectId: projectId, pluginId: pluginId),
      source.listCommands(projectId: projectId, pluginId: pluginId),
    ).wait;
    return switch ((agents, providers, commands)) {
      (
        SuccessResponse(data: final agentData),
        SuccessResponse(data: final providerData),
        SuccessResponse(data: final commandData),
      ) =>
        SessionOptionsRepositoryAvailable(
          isStale: false,
          catalog: SessionOptionsCatalog(
            agents: agentData.agents,
            providers: providerData.items,
            providersConnectedOnly: providerData.connectedOnly,
            commands: commandData.items,
            lastUsedPromptDefaults: null,
          ),
        ),
      (ErrorResponse(:final error), _, _) => SessionOptionsRepositoryFailure(error: error),
      (_, ErrorResponse(:final error), _) => SessionOptionsRepositoryFailure(error: error),
      (_, _, ErrorResponse(:final error)) => SessionOptionsRepositoryFailure(error: error),
    };
  }

  when(
    () => repository.loadSessionOptions(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
      mode: any(named: "mode"),
    ),
  ).thenAnswer(loadOptions);
}

void stubSessionRepositoryGetSession({
  required MockSessionRepository repository,
  required String sessionId,
  Session? session = _noSession,
}) {
  when(() => repository.getSession(sessionId: sessionId)).thenAnswer(
    (_) async => ApiResponse.success(session ?? testSession(id: sessionId)),
  );
}

void registerCoreFallbackValues() {
  registerFallbackValue(const OnlyComputer(bridgeId: null));
  registerFallbackValue(const ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: null));
  registerFallbackValue(FakeUri());
  registerFallbackValue(StackTrace.empty);
  registerFallbackValue(testSession());
  registerFallbackValue(SessionAbortSubAgentPolicy.stop);
  registerFallbackValue(const ProductAnalyticsEvent.analyticsSchemaReady());
  registerFallbackValue(AccountStatus.existing);
  registerFallbackValue(SessionOptionsRequestMode.dynamic);
  registerFallbackValue(DateTime.utc(2026));
  registerFallbackValue(Duration.zero);
  registerFallbackValue(const <ComposerAttachment>[]);
}

ProjectSummary testProjectSummary({
  String? id = _noString,
  String? path = _noString,
  String? name = _noString,
}) {
  return ProjectSummary.fromJson({
    "id": id ?? "project-1",
    "path": path ?? "/home/user/my-project",
    "name": name,
    "time": {
      "created": 1700000000000,
      "updated": 1700000000000,
    },
  });
}

/// A minimal session for const state fixtures that do not care which one.
const Session testConstSession = Session(
  approvalOverride: null,
  autoContinuation: null,
  branchName: null,
  id: "session-1",
  pluginId: "plugin-1",
  projectID: "project-1",
  directory: "/project",
  parentID: null,
  title: null,
  time: null,
  promptDefaults: null,
  lastUserActivityAt: null,
  unseen: false,
  pinOrder: null,
  scheduledTask: null,
  interruption: null,
  forkedFrom: null,
  accountId: null,
);

// ignore: no_slop_linter/prefer_required_named_parameters, tests name only what they check
Session testSession({
  String? id = _noString,
  String? title = _noString,
  String? parentID = _noString,
  int? createdAt = _noInt,
  int? updatedAt = _noInt,
  DateTime? archivedAt = _noDateTime,
  SessionPromptDefaults? promptDefaults = _noSessionPromptDefaults,
  bool unseen = false,
  int? lastUserActivityAt = _noInt,
  String pluginId = "plugin-1",
  String? branchName = _noString,
  int? pinOrder,
}) {
  return Session(
    approvalOverride: null,
    pinOrder: pinOrder,
    autoContinuation: null,
    branchName: branchName,
    id: id ?? "session-1",
    pluginId: pluginId,
    projectID: "project-1",
    directory: "/home/user/my-project",
    parentID: parentID,
    title: title,
    time: SessionTime(
      created: createdAt ?? 1700000000000,
      updated: updatedAt ?? 1700000000000,
      archived: archivedAt?.millisecondsSinceEpoch,
    ),
    promptDefaults: promptDefaults,
    unseen: unseen,
    lastUserActivityAt: lastUserActivityAt,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );
}

HealthResponse testHealthResponse() {
  return const HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false);
}

/// A [BridgeKindCubit] whose bridge last reported [kind], or no bridge when
/// [kind] is null.
BridgeKindCubit testBridgeKindCubit({required BridgeKind? kind}) {
  final health = switch (kind) {
    null => null,
    final kind => HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false, bridgeKind: kind),
  };
  final connectionService = MockConnectionService();
  when(() => connectionService.lastHealth).thenAnswer((_) => BehaviorSubject<HealthResponse?>.seeded(health));
  return BridgeKindCubit(connectionService: connectionService);
}

class MockDesktopRestartOfferCubit() extends Mock implements DesktopRestartOfferCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

/// A [DesktopRestartOfferCubit] that stays at [state].
DesktopRestartOfferCubit testDesktopRestartOfferCubit({required DesktopRestartOfferState state}) {
  final cubit = MockDesktopRestartOfferCubit();
  when(() => cubit.state).thenReturn(state);
  when(() => cubit.stream).thenAnswer((_) => const Stream.empty());
  when(() => cubit.isClosed).thenReturn(false);
  when(cubit.close).thenAnswer((_) async {});
  return cubit;
}

class MockHostUpdateCubit() extends Mock implements HostUpdateCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

/// A [HostUpdateCubit] that stays at [state].
HostUpdateCubit testHostUpdateCubit({required HostUpdateState state}) {
  final cubit = MockHostUpdateCubit();
  when(() => cubit.state).thenReturn(state);
  when(() => cubit.stream).thenAnswer((_) => const Stream.empty());
  when(() => cubit.isClosed).thenReturn(false);
  when(cubit.close).thenAnswer((_) async {});
  return cubit;
}

BridgeSummary testBridgeSummary({
  String? id = _noString,
  String? name = _noString,
  String hostname = "test-macbook",
  DateTime? addedAt = _noDateTime,
  DateTime? lastSeenAt = _noDateTime,
  BridgeRegistrationStatus status = BridgeRegistrationStatus.active,
}) {
  return BridgeSummary(
    id: id ?? "br_test1234",
    name: name ?? "test-macbook",
    hostname: hostname,
    platform: BridgePlatform.macos,
    status: status,
    addedAt: addedAt ?? DateTime.utc(2026, 1, 1),
    lastSeenAt: lastSeenAt,
    kind: null,
    identityKey: null,
  );
}

CommandInfo testCommandInfo({
  String name = "review",
  String template = "/review {{file}}",
}) {
  return CommandInfo(
    name: name,
    template: template,
    hints: const ["Optional arguments"],
    description: "Run $name",
    agent: null,
    model: null,
    provider: null,
    source: CommandSource.command,
    subtask: false,
  );
}

class MockPermissionRepository() extends Mock implements PermissionRepository;

class MockNotificationCanceller() extends Mock implements NotificationCanceller;

class MockRelayHttpApiClient() extends Mock implements RelayHttpApiClient;

class MockAuthSession() extends Mock implements AuthSession;

class MockSideChatRepository() extends Mock implements SideChatRepository;

class MockSessionDetailLoadService() extends Mock implements SessionDetailLoadService {
  this {
    when(
      () => countSideChats(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
      ),
    ).thenAnswer((_) async => 0);
    when(() => loadMetadata(sessionId: any(named: "sessionId"))).thenAnswer(
      (invocation) async => SessionDetailMetadataLoadResult.found(
        session: testSession(
          id: switch (invocation.namedArguments[#sessionId]) {
            final String id => id,
            _ => throw StateError("Missing test session id"),
          },
        ),
      ),
    );
  }
}

class MockRoomKeyRecordStorage() extends Mock implements RoomKeyRecordStorage;

class MockRelayDeviceSigner() extends Mock implements RelayDeviceSigner;

class MockBridgeKeyLookup() extends Mock implements BridgeKeyLookup;

/// In-memory [TargetBridgeStorage]; [stored] is the persisted target.
class FakeTargetBridgeStorage() implements TargetBridgeStorage {
  String? _stored;

  String? get stored => _stored;

  @override
  Future<String?> read() async => _stored;

  @override
  Future<void> write({required String bridgeId}) async => _stored = bridgeId;

  @override
  Future<void> clear() async => _stored = null;
}

/// [SelectedComputerService] with no known target computer.
class FakeSelectedComputerService() implements SelectedComputerService {
  @override
  Future<String?> targetBridgeId() async => null;

  @override
  Future<void> ensureInitialTarget({required String? localBridgeId}) async {}

  @override
  bool followingLeavesComputer({required String bridgeId}) => false;

  @override
  Future<void> followLocalComputer({required String bridgeId}) async {}

  @override
  void forgetPick() {}

  @override
  Future<void> select({required String bridgeId, required ComputerSwitchSource source}) async {}

  @override
  Future<String?> leaveRemoved({required String bridgeId, required bool wasCurrent}) async => null;

  @override
  String? get goneTargetId => null;

  @override
  Future<void> leaveGone() async {}

  @override
  Stream<String?> get leftGone => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

/// [ActiveBridgeLocality] of a surface that supervises no bridge.
class const FakeActiveBridgeLocality() implements ActiveBridgeLocality {
  @override
  bool isLocalBridge({required String bridgeId}) => false;

  @override
  String? get localBridgeId => null;

  @override
  Stream<String?> get localBridgeIdStream => const Stream.empty();
}

MessageWithParts testMessageWithParts({String? id = _noString}) {
  final messageId = id ?? "msg-1";
  return MessageWithParts(
    info: Message.assistant(
      id: messageId,
      sessionID: "session-1",
      agent: null,
      modelID: null,
      providerID: null,
      sender: MessageSender.agent,
      time: null,
      notice: null,
    ),
    parts: [
      MessagePart.text(
        id: "part-1",
        sessionID: "session-1",
        messageID: messageId,
        text: "Hello, world!",
      ),
    ],
  );
}

SesoriQuestionAsked testSseQuestionAsked() => const SesoriQuestionAsked(
  id: "question-1",
  sessionID: "session-1",
  displaySessionId: null,
  questions: [
    QuestionInfo(
      question: "Which option would you like?",
      header: "Please choose",
      options: [
        QuestionOption(label: "Yes", description: "Proceed"),
        QuestionOption(label: "No", description: "Cancel"),
      ],
    ),
  ],
);

PendingQuestion testPendingQuestion() => const PendingQuestion(
  id: "question-1",
  sessionID: "session-1",
  displaySessionId: null,
  questions: [
    QuestionInfo(
      question: "Which option would you like?",
      header: "Please choose",
      options: [
        QuestionOption(label: "Yes", description: "Proceed"),
        QuestionOption(label: "No", description: "Cancel"),
      ],
    ),
  ],
);

AgentInfo testAgentInfo() => const AgentInfo(
  name: "coder",
  description: "A coding assistant",
  model: null,
  mode: AgentMode.primary,
);

ProviderListResponse testProviderListResponse() => const ProviderListResponse(
  connectedOnly: false,
  items: [
    ProviderInfo(
      id: "anthropic",
      name: "Anthropic",
      defaultModelID: "claude-3-5-sonnet",
      models: {
        "claude-3-5-sonnet": ProviderModel(
          fastMode: null,
          id: "claude-3-5-sonnet",
          providerID: "anthropic",
          name: "Claude 3.5 Sonnet",
          variants: ["xhigh"],
          defaultVariant: null,
          family: null,
          releaseDate: null,
        ),
      },
    ),
    testSecondProvider,
  ],
);

/// A second provider makes a catalog OpenCode-shaped rather than
/// orbit-shaped, so touch composers keep the model and effort pills.
const ProviderInfo testSecondProvider = ProviderInfo(
  id: "openai",
  name: "OpenAI",
  defaultModelID: "gpt-test",
  models: {
    "gpt-test": ProviderModel(
      fastMode: null,
      id: "gpt-test",
      providerID: "openai",
      name: "GPT Test",
      variants: [],
      defaultVariant: null,
      family: null,
      releaseDate: null,
    ),
  },
);

AuthUser testAuthUser() => const AuthUser(
  id: "user-1",
  provider: AuthProvider.github,
  providerUserId: "12345678",
  providerUsername: "testuser",
  email: null,
);

/// In-memory [AuthSession] whose state can be driven from a test.
class FakeAuthSession({required AuthState initialState}) implements AuthSession {
  final BehaviorSubject<AuthState> _authStates = BehaviorSubject<AuthState>.seeded(initialState);

  @override
  ValueStream<AuthState> get authStateStream => _authStates.stream;

  @override
  AuthState get currentState => _authStates.value;

  void emit(AuthState state) => _authStates.add(state);

  Future<void> dispose() async {
    await _authStates.close();
  }

  @override
  Future<AuthUser?> getCurrentUser() async => null;

  @override
  Future<bool> hasLocallyValidSession() async => false;

  @override
  void forgetPendingLocalSessionReads() {}

  @override
  Future<AuthProvider?> lastSignedInProvider() async => null;

  @override
  Future<void> invalidateAllSessions() async {}

  @override
  Future<void> logoutCurrentDevice() async {}

  int _replacedAccountClearedCount = 0;
  int get replacedAccountClearedCount => _replacedAccountClearedCount;

  @override
  Future<void> confirmReplacedAccountCleared() async => _replacedAccountClearedCount++;

  @override
  Future<void> clearDeletedAccount({required String userId}) async {}

  @override
  Future<bool> restoreSession() async => false;

  @override
  Future<bool> restoreLocalSession() async => false;

  @override
  Future<AuthLoginResult> loginWithEmail({required String email, required String password}) async {
    throw UnimplementedError();
  }

  @override
  Future<AuthLoginResult> loginWithApple({required String idToken, required String nonce}) async {
    throw UnimplementedError();
  }
}

/// A [CatalogRescanService] a test drives directly.
///
/// The real service owns a whole operation lifecycle; a consumer only cares
/// that it publishes state, announces committed catalog changes, and accepts
/// a start, so this exposes exactly those.
class FakeCatalogRescanService() implements CatalogRescanService {
  final BehaviorSubject<CatalogRescanState> _state = BehaviorSubject.seeded(
    const CatalogRescanState.idle(),
  );
  final StreamController<void> _catalogChanged = StreamController<void>.broadcast(sync: true);

  int _startAllCalls = 0;

  int get startAllCalls => _startAllCalls;

  @override
  ValueStream<CatalogRescanState> get state => _state.stream;

  @override
  Stream<void> get catalogChanged => _catalogChanged.stream;

  @override
  Future<void> startAll() async => _startAllCalls++;

  /// Publishes [next] as the current scan state.
  void emit(CatalogRescanState next) => _state.add(next);

  /// Announces that an import committed a durable catalog change.
  void emitCatalogChanged() => _catalogChanged.add(null);

  /// Closes both streams. Named to match `Disposable`, because `get_it` calls
  /// it on reset and every widget test that registers this fake goes through
  /// that path.
  @override
  Future<void> onDispose() async {
    if (_state.isClosed) return;
    await _state.close();
    await _catalogChanged.close();
  }
}

/// The store of unsaved harness texts, with nothing in it and nobody signing out.
HarnessTextDraftRepository textDraftsForTest() =>
    HarnessTextDraftRepository(authSession: FakeAuthSession(initialState: const AuthState.unauthenticated()));
