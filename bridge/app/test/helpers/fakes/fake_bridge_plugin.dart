import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// General-purpose native-project plugin fake shared by bridge tests.
class FakeBridgePlugin() implements NativeProjectsPluginApi {
  @override
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async =>
      PluginSessionReadiness.unavailable;

  Duration? promptCacheLife;

  /// The model ids whose turns [historyConflatesModels] says history records alike.
  Set<String> conflatedModelIds = {};

  @override
  Future<bool> historyConflatesModels({required String modelId, required String otherModelId}) async =>
      conflatedModelIds.containsAll([modelId, otherModelId]);

  /// What [getSessionSelection] answers.
  PluginSessionSelection? sessionSelection;
  final List<String> sessionSelectionReads = [];

  @override
  Future<PluginSessionSelection?> getSessionSelection({required String sessionId}) async {
    sessionSelectionReads.add(sessionId);
    return sessionSelection;
  }

  /// The sessions [releaseSession] was called for, in order.
  final List<String> releasedSessions = [];

  /// What the next calls of [releaseSession] answer, in order; it answers
  /// [PluginSessionRelease.released] once they ran out.
  final List<PluginSessionRelease> releaseOutcomes = [];

  /// Runs as [releaseSession] is called, to see what was stored by then.
  Future<void> Function({required String sessionId})? onReleaseSession;

  @override
  Future<PluginSessionRelease> releaseSession({required String sessionId}) async {
    releasedSessions.add(sessionId);
    await onReleaseSession?.call(sessionId: sessionId);
    return releaseOutcomes.isEmpty ? PluginSessionRelease.released : releaseOutcomes.removeAt(0);
  }

  @override
  Future<Duration?> getPromptCacheLife({required String sessionId}) async => promptCacheLife;

  PluginCompactionResult compactionResult = PluginCompactionResult.unsupported;
  final List<({String sessionId, String promptId})> compactSessionCalls = [];

  @override
  Future<PluginCompactionResult> compactSession({
    required String? accountId,
    required String sessionId,
    required String promptId,
  }) async {
    compactSessionCalls.add((sessionId: sessionId, promptId: promptId));
    return compactionResult;
  }

  final List<PluginQueuedPrompt> queuedPrompts = [];
  final List<({String sessionId, String promptId})> cancelQueuedPromptCalls = [];

  @override
  Future<List<PluginQueuedPrompt>> getQueuedPrompts({required String sessionId}) async =>
      List.unmodifiable(queuedPrompts);

  /// When set, a Sesori prompt's answer on whether its agent reads it
  /// settles to this right after the send is accepted, while the bridge still
  /// records it, and is then forgotten, as by a harness that fails fast.
  PluginSesoriPromptReach? sesoriReachAfterAcceptance;
  final Map<String, Future<PluginSesoriPromptReach>> _sesoriReaches = {};

  @override
  bool takePromptHold({required String promptId, required PluginPromptHold hold}) => false;

  @override
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      _sesoriReaches[promptId];

  @override
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) async {
    cancelQueuedPromptCalls.add((sessionId: sessionId, promptId: promptId));
    final index = queuedPrompts.indexWhere((prompt) => prompt.id == promptId);
    if (index == -1) return false;
    queuedPrompts.removeAt(index);
    return true;
  }

  StreamController<BridgeSseEvent> _controller = StreamController<BridgeSseEvent>.broadcast();

  List<PluginProject> projectsResult = [];
  List<PluginSession> sessionsResult = [];
  List<PluginCommand> commandsResult = [];
  List<PluginMessageWithParts> messagesResult = [];
  PluginProvidersResult providersResult = const PluginProvidersResult(providers: []);
  PluginSession? createSessionResult;
  PluginSession? renameSessionResult;
  List<PluginSession> childSessionsResult = [];
  Map<String, PluginSessionStatus> sessionStatusesResult = {};
  List<PluginAgent> agentsResult = [];
  String? lastAgentsProjectId;
  List<PluginPendingQuestion> pendingQuestionsResult = [];
  List<PluginPendingPermission> pendingPermissionsResult = [];
  PluginProject? currentProjectResult;

  String? lastGetSessionsWorktree;
  String? lastGetCommandsProjectId;
  String? lastGetMessagesSessionId;
  String? lastGetPendingQuestionsSessionId;
  String? lastGetPendingPermissionsSessionId;
  String? lastGetProvidersProjectId;
  String? lastCreateSessionDirectory;
  String? lastCreateSessionParentId;
  String? lastCreateSessionProjectId;
  List<PluginPromptPart>? lastCreateSessionParts;
  String? lastCreateSessionUserVisibleText;
  String? lastCreateSessionVariant;
  bool? lastCreateSessionFastMode;
  String? lastCreateSessionAgent;
  ({String providerID, String modelID})? lastCreateSessionModel;
  String? lastRenameSessionId;
  String? lastRenameSessionTitle;
  String? lastDeleteSessionId;
  String? lastArchiveSessionId;
  String? lastDeleteWorkspaceProjectId;
  String? lastDeleteWorkspaceWorktreePath;
  String? lastGetChildSessionsSessionId;
  String? lastSendPromptSessionId;
  String? lastSendPromptAccountId;
  String? lastCreateSessionAccountId;
  List<PluginPromptPart>? lastSendPromptParts;
  String? lastSendPromptVariant;
  bool? lastSendPromptFastMode;
  PluginPromptOrigin? lastSendPromptOrigin;
  String? lastSendPromptAgent;
  ({String providerID, String modelID})? lastSendPromptModel;
  String? lastSendCommandSessionId;
  String? lastSendCommand;
  String? lastSendCommandArguments;
  String? lastSendCommandUserVisibleArguments;
  String? lastSendCommandVariant;
  bool? lastSendCommandFastMode;
  String? lastSendCommandAgent;
  ({String providerID, String modelID})? lastSendCommandModel;
  String? lastAbortSessionId;
  bool? lastAbortUseAtomicStop;
  Set<String>? lastAbortKnownSubAgentSessionIds;
  PluginAbortResult abortResult = const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
  String? lastReplyQuestionId;
  String? lastReplySessionId;
  List<List<String>>? lastReplyAnswers;
  String? lastRejectQuestionId;
  String? lastRejectSessionId;
  String? lastGetCurrentProjectProjectId;
  String? lastReplyToPermissionRequestId;
  String? lastReplyToPermissionSessionId;
  PluginPermissionReply? lastReplyToPermissionReply;

  bool throwOnGetProjects = false;
  Object? throwOnGetProjectsError;
  Object? throwOnGetProjectError;
  bool throwOnGetSessions = false;
  Object? throwOnGetMessagesError;
  Object? throwOnDeleteSessionError;
  Object? createSessionError;
  Exception? replyToPermissionError;
  Object? throwOnArchiveSessionError;
  Object? deleteWorkspaceError;
  Completer<void>? archiveSessionCompleter;
  Completer<void>? sendCommandStarted;
  Completer<void>? sendCommandCompleter;
  Object? sendCommandError;
  Object? sendPromptError;

  /// Thrown once the prompt was taken, as when its answer never comes.
  Object? sendPromptErrorAfterTaking;

  /// The parts of every prompt sent, in order.
  final List<List<PluginPromptPart>> sentPromptParts = [];
  int getProjectsCallCount = 0;
  int deleteWorkspaceCallCount = 0;

  @override
  String get id => "fake";

  @override
  Stream<BridgeSseEvent> get events {
    // A harness started again after a crash has a stream of its own.
    if (_controller.isClosed) _controller = StreamController<BridgeSseEvent>.broadcast();
    return _controller.stream;
  }

  void emitEvent(BridgeSseEvent event) => _controller.add(event);

  void emitError(Object error) => _controller.addError(error);

  Future<void> closeEvents() => _controller.close();

  @override
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({
    required PluginCatalogCancellationSignal cancellation,
  }) async => const PluginCatalogSnapshotUnavailable();

  @override
  Future<List<PluginProject>> getProjects() async {
    getProjectsCallCount++;
    if (throwOnGetProjectsError case final error?) throw error;
    if (throwOnGetProjects) throw Exception("getProjects error");
    return projectsResult;
  }

  @override
  Future<List<PluginSession>> getSessions({required String projectId}) async {
    if (throwOnGetSessions) throw Exception("getSessions error");
    lastGetSessionsWorktree = projectId;
    return sessionsResult;
  }

  @override
  Future<List<PluginCommand>> getCommands({required String? projectId}) async {
    lastGetCommandsProjectId = projectId;
    return commandsResult;
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  Future<PluginSession> createSession({
    required String? accountId,
    required String directory,
    required String? parentSessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required String? userVisibleText,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    lastCreateSessionDirectory = directory;
    lastCreateSessionAccountId = accountId;
    lastCreateSessionParentId = parentSessionId;
    lastCreateSessionProjectId = directory;
    lastCreateSessionParts = parts;
    lastCreateSessionUserVisibleText = userVisibleText;
    lastCreateSessionVariant = variant?.id;
    lastCreateSessionFastMode = fastMode;
    lastCreateSessionAgent = agent;
    lastCreateSessionModel = model;
    if (createSessionError case final error?) throw error;
    return createSessionResult ??
        const PluginSession(
          id: "",
          projectID: "",
          directory: "",
          parentID: null,
          title: null,
          time: null,
        );
  }

  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) async {
    lastRenameSessionId = sessionId;
    lastRenameSessionTitle = title;
    return renameSessionResult ??
        const PluginSession(
          id: "",
          projectID: "",
          directory: "",
          parentID: null,
          title: null,
          time: null,
        );
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    lastDeleteSessionId = sessionId;
    if (throwOnDeleteSessionError case final error?) throw error;
  }

  @override
  Future<void> archiveSession({required String sessionId}) async {
    lastArchiveSessionId = sessionId;
    if (throwOnArchiveSessionError case final error?) throw error;
    if (archiveSessionCompleter case final completer?) await completer.future;
  }

  @override
  Future<void> deleteWorkspace({required String projectId, required String worktreePath}) async {
    deleteWorkspaceCallCount++;
    lastDeleteWorkspaceProjectId = projectId;
    lastDeleteWorkspaceWorktreePath = worktreePath;
    if (deleteWorkspaceError case final error?) throw error;
  }

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async {
    lastGetChildSessionsSessionId = sessionId;
    return childSessionsResult;
  }

  @override
  Future<Map<String, PluginSessionStatus>> getSessionStatuses() async => sessionStatusesResult;

  @override
  Future<List<PluginMessageWithParts>> getSessionMessages(String sessionId) async {
    lastGetMessagesSessionId = sessionId;
    if (throwOnGetMessagesError case final error?) throw error;
    return messagesResult;
  }

  @override
  Future<void> sendPrompt({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    if (sendPromptError case final error?) throw error;
    sentPromptParts.add(parts);
    if (sendPromptErrorAfterTaking case final error?) throw error;
    lastSendPromptSessionId = sessionId;
    lastSendPromptAccountId = accountId;
    lastSendPromptParts = parts;
    lastSendPromptOrigin = origin;
    lastSendPromptVariant = variant?.id;
    lastSendPromptFastMode = fastMode;
    lastSendPromptAgent = agent;
    lastSendPromptModel = model;
    if (sesoriReachAfterAcceptance case final reach? when origin == PluginPromptOrigin.sesori) {
      _sesoriReaches[promptId] = Future.value(reach);
      unawaited(Future<void>.delayed(Duration.zero, () => _sesoriReaches.remove(promptId)));
    }
  }

  @override
  Future<void> sendCommand({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    if (sendCommandError case final error?) throw error;
    if (sendCommandStarted case final started? when !started.isCompleted) started.complete();
    lastSendCommandSessionId = sessionId;
    lastSendCommand = command;
    lastSendCommandArguments = arguments;
    lastSendCommandUserVisibleArguments = userVisibleArguments;
    lastSendCommandVariant = variant?.id;
    lastSendCommandFastMode = fastMode;
    lastSendCommandAgent = agent;
    lastSendCommandModel = model;
    if (sendCommandCompleter case final completer?) await completer.future;
  }

  @override
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  }) async {
    lastAbortSessionId = sessionId;
    lastAbortUseAtomicStop = useAtomicStop;
    lastAbortKnownSubAgentSessionIds = knownSubAgentSessionIds;
    return abortResult;
  }

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) async {
    lastAgentsProjectId = projectId;
    return agentsResult;
  }

  @override
  Future<List<PluginPendingQuestion>> getPendingQuestions({required String sessionId}) async {
    lastGetPendingQuestionsSessionId = sessionId;
    return pendingQuestionsResult;
  }

  @override
  Future<List<PluginPendingPermission>> getPendingPermissions({required String sessionId}) async {
    lastGetPendingPermissionsSessionId = sessionId;
    return pendingPermissionsResult;
  }

  @override
  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<List<String>> answers,
  }) async {
    lastReplyQuestionId = questionId;
    lastReplySessionId = sessionId;
    lastReplyAnswers = answers;
  }

  @override
  Future<void> rejectQuestion({required String questionId, required String? sessionId}) async {
    lastRejectQuestionId = questionId;
    lastRejectSessionId = sessionId;
  }

  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) async {
    lastReplyToPermissionRequestId = requestId;
    lastReplyToPermissionSessionId = sessionId;
    lastReplyToPermissionReply = reply;
    if (replyToPermissionError case final error?) throw error;
  }

  @override
  Future<PluginProject> getProject(String projectId) async {
    if (throwOnGetProjectError case final error?) throw error;
    lastGetCurrentProjectProjectId = projectId;
    return currentProjectResult ?? const PluginProject(id: "", directory: "");
  }

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => [];

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) async {
    lastGetProvidersProjectId = projectId;
    return providersResult;
  }

  Future<void> close() => _controller.close();
}
