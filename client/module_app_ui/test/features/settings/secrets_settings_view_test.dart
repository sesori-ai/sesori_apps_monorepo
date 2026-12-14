import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _MockSecretsCubit() extends MockCubit<SecretsState> implements SecretsCubit;

final _now = DateTime.now().millisecondsSinceEpoch;

final _token = SesoriSecretSummary(
  id: "s1",
  title: "Sentry auth token",
  form: PageSecretForm.key,
  retention: PageSecretRetention.ephemeral,
  askedBy: "Builder",
  receivedAt: _now,
  expiresAt: _now + const Duration(hours: 14, minutes: 30).inMilliseconds,
  lastUsedAt: null,
  alwaysAllowed: true,
);

final _login = SesoriSecretSummary(
  id: "s2",
  title: "Staging login",
  form: PageSecretForm.usernamePassword,
  retention: PageSecretRetention.ephemeral,
  askedBy: "Tester",
  receivedAt: _now,
  expiresAt: _now + const Duration(hours: 3, minutes: 10).inMilliseconds,
  lastUsedAt: _now - const Duration(hours: 3).inMilliseconds,
  alwaysAllowed: false,
);

void main() {
  late _MockSecretsCubit cubit;

  setUp(() => cubit = _MockSecretsCubit());

  Future<void> pump(WidgetTester tester, {required SecretsState state}) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<SecretsCubit>.value(
          value: cubit,
          child: SecretsSettingsView(
            chrome: SettingsPageOwnBar(title: "Secrets", connectionBanner: null),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("lists each secret with its form, who asked, time left and last use", (tester) async {
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );

    expect(find.text("Deleted after a day"), findsOneWidget);
    expect(find.text("Kept until you remove them"), findsNothing);
    expect(find.text("Key"), findsOneWidget);
    expect(find.text("Login"), findsOneWidget);
    expect(find.text("Always allowed"), findsOneWidget);
    expect(find.text("Asked by Builder · 14h left"), findsOneWidget);
    expect(find.text("Never used"), findsOneWidget);
    expect(find.text("Last used 3h ago"), findsOneWidget);
  });

  testWidgets("a secret from a newer bridge still lists with the day-long ones, without a form tag", (tester) async {
    await pump(
      tester,
      state: SecretsReady(
        secrets: [
          _token.copyWith(
            id: "s9",
            title: "Future secret",
            form: PageSecretForm.unknown,
            retention: PageSecretRetention.unknown,
          ),
        ],
        pending: const {},
      ),
    );

    expect(find.text("Deleted after a day"), findsOneWidget);
    expect(find.text("Future secret"), findsOneWidget);
    expect(find.text("Key"), findsNothing);
    expect(find.byKey(const ValueKey("secret-actions-s9")), findsOneWidget);
  });

  testWidgets("Stop always allowing shows only where it is set, and sends", (tester) async {
    when(() => cubit.stopAlwaysAllowing(secretId: "s1")).thenAnswer((_) async => true);
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );

    await tester.tap(find.byKey(const ValueKey("secret-actions-s2")));
    await tester.pumpAndSettle();
    expect(find.text("Stop always allowing"), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey("secret-actions-s1")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("secret-stop-always-allowing-s1")));
    await tester.pumpAndSettle();
    verify(() => cubit.stopAlwaysAllowing(secretId: "s1")).called(1);
  });

  testWidgets("Remove asks first, and a cancel sends nothing", (tester) async {
    when(() => cubit.remove(secretId: "s2")).thenAnswer((_) async => false);
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );

    Future<void> openRemove() async {
      await tester.tap(find.byKey(const ValueKey("secret-actions-s2")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey("secret-remove-s2")));
      await tester.pumpAndSettle();
    }

    await openRemove();
    expect(find.text("Remove “Staging login”?"), findsOneWidget);
    expect(
      find.text("Your computer deletes it now. Tester has to ask you again the next time it needs this login."),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key("secret-remove-cancel")));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.remove(secretId: "s2"));

    await openRemove();
    await tester.tap(find.byKey(const Key("secret-remove-confirm")));
    await tester.pump();
    await tester.pump();
    verify(() => cubit.remove(secretId: "s2")).called(1);
    // The computer could not be reached: the user is told, not left guessing.
    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a secret with a change on its way holds its menu", (tester) async {
    when(() => cubit.state).thenReturn(SecretsReady(secrets: [_token], pending: const {"s1"}));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<SecretsCubit>.value(
          value: cubit,
          child: SecretsSettingsView(
            chrome: SettingsPageOwnBar(title: "Secrets", connectionBanner: null),
          ),
        ),
      ),
    );
    await tester.pump();
    final actions = tester.widget<PregoButtonsSolid>(find.byKey(const ValueKey("secret-actions-s1")));
    expect(actions.isLoading, isTrue);
    expect(actions.onPressed, isNull);
  });

  testWidgets("no secrets shows the empty state", (tester) async {
    await pump(
      tester,
      state: const SecretsReady(secrets: [], pending: {}),
    );
    expect(find.text("No secrets yet"), findsOneWidget);
  });

  testWidgets("an old bridge asks for a Sesori update on the computer", (tester) async {
    await pump(tester, state: const SecretsNeedBridgeUpdate());
    expect(find.text("Update Sesori on your computer to manage secrets."), findsOneWidget);
  });
}
