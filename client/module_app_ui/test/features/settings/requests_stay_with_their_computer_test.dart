import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/settings/widgets/host_update_row.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/api/mcp_api.dart";
import "package:sesori_dart_core/src/repositories/mcp_repository.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/computer_platform_fixture.dart";

class _MockAuthentication() extends Mock implements McpAuthenticationCubit;

class _MockUrlLauncher() extends Mock implements UrlLauncher;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit;

/// The real screens down to the request, with a confirmation open while the
/// app moves to another computer.
void main() {
  late TwoComputers computers;

  setUp(() {
    computers = TwoComputers();
    addTearDown(computers.dispose);
  });

  Future<void> pump(WidgetTester tester, {required List<BlocProvider> providers, required Widget child}) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: providers,
        child: MaterialApp.router(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: "/",
                builder: (_, _) => Scaffold(body: child),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.byWidgetPredicate((w) => w is PregoButtonsSolid && w.label == label);

  for (final switched in [false, true]) {
    final where = switched ? "is refused with a reason after a switch" : "reaches its computer";
    final expected = switched ? <String>[] : null;

    Future<void> confirm(WidgetTester tester, {required Finder confirmation}) async {
      if (switched) computers.switchToB();
      await tester.pumpAndSettle();
      await tester.tap(confirmation);
      await tester.pumpAndSettle();
      expect(computers.changes["b"]?.where((change) => change != "POST /mcp/inventory"), isEmpty);
    }

    testWidgets("a confirmed MCP action $where", (tester) async {
      const target = McpServerTarget(scope: McpHarnessScope(), serverKey: "fixture-server");
      const inventory = McpInventorySnapshot(
        scope: McpHarnessScope(),
        entries: [
          McpServerSnapshot(
            serverTarget: target,
            name: "Fixture server",
            description: null,
            endpointOrigin: null,
            connection: McpConnectionStatus(phase: McpConnectionPhase.connected),
            authorization: McpAuthorizationState.unknown,
            authentication: McpAuthenticationCapabilityAvailable(effectScope: McpActionEffectScope.harness),
            credentialForgetting: McpAuthenticationCapabilityAvailable(effectScope: McpActionEffectScope.harness),
            configuration: null,
            tools: McpToolsAvailable(tools: []),
            actions: [],
          ),
        ],
        servers: McpCatalogAvailable(),
        connectors: McpCatalogNotSupported(),
      );
      computers.answers["POST /mcp/inventory"] = () => (status: 200, body: inventory.toJson());
      computers.answers["POST /mcp/entry/action"] = () => (status: 200, body: const McpActionFailed().toJson());
      final service = McpService(
        repository: McpRepository(api: McpApi(client: computers.client)),
        connectionService: computers.connection,
        urlLauncher: _MockUrlLauncher(),
      );
      addTearDown(() => unawaited(service.dispose()));
      final authentication = _MockAuthentication();
      const signIn = McpAuthenticationClientState(
        observation: McpAuthenticationObserved(state: McpAuthenticationIdle(), refreshFailure: null),
        browser: McpAuthenticationBrowserIdle(),
        request: McpAuthenticationRequestIdle(),
      );
      when(() => authentication.state).thenReturn(signIn);
      when(() => authentication.stream).thenAnswer((_) => BehaviorSubject.seeded(signIn).stream);
      await pump(
        tester,
        providers: [
          BlocProvider<McpCubit>(
            create: (_) => McpCubit(
              service: service,
              request: const McpInventoryRequest(pluginId: "fixture", scope: McpHarnessScope()),
              mutationsAllowed: true,
            ),
          ),
          BlocProvider<McpActionCubit>(create: (_) => McpActionCubit(service: service)),
          BlocProvider<McpAuthenticationCubit>.value(value: authentication),
        ],
        child: const McpServerControlsView(target: target),
      );
      await tester.scrollUntilVisible(button("Forget credentials"), 200);
      await tester.tap(button("Forget credentials"));
      await tester.pumpAndSettle();

      await confirm(tester, confirmation: button("Forget credentials").last);

      expect(computers.changes["a"], contains("POST /mcp/inventory"));
      expect(computers.changes["a"]?.contains("POST /mcp/entry/action"), !switched);
      expect(
        find.text("The native action failed. Refresh the inventory before trying again.", skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets("a confirmed bridge restart $where", (tester) async {
      const installed = HostUpdateStatus.installed(version: "2.0.2", restartable: true);
      computers.answers["GET /host-update"] = () => (status: 200, body: installed.toJson());
      final repository = HostUpdateRepository(api: HostUpdateApi(client: computers.client));
      final tracker = BridgeRestartTracker(
        computers.connection,
        store: BridgeRestartStore(persister: InMemoryStringPersister()),
      );
      final restarts = HostRestartService(
        connectionService: computers.connection,
        repository: repository,
        bridgeRestartTracker: tracker,
      );
      final cubit = HostUpdateCubit(
        connectionService: computers.connection,
        repository: repository,
        restartImpactRepository: RestartImpactRepository(api: RestartImpactApi(client: computers.client)),
        activeBridgeLocality: const FakeActiveBridgeLocality(),
        bridgeRestartTracker: tracker,
        hostRestartService: restarts,
      );
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(restarts.dispose());
        unawaited(tracker.dispose());
      });
      final switcher = _MockComputerSwitcherCubit();
      when(() => switcher.state).thenReturn(
        ComputerSwitcherState(
          computers: [testBridgeSummary(id: "a", name: "Studio Mac")],
          targetId: "a",
          localId: null,
          waitingCounts: const {},
        ),
      );
      await pump(
        tester,
        providers: [
          BlocProvider<HostUpdateCubit>.value(value: cubit),
          BlocProvider<ComputerSwitcherCubit>.value(value: switcher),
        ],
        child: const HostUpdateRow(
          state: HostUpdateState.shown(status: installed, requesting: false, notRestarted: false),
          offline: false,
        ),
      );
      await tester.tap(find.byKey(const Key("host_update_setting")));
      await tester.pumpAndSettle();

      await confirm(tester, confirmation: find.byKey(const Key("restart_question_now")));

      expect(computers.changes["a"], expected ?? ["POST /host-update/restart"]);
      expect(find.text("Couldn't restart the bridge. Try again."), switched ? findsOneWidget : findsNothing);
      await tester.pump(PregoPopupAlertPresenter.defaultDuration);
      await tester.pumpAndSettle();
    });

    testWidgets("a confirmed removal of a secret $where", (tester) async {
      const secret = SesoriSecretSummary(
        id: "s1",
        title: "Fixture key",
        note: null,
        form: PageSecretForm.key,
        retention: PageSecretRetention.persistent,
        askedBy: "Builder",
        receivedAt: 1,
        expiresAt: null,
        lastUsedAt: null,
        alwaysAllowed: false,
        usableBy: null,
        permission: null,
      );
      computers.answers["GET /secrets"] = () => (status: 200, body: const SesoriSecretList(secrets: [secret]).toJson());
      await pump(
        tester,
        providers: [
          BlocProvider<SecretsCubit>(
            create: (_) => SecretsCubit(
              repository: SecretsRepository(api: SecretsApi(client: computers.client)),
              connectionService: computers.connection,
            ),
          ),
          computerRunning(platform: BridgePlatform.macos),
        ],
        child: SecretsSettingsView(chrome: SettingsPageOwnBar(title: "Secrets", connectionBanner: null)),
      );
      await tester.tap(find.byKey(const ValueKey("secret-s1")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey("secret-remove-s1")));
      await tester.pumpAndSettle();

      await confirm(tester, confirmation: find.byKey(const Key("settings-remove-confirm")));

      expect(computers.changes["a"], expected ?? ["POST /secrets/remove"]);
      expect(
        find.text("Couldn't reach your computer. Try again."),
        switched ? findsOneWidget : findsNothing,
      );
      await tester.pump(PregoPopupAlertPresenter.defaultDuration);
      await tester.pumpAndSettle();
    });
  }
}
