const bundleId = "com.sesori.app";
const redirectUri = "$bundleId://auth/callback";
const projectNameQueryParam = "name";
const projectIdPathParam = "projectId";
const sessionIdPathParam = "sessionId";
const pluginIdPathParam = "pluginId";
const taskIdPathParam = "taskId";
const agentIdPathParam = "agentId";
const harnessSettingsPresentationQueryParam = "presentation";

/// How the harness settings page was raised, which decides both its page
/// transition and the way out of it.
enum HarnessSettingsPresentation() {
  /// Raised over a screen it does not belong to — the new-session harness
  /// menu. It slides up as a modal and closes back onto its opener.
  modal,

  /// Pushed as the next page of the settings stack. It slides in like any
  /// other settings page and returns with the back button.
  pushed;

  /// Reads a presentation from its URL spelling, or null when the value is
  /// absent or unknown.
  static HarnessSettingsPresentation? tryParse(String? value) {
    for (final presentation in values) {
      if (presentation.name == value) return presentation;
    }
    return null;
  }
}

String _appendQuery({required String path, required Map<String, String> queryParameters}) {
  if (queryParameters.isEmpty) return path;
  return "$path?${Uri(queryParameters: queryParameters).query}";
}

/// Path-template enum for GoRouter registration and route matching.
///
/// [AppRouteDef.values] is compile-time complete, so every route is
/// guaranteed to be registered — no manual list to keep in sync.
enum AppRouteDef(final String path) {
  splash("/splash"),
  login("/login"),
  home("/sessions"),
  sesori("/sesori"),
  sesoriAgents("/sesori/agents"),
  sesoriAgent("/sesori/agents/:$agentIdPathParam"),
  sesoriCalendar("/sesori/calendar"),
  sesoriPullRequests("/sesori/pull-requests"),
  sesoriNewProfile("/sesori/new-profile"),
  settings("/settings"),
  settingsNotifications("/settings/notifications"),
  settingsDefaultInput("/settings/default-input"),
  settingsComputers("/settings/computers"),
  settingsProjects("/settings/projects"),
  settingsCheckIns("/settings/check-ins"),
  settingsSkills("/settings/skills"),
  settingsHarnesses("/settings/harnesses"),
  settingsHarnessDetail("/settings/harnesses/:$pluginIdPathParam"),
  settingsProfile("/settings/profile"),
  archivedSessions("/archived-sessions"),
  archivedSessionDetail("/archived-sessions/:$projectIdPathParam/:$sessionIdPathParam"),
  scheduledTasks("/scheduled-tasks"),
  scheduledTaskDetail("/scheduled-tasks/:$taskIdPathParam"),
  scheduledTaskEditor("/scheduled-task-editor"),
  pullRequests("/pull-requests"),
  newSession("/sessions/new"),
  sessionDetail("/sessions/:$projectIdPathParam/:$sessionIdPathParam"),
}

/// Type-safe route definitions for navigation.
///
/// Each subclass carries exactly the parameters its screen needs, so
/// call sites can never forget a required param.
///
/// Use factory constructors for ergonomic creation:
/// ```dart
/// context.pushRoute(AppRoute.sessionDetail(
///   projectId: 'p1',
///   projectName: null,
///   sessionId: 's1',
///   sessionTitle: null,
///   readOnly: false,
///   fromLaunch: false,
/// ));
/// ```
sealed class const AppRoute() {
  /// The matching [AppRouteDef] for this route.
  AppRouteDef get def;

  /// Builds a concrete URI string from this route's parameters.
  ///
  /// Path parameters are percent-encoded. Query parameters (when present)
  /// are appended and encoded via [Uri].
  String buildPath();

  const factory splash() = AppRouteSplash;
  const factory login() = AppRouteLogin;
  const factory home() = AppRouteHome;
  const factory sesori() = AppRouteSesori;
  const factory sesoriAgents() = AppRouteSesoriAgents;
  const factory sesoriAgent({required String agentId, required String? name}) = AppRouteSesoriAgent;
  const factory sesoriCalendar() = AppRouteSesoriCalendar;

  /// The pull requests the open profile's orchestrator and agents watch.
  const factory sesoriPullRequests() = AppRouteSesoriPullRequests;
  const factory sesoriNewProfile() = AppRouteSesoriNewProfile;
  const factory settings() = AppRouteSettings;
  const factory settingsNotifications() = AppRouteSettingsNotifications;
  const factory settingsDefaultInput() = AppRouteSettingsDefaultInput;
  const factory settingsComputers() = AppRouteSettingsComputers;
  const factory settingsProjects() = AppRouteSettingsProjects;
  const factory settingsCheckIns() = AppRouteSettingsCheckIns;
  const factory settingsSkills() = AppRouteSettingsSkills;
  const factory settingsHarnesses({
    required HarnessSettingsPresentation presentation,
  }) = AppRouteSettingsHarnesses;
  const factory settingsHarnessDetail({required String pluginId, required HarnessSettingsPresentation presentation}) =
      AppRouteSettingsHarnessDetail;
  const factory settingsProfile() = AppRouteSettingsProfile;
  const factory archivedSessions() = AppRouteArchivedSessions;
  const factory archivedSessionDetail({
    required String projectId,
    required String? projectName,
    required String sessionId,
    required String? sessionTitle,
  }) = AppRouteArchivedSessionDetail;
  const factory scheduledTasks() = AppRouteScheduledTasks;
  const factory scheduledTaskDetail({required String taskId}) = AppRouteScheduledTaskDetail;
  const factory scheduledTaskEditor({required String? taskId}) = AppRouteScheduledTaskEditor;
  const factory pullRequests() = AppRoutePullRequests;
  const factory newSession({
    required String? projectId,
    required String? projectName,
    required NewSessionEntry entry,
  }) = AppRouteNewSession;
  const factory sessionDetail({
    required String projectId,
    required String? projectName,
    required String sessionId,
    required String? sessionTitle,
    required bool readOnly,
    required bool fromLaunch,
  }) = AppRouteSessionDetail;

  /// Creates the correct subclass by decoding path/query params for [def].
  ///
  /// This is the inverse of [buildPath] — encoding and decoding are
  /// co-located in each subclass so they cannot fall out of sync.
  static AppRoute fromDef({
    required AppRouteDef def,
    required Map<String, String> pathParams,
    required Map<String, String> queryParams,
  }) {
    return switch (def) {
      AppRouteDef.splash => const AppRoute.splash(),
      AppRouteDef.login => const AppRoute.login(),
      AppRouteDef.home => const AppRoute.home(),
      AppRouteDef.sesori => const AppRoute.sesori(),
      AppRouteDef.sesoriAgents => const AppRoute.sesoriAgents(),
      AppRouteDef.sesoriAgent => AppRouteSesoriAgent.fromParams(pathParams: pathParams, queryParams: queryParams),
      AppRouteDef.sesoriCalendar => const AppRoute.sesoriCalendar(),
      AppRouteDef.sesoriPullRequests => const AppRoute.sesoriPullRequests(),
      AppRouteDef.sesoriNewProfile => const AppRoute.sesoriNewProfile(),
      AppRouteDef.settings => const AppRoute.settings(),
      AppRouteDef.settingsNotifications => const AppRoute.settingsNotifications(),
      AppRouteDef.settingsDefaultInput => const AppRoute.settingsDefaultInput(),
      AppRouteDef.settingsComputers => const AppRoute.settingsComputers(),
      AppRouteDef.settingsProjects => const AppRoute.settingsProjects(),
      AppRouteDef.settingsCheckIns => const AppRoute.settingsCheckIns(),
      AppRouteDef.settingsSkills => const AppRoute.settingsSkills(),
      AppRouteDef.settingsHarnesses => AppRouteSettingsHarnesses.fromParams(queryParams: queryParams),
      AppRouteDef.settingsHarnessDetail => AppRouteSettingsHarnessDetail.fromParams(
        pathParams: pathParams,
        queryParams: queryParams,
      ),
      AppRouteDef.settingsProfile => const AppRoute.settingsProfile(),
      AppRouteDef.archivedSessions => const AppRoute.archivedSessions(),
      AppRouteDef.archivedSessionDetail => AppRouteArchivedSessionDetail.fromParams(
        pathParams: pathParams,
        queryParams: queryParams,
      ),
      AppRouteDef.scheduledTasks => const AppRoute.scheduledTasks(),
      AppRouteDef.scheduledTaskDetail => AppRouteScheduledTaskDetail.fromParams(pathParams: pathParams),
      AppRouteDef.scheduledTaskEditor => AppRouteScheduledTaskEditor.fromParams(queryParams: queryParams),
      AppRouteDef.pullRequests => const AppRoute.pullRequests(),
      AppRouteDef.newSession => AppRouteNewSession.fromParams(queryParams: queryParams),
      AppRouteDef.sessionDetail => AppRouteSessionDetail.fromParams(
        pathParams: pathParams,
        queryParams: queryParams,
      ),
    };
  }
}

class const AppRouteSplash() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.splash;

  @override
  String buildPath() => def.path;
}

class const AppRouteLogin() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.login;

  @override
  String buildPath() => def.path;
}

/// Every active session across projects: the signed-in home.
class const AppRouteHome() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.home;

  @override
  String buildPath() => def.path;
}

/// Sesori's chat with the open profile, with its Questions and To-dos tabs.
class const AppRouteSesori() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.sesori;

  @override
  String buildPath() => def.path;
}

class const AppRouteSesoriAgents() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.sesoriAgents;

  @override
  String buildPath() => def.path;
}

/// One agent's page; [name] titles it while it loads.
class const AppRouteSesoriAgent({required final String agentId, required final String? name}) extends AppRoute {
  static const _nameQueryParam = "name";

  /// Decodes from path/query parameter maps (inverse of [buildPath]).
  factory fromParams({required Map<String, String> pathParams, required Map<String, String> queryParams}) =>
      AppRouteSesoriAgent(
        agentId: pathParams[agentIdPathParam] ?? (throw ArgumentError("Missing agent identity")),
        name: queryParams[_nameQueryParam],
      );

  @override
  AppRouteDef get def => AppRouteDef.sesoriAgent;

  @override
  String buildPath() =>
      _appendQuery(path: "/sesori/agents/${Uri.encodeComponent(agentId)}", queryParameters: {_nameQueryParam: ?name});
}

class const AppRouteSesoriCalendar() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.sesoriCalendar;

  @override
  String buildPath() => def.path;
}

class const AppRouteSesoriPullRequests() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.sesoriPullRequests;

  @override
  String buildPath() => def.path;
}

/// A new Sesori profile's own first run, from the profile sheet.
class const AppRouteSesoriNewProfile() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.sesoriNewProfile;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettings() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settings;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettingsDefaultInput() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settingsDefaultInput;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettingsComputers() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settingsComputers;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettingsProjects() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settingsProjects;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettingsCheckIns() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settingsCheckIns;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettingsSkills() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settingsSkills;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettingsNotifications() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settingsNotifications;

  @override
  String buildPath() => def.path;
}

class const AppRouteSettingsHarnesses({required final HarnessSettingsPresentation presentation}) extends AppRoute {
  static const _presentationQueryParam = harnessSettingsPresentationQueryParam;

  /// Decodes from query parameter maps (inverse of [buildPath]).
  factory fromParams({required Map<String, String> queryParams}) {
    return AppRouteSettingsHarnesses(
      // A deep link or a hand-typed URL names no presentation. It arrives over
      // whatever was on screen rather than over the settings list, so it is
      // raised the same way that detour is: as a modal with a way out.
      presentation:
          HarnessSettingsPresentation.tryParse(queryParams[_presentationQueryParam]) ??
          HarnessSettingsPresentation.modal,
    );
  }

  @override
  AppRouteDef get def => AppRouteDef.settingsHarnesses;

  @override
  String buildPath() {
    return _appendQuery(
      path: def.path,
      queryParameters: {_presentationQueryParam: presentation.name},
    );
  }
}

class const AppRouteSettingsHarnessDetail({
  required final String pluginId,
  required final HarnessSettingsPresentation presentation,
}) extends AppRoute {
  factory fromParams({required Map<String, String> pathParams, required Map<String, String> queryParams}) =>
      AppRouteSettingsHarnessDetail(
        pluginId: pathParams[pluginIdPathParam] ?? (throw ArgumentError("Missing harness identity")),
        presentation:
            HarnessSettingsPresentation.tryParse(queryParams[harnessSettingsPresentationQueryParam]) ??
            HarnessSettingsPresentation.modal,
      );

  @override
  AppRouteDef get def => AppRouteDef.settingsHarnessDetail;

  @override
  String buildPath() => _appendQuery(
    path: "/settings/harnesses/${Uri.encodeComponent(pluginId)}",
    queryParameters: {harnessSettingsPresentationQueryParam: presentation.name},
  );
}

class const AppRouteSettingsProfile() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.settingsProfile;

  @override
  String buildPath() => def.path;
}

/// How the new-session page opens, which decides its page transition.
sealed class const NewSessionEntry() {
  const factory platform() = NewSessionPlatformEntry;
  const factory reveal({required double x, required double y}) = NewSessionRevealEntry;
}

/// The platform page transition, as every other page opens.
final class const NewSessionPlatformEntry() extends NewSessionEntry;

/// A circle growing from the New session button that opened the page until it
/// covers the screen, and shrinking back into it when the page leaves.
///
/// [x] and [y] place the button's centre as fractions of the screen's width and
/// height, so a rotation keeps it in the same corner.
final class const NewSessionRevealEntry({required final double x, required final double y}) extends NewSessionEntry;

/// The new-session composer. A null [projectId] opens it with no project
/// chosen yet.
class const AppRouteNewSession({
  required final String? projectId,
  required final String? projectName,
  required final NewSessionEntry entry,
}) extends AppRoute {
  static const _projectQueryParam = "project";
  static const _nameQueryParam = projectNameQueryParam;
  static const _revealQueryParam = "reveal";

  /// Decodes from query parameter maps (inverse of [buildPath]).
  factory fromParams({required Map<String, String> queryParams}) {
    return AppRouteNewSession(
      projectId: queryParams[_projectQueryParam],
      projectName: queryParams[_nameQueryParam],
      entry: _parseEntry(queryParams[_revealQueryParam]),
    );
  }

  /// Reads a reveal origin spelled "x,y", or the platform entry when it is
  /// absent or not two fractions of the screen.
  static NewSessionEntry _parseEntry(String? value) {
    if (value?.split(",") case [final rawX, final rawY]) {
      if ((double.tryParse(rawX), double.tryParse(rawY)) case (final x?, final y?)
          when x >= 0 && x <= 1 && y >= 0 && y <= 1) {
        return NewSessionEntry.reveal(x: x, y: y);
      }
    }
    return const NewSessionEntry.platform();
  }

  @override
  AppRouteDef get def => AppRouteDef.newSession;

  @override
  String buildPath() {
    final reveal = switch (entry) {
      NewSessionPlatformEntry() => null,
      NewSessionRevealEntry(:final x, :final y) => "${x.toStringAsFixed(4)},${y.toStringAsFixed(4)}",
    };
    return _appendQuery(
      path: def.path,
      queryParameters: {_projectQueryParam: ?projectId, _nameQueryParam: ?projectName, _revealQueryParam: ?reveal},
    );
  }
}

class const AppRouteSessionDetail({
  required final String projectId,
  required final String? projectName,
  required final String sessionId,
  required final String? sessionTitle,
  required final bool readOnly,

  /// Set only when this route replaces the new-session screen that created
  /// the session, which already shows its first message where this screen
  /// will: the replacement then needs no entry transition.
  required final bool fromLaunch,
}) extends AppRoute {
  static const _projectIdPathParam = projectIdPathParam;
  static const _sessionIdPathParam = sessionIdPathParam;
  static const _nameQueryParam = projectNameQueryParam;
  static const _titleQueryParam = "title";
  static const _readOnlyQueryParam = "readOnly";
  static const _fromLaunchQueryParam = "fromLaunch";

  /// Decodes from path/query parameter maps (inverse of [buildPath]).
  factory fromParams({
    required Map<String, String> pathParams,
    required Map<String, String> queryParams,
  }) {
    return AppRouteSessionDetail(
      projectId: pathParams[_projectIdPathParam] ?? (throw ArgumentError("Missing project identity")),
      projectName: queryParams[_nameQueryParam],
      sessionId: pathParams[_sessionIdPathParam] ?? (throw ArgumentError("Missing session identity")),
      sessionTitle: queryParams[_titleQueryParam],
      readOnly: queryParams[_readOnlyQueryParam] == "true",
      fromLaunch: queryParams[_fromLaunchQueryParam] == "1",
    );
  }

  @override
  AppRouteDef get def => AppRouteDef.sessionDetail;

  @override
  String buildPath() {
    final base = "/sessions/${Uri.encodeComponent(projectId)}/${Uri.encodeComponent(sessionId)}";
    final queryParams = <String, String>{
      _readOnlyQueryParam: readOnly.toString(),
      _nameQueryParam: ?projectName,
      _titleQueryParam: ?sessionTitle,
      if (fromLaunch) _fromLaunchQueryParam: "1",
    };
    return _appendQuery(path: base, queryParameters: queryParams);
  }

  /// Whether [location] — a resolved location as reported by
  /// `RouteSource.currentLocation` — already shows this session in its
  /// editable form.
  ///
  /// The read-only variant of a session (background tasks and subtasks open
  /// that way) shares this route's path and differs only by query, so a plain
  /// path comparison would treat the two as interchangeable. They are not: the
  /// read-only screen renders without the composer or mutating controls, so a
  /// caller that wants the editable screen must still navigate to it.
  ///
  /// [projectName] and [sessionTitle] are display-only and deliberately
  /// ignored — the same session labelled differently is still the same screen.
  bool showsEditableLocation({required Uri location}) {
    if (location.path != Uri.parse(buildPath()).path) return false;
    return location.queryParameters[_readOnlyQueryParam] != true.toString();
  }
}

/// Archived sessions across every project, under the home's shared project
/// filter (D6).
class const AppRouteArchivedSessions() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.archivedSessions;

  @override
  String buildPath() => def.path;
}

class const AppRouteArchivedSessionDetail({
  required final String projectId,
  required final String? projectName,
  required final String sessionId,
  required final String? sessionTitle,
}) extends AppRoute {
  static const _projectIdPathParam = projectIdPathParam;
  static const _sessionIdPathParam = sessionIdPathParam;
  static const _nameQueryParam = projectNameQueryParam;
  static const _titleQueryParam = "title";

  /// Decodes from path/query parameter maps (inverse of [buildPath]).
  factory fromParams({
    required Map<String, String> pathParams,
    required Map<String, String> queryParams,
  }) {
    return AppRouteArchivedSessionDetail(
      projectId: pathParams[_projectIdPathParam] ?? (throw ArgumentError("Missing project identity")),
      projectName: queryParams[_nameQueryParam],
      sessionId: pathParams[_sessionIdPathParam] ?? (throw ArgumentError("Missing session identity")),
      sessionTitle: queryParams[_titleQueryParam],
    );
  }

  @override
  AppRouteDef get def => AppRouteDef.archivedSessionDetail;

  @override
  String buildPath() {
    final base = "/archived-sessions/${Uri.encodeComponent(projectId)}/${Uri.encodeComponent(sessionId)}";
    final queryParams = <String, String>{
      _nameQueryParam: ?projectName,
      _titleQueryParam: ?sessionTitle,
    };
    return _appendQuery(path: base, queryParameters: queryParams);
  }
}

/// The current computer's scheduled tasks, under Recurring and Once headings.
class const AppRouteScheduledTasks() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.scheduledTasks;

  @override
  String buildPath() => def.path;
}

/// The current computer's watched pull requests, a desktop page.
class const AppRoutePullRequests() extends AppRoute {
  @override
  AppRouteDef get def => AppRouteDef.pullRequests;

  @override
  String buildPath() => def.path;
}

/// One scheduled task's page: its run history and actions.
class const AppRouteScheduledTaskDetail({required final String taskId}) extends AppRoute {
  /// Decodes from path parameters (inverse of [buildPath]).
  factory fromParams({required Map<String, String> pathParams}) => AppRouteScheduledTaskDetail(
    taskId: pathParams[taskIdPathParam] ?? (throw ArgumentError("Missing task identity")),
  );

  @override
  AppRouteDef get def => AppRouteDef.scheduledTaskDetail;

  @override
  String buildPath() => "/scheduled-tasks/${Uri.encodeComponent(taskId)}";
}

/// The New task screen, or the same screen editing [taskId].
class const AppRouteScheduledTaskEditor({required final String? taskId}) extends AppRoute {
  /// Decodes from query parameters (inverse of [buildPath]).
  factory fromParams({required Map<String, String> queryParams}) =>
      AppRouteScheduledTaskEditor(taskId: queryParams[taskIdPathParam]);

  @override
  AppRouteDef get def => AppRouteDef.scheduledTaskEditor;

  @override
  String buildPath() => _appendQuery(path: def.path, queryParameters: {taskIdPathParam: ?taskId});
}
