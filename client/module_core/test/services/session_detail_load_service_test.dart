import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/foundation/models/session_options/session_options_request_mode.dart";
import "package:sesori_dart_core/src/foundation/models/side_question_availability.dart";
import "package:sesori_dart_core/src/repositories/models/session_options_repository_result.dart";
import "package:sesori_dart_core/src/services/session_detail_load_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  const connectedStatus = ConnectionStatus.connected(
    config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
    health: HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false),
  );

  setUpAll(registerAllFallbackValues);

  group("SessionDetailLoadService", () {
    late MockSessionRepository repository;
    late MockPluginRepository pluginRepository;
    late MockConnectionService connectionService;
    late BehaviorSubject<ConnectionStatus> connectionStatus;
    late SessionDetailLoadService service;

    setUp(() {
      repository = MockSessionRepository();
      pluginRepository = stubbedPluginRepository(
        plugins: const [
          PluginMetadata(
            id: "plugin-1",
            displayName: "Plugin One",
            isDefault: true,
            state: PluginLifecycleState.ready,
            actionHint: null,
            failureBlock: null,
            mcpScopes: null,
            supportsPromptAttachments: true,
            failureReason: null,
            sessionBranching: {SessionBranchingOperation.rewind},
          ),
        ],
      );
      connectionService = MockConnectionService();
      connectionStatus = BehaviorSubject<ConnectionStatus>.seeded(const ConnectionStatus.disconnected());
      service = SessionDetailLoadService(
        repository: repository,
        pluginRepository: pluginRepository,
        sideChatRepository: MockSideChatRepository(),
        connectionService: connectionService,
      );

      when(() => connectionService.status).thenAnswer((_) => connectionStatus);
      when(() => connectionService.currentStatus).thenAnswer((_) => connectionStatus.value);
    });

    tearDown(() async {
      await connectionStatus.close();
    });

    test("a harness that declares only fork offers no edit", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      service = SessionDetailLoadService(
        repository: repository,
        pluginRepository: stubbedPluginRepository(
          plugins: const [
            PluginMetadata(
              id: "plugin-1",
              displayName: "Plugin One",
              isDefault: true,
              state: PluginLifecycleState.ready,
              actionHint: null,
              failureBlock: null,
              mcpScopes: null,
              supportsPromptAttachments: true,
              failureReason: null,
              sessionBranching: {SessionBranchingOperation.fork},
            ),
          ],
        ),
        sideChatRepository: MockSideChatRepository(),
        connectionService: connectionService,
      );

      final result = await _load(service: service, projectId: "project-1");

      final snapshot = (result as SessionDetailLoadResultLoaded).snapshot;
      expect(snapshot.supportsRewind, isFalse);
    });

    test("leaves statuses unknown when their read fails or skips the session's harness", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      Future<Map<String, SessionStatus>?> statusesAfter(ApiResponse<SessionStatusResponse> response) async {
        when(() => repository.getSessionStatuses(computer: const ConnectedComputer()))
            .thenAnswer((_) async => response);
        final result = await _load(service: service, projectId: "project-1");
        return (result as SessionDetailLoadResultLoaded).snapshot.statuses;
      }

      expect(await statusesAfter(ApiResponse.error(ApiError.generic())), isNull);
      expect(
        await statusesAfter(
          ApiResponse.success(const SessionStatusResponse(statuses: {}, unavailablePluginIds: ["plugin-1"])),
        ),
        isNull,
      );
      expect(
        await statusesAfter(
          ApiResponse.success(const SessionStatusResponse(statuses: {}, unavailablePluginIds: ["another"])),
        ),
        isEmpty,
      );
    });

    test("load returns exactly one typed outcome without emitting ui state", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      final loaded = result as SessionDetailLoadResultLoaded;
      expect(loaded.snapshot.messages, hasLength(1));
      expect(loaded.snapshot.agents, hasLength(1));
      expect(loaded.snapshot.providerData?.items, hasLength(1));
      expect(loaded.snapshot.commands, hasLength(1));
      expect(loaded.snapshot.canonicalSessionTitle, "Canonical title");
      expect(loaded.snapshot.isArchived, isFalse);
      expect(loaded.snapshot.supportsPromptAttachments, isTrue);
      expect(loaded.snapshot.supportsRewind, isTrue);
      verify(() => pluginRepository.listPlugins()).called(1);
      verify(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      ).called(1);
      verifyNever(
        () => repository.loadLegacySessionOptions(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      );
    });

    test("initial load keeps the transcript available when provider authentication is required", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      when(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      ).thenAnswer(
        (_) async => const SessionOptionsRepositoryAuthenticationRequired(
          actionHint: "Authenticate locally.",
        ),
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      final snapshot = (result as SessionDetailLoadResultLoaded).snapshot;
      expect(snapshot.messages, hasLength(1));
      expect(snapshot.agents, isEmpty);
      expect(snapshot.providerData, isNull);
      expect(snapshot.commands, isEmpty);
    });

    test("replayed prompt defaults override parallel session metadata", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      const refreshed = SessionPromptDefaults(
        agent: "build",
        model: AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: "high"),
      );
      stubSessionRepositoryGetSession(
        repository: repository,
        sessionId: "session-1",
        session: testSession(
          promptDefaults: const SessionPromptDefaults(
            agent: "old-agent",
            model: AgentModel(providerID: "old-provider", modelID: "old-model", variant: "low"),
          ),
        ),
      );
      when(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts()],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: refreshed,
            cannotContinueMessage: null,
          ),
        ),
      );

      final result = await _load(service: service, projectId: "project-1");

      expect((result as SessionDetailLoadResultLoaded).snapshot.promptDefaults, refreshed);
    });

    test("legacy fallback preserves successful options when one request fails", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      final catalog = _sessionOptionsCatalog();
      when(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      ).thenAnswer(
        (_) async => const SessionOptionsRepositoryUnsupported(),
      );
      final error = ApiError.generic();
      when(
        () => repository.loadLegacySessionOptions(projectId: "project-1", pluginId: "plugin-1"),
      ).thenAnswer(
        (_) async => LegacySessionOptionsRepositoryPartial(
          catalog: SessionOptionsCatalog(
            agents: catalog.agents,
            providers: catalog.providers,
            providersConnectedOnly: catalog.providersConnectedOnly,
            commands: const <CommandInfo>[],
            lastUsedPromptDefaults: null,
          ),
          errors: [LegacySessionOptionError(source: LegacySessionOptionSource.commands, error: error)],
        ),
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      final snapshot = (result as SessionDetailLoadResultLoaded).snapshot;
      expect(snapshot.agents, hasLength(1));
      expect(snapshot.providerData?.items, hasLength(1));
      expect(snapshot.commands, isEmpty);
    });

    test("the initial snapshot requests only the newest page", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);

      await _load(service: service, projectId: "project-1");

      // A long transcript would otherwise ship in full on every open,
      // reconnect, and reload.
      verify(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: SessionDetailLoadService.initialPageSize,
          before: null,
          storedOnly: false,
        ),
      ).called(1);
    });

    test("plugin discovery failure leaves attachments unresolved without failing the transcript", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      when(() => pluginRepository.listPlugins()).thenAnswer(
        (_) async => ApiResponse.error(ApiError.generic()),
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      expect((result as SessionDetailLoadResultLoaded).snapshot.supportsPromptAttachments, isNull);
      expect(result.snapshot.supportsFileUploads, isNull);
      expect(result.snapshot.supportsRewind, isFalse);
      expect(result.snapshot.offersSessionMcp, isTrue);
    });

    test("load offers session MCP only when the harness answers it, or did not say", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      final cases = <({Set<McpScopeKind>? scopes, bool offered})>[
        (scopes: const {}, offered: false),
        (scopes: const {McpScopeKind.harness, McpScopeKind.project}, offered: false),
        (scopes: const {McpScopeKind.project, McpScopeKind.session}, offered: true),
        // An older bridge does not report scopes.
        (scopes: null, offered: true),
      ];
      for (final (:scopes, :offered) in cases) {
        service = SessionDetailLoadService(
          repository: repository,
          pluginRepository: stubbedPluginRepository(
            plugins: [
              PluginMetadata(
                id: "plugin-1",
                displayName: "Plugin One",
                isDefault: true,
                state: PluginLifecycleState.ready,
                actionHint: null,
                failureBlock: null,
                mcpScopes: scopes,
                failureReason: null,
              ),
            ],
          ),
          sideChatRepository: MockSideChatRepository(),
          connectionService: connectionService,
        );

        final result = await _load(service: service, projectId: "project-1");

        expect((result as SessionDetailLoadResultLoaded).snapshot.offersSessionMcp, offered, reason: "$scopes");
      }
    });

    test("load offers session MCP for a harness missing from the listing", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      service = SessionDetailLoadService(
        repository: repository,
        pluginRepository: stubbedPluginRepository(plugins: const []),
        sideChatRepository: MockSideChatRepository(),
        connectionService: connectionService,
      );

      final result = await _load(service: service, projectId: "project-1");

      expect((result as SessionDetailLoadResultLoaded).snapshot.offersSessionMcp, isTrue);
    });

    test("load reads the bridge's file upload capability from the same plugin listing", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      pluginRepository = stubbedPluginRepository(
        plugins: const [
          PluginMetadata(
            id: "plugin-1",
            displayName: "Plugin One",
            isDefault: true,
            state: PluginLifecycleState.ready,
            actionHint: null,
            failureBlock: null,
            mcpScopes: null,
            failureReason: null,
          ),
        ],
        supportsFileUploads: true,
      );
      service = SessionDetailLoadService(
        repository: repository,
        pluginRepository: pluginRepository,
        sideChatRepository: MockSideChatRepository(),
        connectionService: connectionService,
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(
        result,
        isA<SessionDetailLoadResultLoaded>()
            .having((value) => value.snapshot.supportsFileUploads, "supportsFileUploads", isTrue)
            .having((value) => value.snapshot.supportsPromptAttachments, "supportsPromptAttachments", isFalse),
      );
      verify(() => pluginRepository.listPlugins()).called(1);
    });

    test("load reads side-question availability from the bridge and the session's harness", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      PluginMetadata plugin({required bool supportsSideQuestions}) => PluginMetadata(
        id: "plugin-1",
        displayName: "Plugin One",
        isDefault: true,
        state: PluginLifecycleState.ready,
        actionHint: null,
        failureBlock: null,
        mcpScopes: null,
        failureReason: null,
        supportsSideQuestions: supportsSideQuestions,
      );
      final cases = <({List<PluginMetadata> plugins, bool bridgeSupports, SideQuestionAvailability expected})>[
        (
          plugins: [plugin(supportsSideQuestions: true)],
          bridgeSupports: true,
          expected: SideQuestionAvailability.available,
        ),
        (
          plugins: [plugin(supportsSideQuestions: false)],
          bridgeSupports: true,
          expected: SideQuestionAvailability.harnessUnsupported,
        ),
        // An older bridge omits both flags, which read as false.
        (
          plugins: [plugin(supportsSideQuestions: false)],
          bridgeSupports: false,
          expected: SideQuestionAvailability.bridgeUpdateRequired,
        ),
        (plugins: const [], bridgeSupports: true, expected: SideQuestionAvailability.unresolved),
      ];
      for (final (:plugins, :bridgeSupports, :expected) in cases) {
        service = SessionDetailLoadService(
          repository: repository,
          pluginRepository: stubbedPluginRepository(plugins: plugins, supportsSideQuestions: bridgeSupports),
          sideChatRepository: MockSideChatRepository(),
          connectionService: connectionService,
        );

        final result = await _load(service: service, projectId: "project-1");

        expect((result as SessionDetailLoadResultLoaded).snapshot.sideQuestions, expected, reason: "$expected");
      }
    });

    test("a failed plugin listing leaves side questions unresolved", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      when(() => pluginRepository.listPlugins()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

      final result = await _load(service: service, projectId: "project-1");

      expect((result as SessionDetailLoadResultLoaded).snapshot.sideQuestions, SideQuestionAvailability.unresolved);
    });

    test("load marks archived sessions and names their options from the cache alone", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      when(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).thenAnswer((_) async => SessionOptionsRepositoryAvailable(catalog: _sessionOptionsCatalog(), isStale: false));
      stubSessionRepositoryGetSession(
        repository: repository,
        sessionId: "session-1",
        session: testSession(
          id: "session-1",
          title: "Archived",
          archivedAt: DateTime.utc(2026),
        ),
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      final snapshot = (result as SessionDetailLoadResultLoaded).snapshot;
      expect(snapshot.isArchived, isTrue);
      expect(snapshot.supportsRewind, isFalse);
      expect(snapshot.agents, hasLength(1));
      expect(snapshot.providerData?.items, hasLength(1));
      expect(snapshot.supportsPromptAttachments, isNull);
      expect(snapshot.supportsFileUploads, isNull);
      verifyNever(
        () => repository.loadSessionOptions(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
          mode: SessionOptionsRequestMode.dynamic,
        ),
      );
    });

    test("an archived session still leaves MCP out for a harness without it", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      when(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).thenAnswer((_) async => SessionOptionsRepositoryAvailable(catalog: _sessionOptionsCatalog(), isStale: false));
      stubSessionRepositoryGetSession(
        repository: repository,
        sessionId: "session-1",
        session: testSession(id: "session-1", title: "Archived", archivedAt: DateTime.utc(2026)),
      );
      service = SessionDetailLoadService(
        repository: repository,
        pluginRepository: stubbedPluginRepository(
          plugins: const [
            PluginMetadata(
              id: "plugin-1",
              displayName: "Plugin One",
              isDefault: true,
              state: PluginLifecycleState.ready,
              actionHint: null,
              failureBlock: null,
              supportsPromptAttachments: true,
              mcpScopes: {},
              failureReason: null,
            ),
          ],
          supportsFileUploads: true,
        ),
        sideChatRepository: MockSideChatRepository(),
        connectionService: connectionService,
      );

      final result = await _load(service: service, projectId: "project-1");

      final snapshot = (result as SessionDetailLoadResultLoaded).snapshot;
      expect(snapshot.offersSessionMcp, isFalse);
      // It cannot prompt, so its prompt capabilities stay unresolved.
      expect(snapshot.supportsPromptAttachments, isNull);
      expect(snapshot.supportsFileUploads, isNull);
    });

    test("an archived reload without a cached catalog still loads", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      when(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).thenAnswer((_) async => const SessionOptionsRepositoryCacheUnavailable());

      final result = await service.reload(
        session: testSession(id: "session-1", title: "Archived", archivedAt: DateTime.utc(2026)),
        projectId: "project-1",
      );

      final snapshot = (result as SessionDetailLoadResultLoaded).snapshot;
      expect(snapshot.agents, isEmpty);
      expect(snapshot.providerData, isNull);
    });

    test("load gives the route project id precedence over session metadata", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      stubSessionRepositoryGetSession(
        repository: repository,
        sessionId: "session-1",
        session: testSession(id: "session-1", title: "Canonical title").copyWith(projectID: "other-project"),
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      final loaded = result as SessionDetailLoadResultLoaded;
      expect(loaded.snapshot.commands, hasLength(1));
      verify(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      ).called(1);
    });

    test("initial load waits for connection readiness and then loads", () async {
      final waiting = await _load(service: service, projectId: "project-1");
      expect(waiting, isA<SessionDetailLoadResultWaitingForConnection>());

      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);

      final loaded = await _load(service: service, projectId: "project-1");
      expect(loaded, isA<SessionDetailLoadResultLoaded>());
    });

    test("loads children before pending input", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      final children = Completer<ApiResponse<SessionListResponse>>();
      when(
        () => repository.getChildren(
          computer: any(named: "computer"),
          sessionId: "session-1",
        ),
      ).thenAnswer((_) => children.future);

      final load = _load(service: service, projectId: "project-1");
      await untilCalled(
        () => repository.getChildren(
          computer: any(named: "computer"),
          sessionId: "session-1",
        ),
      );

      verifyNever(() => repository.getPendingQuestions(sessionId: "session-1"));
      verifyNever(() => repository.getPendingPermissions(sessionId: "session-1"));
      verifyNever(() => repository.getSessionStatuses(computer: const ConnectedComputer()));

      children.complete(ApiResponse.success(const SessionListResponse(items: <Session>[])));
      expect(await load, isA<SessionDetailLoadResultLoaded>());
      verify(() => repository.getPendingQuestions(sessionId: "session-1")).called(1);
      verify(() => repository.getPendingPermissions(sessionId: "session-1")).called(1);
      verify(() => repository.getSessionStatuses(computer: const ConnectedComputer())).called(1);
    });

    test("connected API failure does not auto-loop", () async {
      connectionStatus.add(connectedStatus);
      when(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      when(
        () => repository.getPendingQuestions(sessionId: "session-1"),
      ).thenAnswer((_) async => ApiResponse.success(const PendingQuestionResponse(data: <PendingQuestion>[])));
      when(
        () => repository.getPendingPermissions(sessionId: "session-1"),
      ).thenAnswer((_) async => ApiResponse.success(const PendingPermissionResponse(data: <PendingPermission>[])));
      when(
        () => repository.getChildren(
          computer: any(named: "computer"),
          sessionId: "session-1",
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SessionListResponse(items: <Session>[])));
      when(() => repository.getSessionStatuses(computer: const ConnectedComputer())).thenAnswer(
        (_) async => ApiResponse.success(const SessionStatusResponse(statuses: <String, SessionStatus>{})),
      );
      stubSessionRepositoryGetSession(
        repository: repository,
        sessionId: "session-1",
        session: testSession(id: "session-1"),
      );
      when(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      ).thenAnswer(
        (_) async => SessionOptionsRepositoryAvailable(catalog: _sessionOptionsCatalog(), isStale: false),
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultFailed>());
      verify(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).called(1);
    });

    test("load falls back to carried title state when canonical title is unavailable", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(
        repository: repository,
        canonicalSessionTitle: null,
      );

      final result = await _load(service: service, projectId: "project-1");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      final loaded = result as SessionDetailLoadResultLoaded;
      expect(loaded.snapshot.canonicalSessionTitle, isNull);
    });

    test("blank route projectId scopes providers to the session's resolved project", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);

      final result = await _load(service: service, projectId: "");

      expect(result, isA<SessionDetailLoadResultLoaded>());
      // Providers must be requested with the project resolved from the session
      // context — never the raw blank route id, which backends would normalize
      // to the bridge process CWD (the wrong project).
      verify(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      ).called(1);
      verifyNever(
        () => repository.loadSessionOptions(
          projectId: "",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      );
    });

    test("a blocked load reads the store alone and carries its freshness", () async {
      connectionStatus.add(connectedStatus);
      _stubRepositorySnapshot(repository: repository);
      when(
        () => repository.loadSessionOptions(
          projectId: "project-1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.cacheOnly,
        ),
      ).thenAnswer((_) async => const SessionOptionsRepositoryCacheUnavailable());
      when(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: true,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts()],
            nextCursor: null,
            userMessagesBefore: 7,
            promptBefore: null,
            replayedPromptDefaults: null,
            awaitingHarnessSync: true,
            cannotContinueMessage: null,
          ),
        ),
      );

      final metadata = await service.loadMetadata(sessionId: "session-1");
      final result = await service.loadWithoutHarness(
        session: (metadata as SessionDetailMetadataFound).session,
        projectId: "project-1",
      );

      // The whole point of the blocked open: the bridge must not be asked for
      // anything that could wake the harness the user has not enabled.
      verify(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: SessionDetailLoadService.initialPageSize,
          before: null,
          storedOnly: true,
        ),
      ).called(1);
      final snapshot = (result as SessionDetailLoadResultLoaded).snapshot;
      expect(snapshot.awaitingHarnessSync, isTrue);
      expect(snapshot.userMessagesBefore, 7);
    });

    test("an older page carries the bridge's user message count", () async {
      when(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: SessionDetailLoadService.olderPageSize,
          before: 40,
          storedOnly: false,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts()],
            nextCursor: 20,
            userMessagesBefore: 9,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );

      final page = await service.loadOlderMessages(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "session-1",
        before: 40,
        storedOnly: false,
      );

      expect(page?.olderMessagesCursor, 20);
      expect(page?.userMessagesBefore, 9);
    });

    test("failed metadata retains its cause and never starts plugin history", () async {
      connectionStatus.add(connectedStatus);
      final error = ApiError.generic();
      when(() => repository.getSession(sessionId: "session-1")).thenAnswer((_) async => ApiResponse.error(error));
      final result = await service.loadMetadata(sessionId: "session-1");
      expect((result as SessionDetailMetadataFailed).error, same(error));
      verifyNever(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      );
    });
  });

  group("countSideChats", () {
    late MockSideChatRepository sideChatRepository;
    late SessionDetailLoadService service;

    setUp(() {
      sideChatRepository = MockSideChatRepository();
      service = SessionDetailLoadService(
        repository: MockSessionRepository(),
        pluginRepository: stubbedPluginRepository(),
        sideChatRepository: sideChatRepository,
        connectionService: MockConnectionService(),
      );
    });

    test("counts the session's side chats", () async {
      when(
        () => sideChatRepository.listSideChats(
          computer: any(named: "computer"),
          sessionId: "session-1",
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          const SideChatListResponse(
            sideChats: [
              SideChat(id: "chat-1", exchanges: []),
              SideChat(id: "chat-2", exchanges: []),
            ],
          ),
        ),
      );

      expect(
        await service.countSideChats(
          computer: const OnlyComputer(bridgeId: "bridge-a"),
          sessionId: "session-1",
        ),
        2,
      );
    });

    test("counts none when the listing fails", () async {
      when(
        () => sideChatRepository.listSideChats(
          computer: any(named: "computer"),
          sessionId: "session-1",
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

      expect(
        await service.countSideChats(
          computer: const OnlyComputer(bridgeId: "bridge-a"),
          sessionId: "session-1",
        ),
        0,
      );
    });
  });
}

void _stubRepositorySnapshot({
  required MockSessionRepository repository,
  String? canonicalSessionTitle = "Canonical title",
}) {
  when(
    () => repository.getMessages(
      computer: any(named: "computer"),
      sessionId: "session-1",
      limit: any(named: "limit"),
      before: any(named: "before"),
      storedOnly: any(named: "storedOnly"),
    ),
  ).thenAnswer(
    (_) async => ApiResponse.success(
      MessageWithPartsResponse(
        messages: [_messageWithParts()],
        nextCursor: null,
        userMessagesBefore: null,
        promptBefore: null,
        replayedPromptDefaults: null,
        cannotContinueMessage: null,
      ),
    ),
  );
  when(
    () => repository.getPendingQuestions(sessionId: "session-1"),
  ).thenAnswer((_) async => ApiResponse.success(const PendingQuestionResponse(data: <PendingQuestion>[])));
  when(
    () => repository.getPendingPermissions(sessionId: "session-1"),
  ).thenAnswer((_) async => ApiResponse.success(const PendingPermissionResponse(data: <PendingPermission>[])));
  when(
    () => repository.getQueuedPrompts(sessionId: "session-1"),
  ).thenAnswer((_) async => ApiResponse.success(const QueuedPromptResponse(data: <QueuedSessionPrompt>[])));
  when(
    () => repository.getChildren(
      computer: any(named: "computer"),
      sessionId: "session-1",
    ),
  ).thenAnswer((_) async => ApiResponse.success(const SessionListResponse(items: <Session>[])));
  when(() => repository.getSessionStatuses(computer: const ConnectedComputer())).thenAnswer(
    (_) async => ApiResponse.success(const SessionStatusResponse(statuses: <String, SessionStatus>{})),
  );
  when(
    () => repository.loadSessionOptions(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
      mode: SessionOptionsRequestMode.dynamic,
    ),
  ).thenAnswer(
    (_) async => SessionOptionsRepositoryAvailable(catalog: _sessionOptionsCatalog(), isStale: false),
  );
  stubSessionRepositoryGetSession(
    repository: repository,
    sessionId: "session-1",
    session: testSession(id: "session-1", title: canonicalSessionTitle),
  );
}

SessionOptionsCatalog _sessionOptionsCatalog() {
  return SessionOptionsCatalog(
    agents: const [
      AgentInfo(name: "build", description: "build", model: null, mode: AgentMode.primary),
    ],
    providers: const [
      ProviderInfo(
        id: "openai",
        name: "OpenAI",
        defaultModelID: "gpt-4.1",
        models: {
          "gpt-4.1": ProviderModel(
            fastMode: null,
            id: "gpt-4.1",
            providerID: "openai",
            name: "GPT-4.1",
            variants: [],
            defaultVariant: null,
            family: null,
            releaseDate: null,
          ),
        },
      ),
    ],
    providersConnectedOnly: true,
    commands: const [
      CommandInfo(
        name: "review",
        template: "/review",
        hints: <String>[],
        description: "Review file",
        agent: null,
        model: null,
        provider: null,
        source: CommandSource.command,
        subtask: false,
      ),
    ],
    lastUsedPromptDefaults: null,
  );
}

MessageWithParts _messageWithParts() {
  return const MessageWithParts(
    info: Message.assistant(
      id: "msg-1",
      sessionID: "session-1",
      agent: null,
      modelID: null,
      providerID: null,
      time: null,
      notice: null,
    ),
    parts: <MessagePart>[],
  );
}

Future<SessionDetailLoadResult> _load({required SessionDetailLoadService service, required String projectId}) async {
  return await switch (await service.loadMetadata(sessionId: "session-1")) {
    SessionDetailMetadataFound(:final session) => service.load(session: session, projectId: projectId),
    SessionDetailMetadataWaitingForConnection() => const SessionDetailLoadResult.waitingForConnection(),
    SessionDetailMetadataFailed(:final error, :final stackTrace) => SessionDetailLoadResult.failed(
      error: error,
      stackTrace: stackTrace,
    ),
  };
}
