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
  sesori("/sesori"),
  sesoriAgents("/sesori/agents"),
  sesoriAgent("/sesori/agents/:$agentIdPathParam"),
  sesoriCalendar("/sesori/calendar"),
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
  scheduledTasks("/scheduled-tasks"),
  scheduledTaskDetail("/scheduled-tasks/:$taskIdPathParam"),
  scheduledTaskEditor("/scheduled-task-editor"),
  pullRequests("/pull-requests"),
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
  const factory sesori() = AppRouteSesori;
  const factory sesoriAgents() = AppRouteSesoriAgents;
  const factory sesoriAgent({required String agentId, required String? name}) = AppRouteSesoriAgent;
  const factory sesoriCalendar() = AppRouteSesoriCalendar;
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
  const factory scheduledTasks() = AppRouteScheduledTasks;
  const factory scheduledTaskDetail({required String taskId}) = AppRouteScheduledTaskDetail;
  const factory scheduledTaskEditor({required String? taskId}) = AppRouteScheduledTaskEditor;
  const factory pullRequests() = AppRoutePullRequests;
  const factory sessionDetail({
    required String projectId,
    required String? projectName,
    required String sessionId,
    required String? sessionTitle,
    required bool readOnly,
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
      AppRouteDef.sesori => const AppRoute.sesori(),
      AppRouteDef.sesoriAgents => const AppRoute.sesoriAgents(),
      AppRouteDef.sesoriAgent => AppRouteSesoriAgent.fromParams(pathParams: pathParams, queryParams: queryParams),
      AppRouteDef.sesoriCalendar => const AppRoute.sesoriCalendar(),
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
      AppRouteDef.scheduledTasks => const AppRoute.scheduledTasks(),
      AppRouteDef.scheduledTaskDetail => AppRouteScheduledTaskDetail.fromParams(pathParams: pathParams),
      AppRouteDef.scheduledTaskEditor => AppRouteScheduledTaskEditor.fromParams(queryParams: queryParams),
      AppRouteDef.pullRequests => const AppRoute.pullRequests(),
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

class const AppRouteSessionDetail({
  required final String projectId,
  required final String? projectName,
  required final String sessionId,
  required final String? sessionTitle,
  required final bool readOnly,
}) extends AppRoute {
  static const _projectIdPathParam = projectIdPathParam;
  static const _sessionIdPathParam = sessionIdPathParam;
  static const _nameQueryParam = projectNameQueryParam;
  static const _titleQueryParam = "title";
  static const _readOnlyQueryParam = "readOnly";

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
