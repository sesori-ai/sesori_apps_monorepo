import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  group("AppRoute", () {
    test("an agent page round-trips an encoded identity and its name", () {
      const route = AppRoute.sesoriAgent(agentId: "agent/1 ?", name: "A & B");
      final uri = Uri.parse(route.buildPath());
      expect(uri.pathSegments.take(2), ["sesori", "agents"]);
      final decoded = AppRoute.fromDef(
        def: route.def,
        pathParams: {agentIdPathParam: uri.pathSegments[2]},
        queryParams: uri.queryParameters,
      );
      expect(decoded, isA<AppRouteSesoriAgent>().having((r) => r.agentId, "agentId", "agent/1 ?"));
      expect(decoded.buildPath(), route.buildPath());
    });

    test("Default input round-trips a parameterless settings route with a pinned screen name", () {
      const route = AppRoute.settingsDefaultInput();
      expect(route.buildPath(), "/settings/default-input");
      expect(
        AppRoute.fromDef(def: route.def, pathParams: const {}, queryParams: const {}),
        isA<AppRouteSettingsDefaultInput>(),
      );
      expect(AnalyticsScreen.settingsDefaultInput.wireValue, "settings_default_input");
    });

    test("the task editor round-trips a new task and an edited one", () {
      expect(const AppRoute.scheduledTaskEditor(taskId: null).buildPath(), "/scheduled-task-editor");
      for (final taskId in [null, "task 1"]) {
        final route = AppRoute.scheduledTaskEditor(taskId: taskId);
        final decoded = AppRoute.fromDef(
          def: route.def,
          pathParams: const {},
          queryParams: Uri.parse(route.buildPath()).queryParameters,
        );
        expect(decoded, isA<AppRouteScheduledTaskEditor>().having((route) => route.taskId, "taskId", taskId));
      }
    });

    test("settings Harnesses route round-trips its presentation", () {
      for (final presentation in HarnessSettingsPresentation.values) {
        final route = AppRoute.settingsHarnesses(presentation: presentation);

        expect(route.buildPath(), "/settings/harnesses?presentation=${presentation.name}");
        expect(
          AppRoute.fromDef(
            def: AppRouteDef.settingsHarnesses,
            pathParams: const {},
            queryParams: {harnessSettingsPresentationQueryParam: presentation.name},
          ),
          isA<AppRouteSettingsHarnesses>().having(
            (route) => route.presentation,
            "presentation",
            presentation,
          ),
        );
      }
    });

    test("settings Harnesses route without a known presentation decodes as a modal", () {
      for (final queryParams in [
        const <String, String>{},
        const {harnessSettingsPresentationQueryParam: "sheet"},
      ]) {
        expect(
          AppRoute.fromDef(
            def: AppRouteDef.settingsHarnesses,
            pathParams: const {},
            queryParams: queryParams,
          ),
          isA<AppRouteSettingsHarnesses>().having(
            (route) => route.presentation,
            "presentation",
            HarnessSettingsPresentation.modal,
          ),
        );
      }
    });

    test("harness detail encodes identity once and defaults presentation at the boundary", () {
      const id = "harness/with ? & symbols";
      for (final presentation in HarnessSettingsPresentation.values) {
        final uri = Uri.parse(AppRoute.settingsHarnessDetail(pluginId: id, presentation: presentation).buildPath());
        final decoded = AppRoute.fromDef(
          def: AppRouteDef.settingsHarnessDetail,
          pathParams: {pluginIdPathParam: uri.pathSegments.last},
          queryParams: uri.queryParameters,
        ) as AppRouteSettingsHarnessDetail;
        expect(decoded.pluginId, id);
        expect(decoded.presentation, presentation);
      }
      expect(
        AppRouteSettingsHarnessDetail.fromParams(
          pathParams: const {pluginIdPathParam: id},
          queryParams: const {},
        ).presentation,
        HarnessSettingsPresentation.modal,
      );
    });

    test("settings Harness management route is removed", () {
      expect(AppRouteDef.values.map((def) => def.name), isNot(contains("settingsHarnessManagement")));
      expect(AppRouteDef.values.map((def) => def.path), isNot(contains("/settings/harnesses/manage")));
    });

    test("session detail with name encodes path params exactly once and round-trips", () {
      const route = AppRoute.sessionDetail(
        projectId: "project/with?special&chars",
        projectName: "Project / Name?",
        sessionId: "session/with?special&chars",
        sessionTitle: "Title / Name?",
        readOnly: false,
      );

      final path = route.buildPath();
      final uri = Uri.parse(path);
      final decoded = AppRoute.fromDef(
        def: AppRouteDef.sessionDetail,
        pathParams: {
          "projectId": uri.pathSegments[1],
          "sessionId": uri.pathSegments[2],
        },
        queryParams: uri.queryParameters,
      );

      expect(path, startsWith("/sessions/project%2Fwith%3Fspecial%26chars/session%2Fwith%3Fspecial%26chars?"));
      expect(path, isNot(contains("%252F")));
      expect(decoded, isA<AppRouteSessionDetail>());
      final detail = decoded as AppRouteSessionDetail;
      expect(detail.projectId, "project/with?special&chars");
      expect(detail.projectName, "Project / Name?");
      expect(detail.sessionId, "session/with?special&chars");
      expect(detail.sessionTitle, "Title / Name?");
      expect(detail.readOnly, isFalse);
    });
  });
}
