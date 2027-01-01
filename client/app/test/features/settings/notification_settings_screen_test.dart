import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get_it/get_it.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/features/settings/notification_settings_screen.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/test_helpers.dart";

const _preferences = NotificationPreferences(
  toggles: {
    NotificationCategory.aiInteraction: true,
    NotificationCategory.connectionStatus: true,
    NotificationCategory.systemUpdate: true,
    NotificationCategory.agentRequested: true,
    NotificationCategory.agentUrgent: true,
  },
  inboxThreshold: NotificationInboxThreshold.high,
);

class _MockNotificationPreferencesService() extends Mock implements NotificationPreferencesService;

class _MockNotificationRegistrationService() extends Mock implements NotificationRegistrationService;

Widget _app() {
  return BlocProvider<ConnectionOverlayCubit>.value(
    value: StubConnectionOverlayCubit(),
    child: MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const NotificationSettingsScreen(),
    ),
  );
}

void main() {
  late _MockNotificationPreferencesService service;
  late _MockNotificationRegistrationService registrationService;
  late FakeLifecycleSource lifecycleSource;

  setUpAll(() {
    registerFallbackValue(NotificationCategory.aiInteraction);
    registerFallbackValue(NotificationInboxThreshold.high);
  });

  setUp(() async {
    service = _MockNotificationPreferencesService();
    when(
      () => service.accountStatusStream,
    ).thenAnswer((_) => Stream.value(NotificationPreferencesAccountStatus.available));
    when(() => service.getAll()).thenAnswer(
      (_) async => _preferences,
    );
    when(
      () => service.setEnabled(
        category: any(named: "category"),
        enabled: any(named: "enabled"),
      ),
    ).thenAnswer(
      (invocation) async => switch (invocation.namedArguments[#enabled]) {
        final bool enabled => enabled,
        _ => throw StateError("Expected a boolean notification preference"),
      },
    );

    when(
      () => service.setInboxThreshold(threshold: any(named: "threshold")),
    ).thenAnswer(
      (invocation) async => switch (invocation.namedArguments[#threshold]) {
        final NotificationInboxThreshold threshold => threshold,
        _ => throw StateError("Expected an inbox threshold"),
      },
    );

    registrationService = _MockNotificationRegistrationService();
    when(() => registrationService.notificationPermission()).thenAnswer((_) async => NotificationPermission.granted);
    when(() => registrationService.openNotificationSettings()).thenAnswer((_) async {});
    lifecycleSource = FakeLifecycleSource();

    await GetIt.instance.reset();
    GetIt.instance.registerSingleton<NotificationPreferencesService>(service);
    GetIt.instance.registerSingleton<NotificationRegistrationService>(registrationService);
    GetIt.instance.registerSingleton<LifecycleSource>(lifecycleSource);
  });

  tearDown(() async {
    await GetIt.instance.reset();
    await lifecycleSource.dispose();
  });

  testWidgets("no permission notice while notifications are allowed", (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("notification_permission_off")), findsNothing);
  });

  testWidgets("blocked notifications show a notice that opens settings and leaves once allowed", (tester) async {
    when(() => registrationService.notificationPermission()).thenAnswer((_) async => NotificationPermission.denied);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("Notifications are off for Sesori"), findsOneWidget);
    expect(find.text("If you'd like alerts on this phone, you can turn them on in Settings."), findsOneWidget);
    // The preferences stay usable below the notice.
    expect(find.text("Questions and To-dos"), findsOneWidget);

    await tester.tap(find.byKey(const Key("notification_permission_open_settings")));
    await tester.pump();
    verify(() => registrationService.openNotificationSettings()).called(1);

    // The user allows notifications in OS settings and comes back.
    when(() => registrationService.notificationPermission()).thenAnswer((_) async => NotificationPermission.granted);
    lifecycleSource.emitState(LifecycleState.paused);
    lifecycleSource.emitState(LifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("notification_permission_off")), findsNothing);
  });

  testWidgets("tapping the row body toggles the preference", (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("Session messages"), findsNothing);
    await tester.tap(find.text("AI interactions"));
    await tester.pumpAndSettle();

    verify(
      () => service.setEnabled(category: NotificationCategory.aiInteraction, enabled: false),
    ).called(1);
  });

  testWidgets("Setup reminders keeps the stored system update preference", (tester) async {
    when(() => service.getAll()).thenAnswer(
      (_) async => _preferences.copyWith(toggles: {..._preferences.toggles, NotificationCategory.systemUpdate: false}),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("System updates"), findsNothing);
    final toggle = find.byKey(const ValueKey("notification_preference_switch_systemUpdate"));
    expect(tester.widget<PregoSwitch>(toggle).value, isFalse);

    await tester.tap(find.text("Setup reminders"));
    await tester.pumpAndSettle();
    verify(() => service.setEnabled(category: NotificationCategory.systemUpdate, enabled: true)).called(1);
  });

  testWidgets("row announces a single labelled toggle to assistive tech", (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final node = tester.getSemantics(find.text("AI interactions"));
    expect(node.label, contains("AI interactions"));
    expect(node.label, contains("Questions and permission requests from active AI sessions"));
    expect(node, isSemantics(hasToggledState: true, isToggled: true, hasTapAction: true));

    handle.dispose();
  });

  testWidgets("signed-out state does not remain on an indefinite loader", (tester) async {
    when(
      () => service.accountStatusStream,
    ).thenAnswer((_) => Stream.value(NotificationPreferencesAccountStatus.unavailable));

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("Notification preferences unavailable"), findsOneWidget);
    expect(find.byType(PregoActivityIndicator), findsNothing);
    verifyNever(() => service.getAll());
  });

  testWidgets("only the preference awaiting its API response shows inline loading", (tester) async {
    final aiResponse = Completer<bool>();
    when(
      () => service.setEnabled(
        category: NotificationCategory.aiInteraction,
        enabled: false,
      ),
    ).thenAnswer((_) => aiResponse.future);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text("AI interactions"));
    await tester.pump();

    expect(find.byKey(const ValueKey("notification_preference_loading_aiInteraction")), findsOneWidget);
    expect(find.byKey(const ValueKey("notification_preference_switch_aiInteraction")), findsNothing);
    expect(find.byKey(const ValueKey("notification_preference_switch_connectionStatus")), findsOneWidget);

    await tester.tap(find.text("AI interactions"));
    await tester.tap(find.text("Connection status"));
    await tester.pump();

    verify(
      () => service.setEnabled(category: NotificationCategory.aiInteraction, enabled: false),
    ).called(1);
    verify(
      () => service.setEnabled(category: NotificationCategory.connectionStatus, enabled: false),
    ).called(1);

    aiResponse.complete(false);
    await tester.pumpAndSettle();

    final aiSwitch = tester.widget<PregoSwitch>(
      find.byKey(const ValueKey("notification_preference_switch_aiInteraction")),
    );
    expect(aiSwitch.value, isFalse);
  });

  testWidgets("failed initial load can be retried", (tester) async {
    var attempt = 0;
    when(() => service.getAll()).thenAnswer((_) async {
      attempt++;
      if (attempt == 1) throw Exception("network unavailable");
      return _preferences;
    });
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load notification preferences"), findsOneWidget);

    await tester.tap(find.byKey(const Key("notification_preferences_retry")));
    await tester.pumpAndSettle();

    expect(find.text("AI interactions"), findsOneWidget);
    verify(() => service.getAll()).called(2);
  });

  testWidgets("the Sesori section shows the threshold and both agent toggles", (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("Sesori"), findsOneWidget);
    expect(find.text("Questions and To-dos"), findsOneWidget);
    expect(find.text("High and urgent"), findsOneWidget);
    expect(find.text("Alerts you asked for"), findsOneWidget);
    expect(find.text("Urgent alerts"), findsOneWidget);

    await tester.tap(find.text("Urgent alerts"));
    await tester.pumpAndSettle();

    verify(() => service.setEnabled(category: NotificationCategory.agentUrgent, enabled: false)).called(1);
  });

  testWidgets("picking a threshold saves it and shows the confirmed choice", (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("notification_inbox_threshold")));
    await tester.pumpAndSettle();

    expect(find.text("Off"), findsOneWidget);
    expect(find.text("Urgent only"), findsOneWidget);
    expect(find.text("Normal and above"), findsOneWidget);
    expect(find.text("All"), findsOneWidget);
    expect(find.text("Default"), findsOneWidget);

    await tester.tap(find.byKey(const Key("notification_inbox_threshold_urgent")));
    await tester.pumpAndSettle();

    verify(() => service.setInboxThreshold(threshold: NotificationInboxThreshold.urgent)).called(1);
    expect(find.text("Urgent only"), findsOneWidget);
    expect(find.text("High and urgent"), findsNothing);
  });
}
