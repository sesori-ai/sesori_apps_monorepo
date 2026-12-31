import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/rendering.dart" show RenderParagraph;
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _MockSecretsCubit() extends MockCubit<SecretsState> implements SecretsCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

final _now = DateTime.now().millisecondsSinceEpoch;

final _token = SesoriSecretSummary(
  id: "s1",
  title: "Sentry auth token",
  note: null,
  form: PageSecretForm.key,
  retention: PageSecretRetention.ephemeral,
  askedBy: "Builder",
  receivedAt: _now,
  expiresAt: _now + const Duration(hours: 14, minutes: 30).inMilliseconds,
  lastUsedAt: null,
  alwaysAllowed: true,
  usableBy: null,
  permission: null,
);

final _login = SesoriSecretSummary(
  id: "s2",
  title: "Staging login",
  note: null,
  form: PageSecretForm.usernamePassword,
  retention: PageSecretRetention.ephemeral,
  askedBy: "Tester",
  receivedAt: _now,
  expiresAt: _now + const Duration(hours: 3, minutes: 10).inMilliseconds,
  lastUsedAt: _now - const Duration(hours: 3).inMilliseconds,
  alwaysAllowed: false,
  usableBy: null,
  permission: null,
);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockSecretsCubit cubit;

  setUp(() => cubit = _MockSecretsCubit());

  Future<void> pump(WidgetTester tester, {required SecretsState state}) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: "/",
              builder: (_, _) => BlocProvider<SecretsCubit>.value(
                value: cubit,
                child: SecretsSettingsView(
                  chrome: SettingsPageOwnBar(title: "Secrets", connectionBanner: null),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens [secretId]'s ⋯ menu and picks Always allow or Ask each time.
  Future<void> choosePermission(WidgetTester tester, {required String secretId, required bool alwaysAllowed}) async {
    await tester.tap(find.byKey(ValueKey("secret-actions-$secretId")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey("secret-permission-$alwaysAllowed-$secretId")));
    await tester.pump();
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
    expect(find.text("Asked by Builder · 14h left"), findsOneWidget);
    expect(find.text("Never used"), findsOneWidget);
    expect(find.text("Last used 3h ago"), findsOneWidget);
  });

  group("the edit sheet", () {
    late List<({String secretId, String? title, String? note})> sent;
    late SecretUpdateResult result;

    setUp(() {
      sent = [];
      result = SecretUpdateResult.saved;
      when(
        () => cubit.update(
          secretId: any(named: "secretId"),
          title: any(named: "title"),
          note: any(named: "note"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((call) async {
        sent.add((
          secretId: call.namedArguments[#secretId] as String,
          title: call.namedArguments[#title] as String?,
          note: call.namedArguments[#note] as String?,
        ));
        return result;
      });
    });

    Future<void> open(WidgetTester tester, {required String title}) async {
      await pump(
        tester,
        state: SecretsReady(
          secrets: [
            _token.copyWith(title: title, note: "Reads crash reports"),
            _login,
          ],
          pending: const {},
        ),
      );
      await tester.tap(find.byKey(const ValueKey("secret-actions-s1")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey("secret-edit-s1")));
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester, {required String? name, required String? note}) async {
      if (name != null) await tester.enterText(find.byKey(const Key("secret-edit-name")), name);
      if (note != null) await tester.enterText(find.byKey(const Key("secret-edit-note")), note);
      await tester.tap(find.byKey(const Key("secret-edit-save")));
      await tester.pumpAndSettle();
    }

    final sheet = find.byKey(const Key("secret-edit-name"));

    testWidgets("sends nothing when nothing changed, as with an empty name", (tester) async {
      await open(tester, title: "Sentry auth token");
      expect(find.byKey(const ValueKey("secret-note-s1")), findsOneWidget);
      expect(find.byKey(const ValueKey("secret-note-s2")), findsNothing);
      await save(tester, name: " ", note: "Reads crash reports");
      expect(sent, isEmpty);
      expect(sheet, findsNothing);
    });

    testWidgets("cleans pasted text, and an empty note removes it", (tester) async {
      await open(tester, title: "Sentry auth token");
      await save(tester, name: "Sentry\u200B token:\r\ntest\tshop 👩‍💻 ", note: "");
      expect(sent, [(secretId: "s1", title: "Sentry token: test shop 👩‍💻", note: "")]);
    });

    testWidgets("leaves an old name with a line break alone when only the note changes", (tester) async {
      await open(tester, title: "Sentry\nauth token");
      await save(tester, name: null, note: "First\r\nsecond\uFEFF");
      expect(sent, [(secretId: "s1", title: null, note: "First\nsecond")]);
    });

    testWidgets("stays open with the text and the reason until it is saved", (tester) async {
      await open(tester, title: "Sentry auth token");
      await save(tester, name: "a" * 201, note: null);
      expect(find.text("Too long. Use at most 200 characters."), findsOneWidget);
      expect(sent, isEmpty);

      for (final (failure, reason) in [
        (SecretUpdateResult.refused, "Your computer doesn't accept this name or note. Change it and try again."),
        (SecretUpdateResult.failed, "Couldn't reach your computer. Try again."),
      ]) {
        result = failure;
        await save(tester, name: "Sentry: shop", note: null);
        expect(find.text(reason), findsOneWidget);
        expect(find.descendant(of: sheet, matching: find.text("Sentry: shop")), findsOneWidget);
      }

      result = SecretUpdateResult.saved;
      await save(tester, name: null, note: null);
      expect(sheet, findsNothing);
      expect(sent, hasLength(3));
    });
  });

  testWidgets("a save confirmed while the closed sheet slides away leaves the page open", (tester) async {
    final saved = Completer<SecretUpdateResult>();
    when(
      () => cubit.update(
        secretId: "s1",
        title: "Sentry: shop",
        note: null,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => saved.future);
    await pump(
      tester,
      state: SecretsReady(secrets: [_token], pending: const {}),
    );
    await tester.tap(find.byKey(const ValueKey("secret-actions-s1")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("secret-edit-s1")));
    await tester.pumpAndSettle();
    final name = find.byKey(const Key("secret-edit-name"));
    await tester.enterText(name, "Sentry: shop");
    await tester.tap(find.byKey(const Key("secret-edit-save")));
    await tester.pump();
    Navigator.of(tester.element(name)).pop();
    await tester.pump(const Duration(milliseconds: 20));
    expect(name, findsOneWidget);
    saved.complete(SecretUpdateResult.saved);
    await tester.pumpAndSettle();

    expect(name, findsNothing);
    expect(find.byType(SecretsSettingsView), findsOneWidget);
  });

  for (final (menuItem, button) in [("edit", "secret-edit-save"), ("remove", "settings-remove-confirm")]) {
    testWidgets("$menuItem still works after another secret above it was removed", (tester) async {
      when(
        () => cubit.update(
          secretId: "s1",
          title: "Sentry: shop",
          note: null,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => SecretUpdateResult.saved);
      when(
        () => cubit.remove(
          secretId: "s1",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => true);
      final states = StreamController<SecretsState>.broadcast();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: const SecretsLoading());
      await pump(
        tester,
        state: SecretsReady(secrets: [_login, _token], pending: const {}),
      );
      await tester.tap(find.byKey(const ValueKey("secret-actions-s1")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey("secret-$menuItem-s1")));
      await tester.pumpAndSettle();
      final left = SecretsReady(secrets: [_token], pending: const {});
      when(() => cubit.state).thenReturn(left);
      states.add(left);
      await tester.pumpAndSettle();
      if (menuItem == "edit") await tester.enterText(find.byKey(const Key("secret-edit-name")), "Sentry: shop");
      await tester.tap(find.byKey(Key(button)));
      await tester.pumpAndSettle();
      if (menuItem == "edit") {
        verify(
          () => cubit.update(
            secretId: "s1",
            title: "Sentry: shop",
            note: null,
            computer: any(named: "computer"),
          ),
        ).called(1);
      } else {
        verify(
          () => cubit.remove(
            secretId: "s1",
            computer: any(named: "computer"),
          ),
        ).called(1);
      }
    });
  }

  testWidgets("only a secret that is always allowed is tagged so", (tester) async {
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );

    expect(find.text("Always allowed"), findsOneWidget);
    expect(find.byKey(const ValueKey("secret-always-allowed-s1")), findsOneWidget);
    expect(find.byKey(const ValueKey("secret-always-allowed-s2")), findsNothing);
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

  testWidgets("the ⋯ menu checks the current permission", (tester) async {
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );

    Finder checkOn({required bool alwaysAllowed, required String secretId}) => find.descendant(
      of: find.byKey(ValueKey("secret-permission-$alwaysAllowed-$secretId")),
      matching: find.byIcon(TablerRegular.check),
    );

    await tester.tap(find.byKey(const ValueKey("secret-actions-s1")));
    await tester.pumpAndSettle();
    expect(find.text("Always allow"), findsOneWidget);
    expect(find.text("Ask each time"), findsOneWidget);
    expect(checkOn(alwaysAllowed: true, secretId: "s1"), findsOneWidget);
    expect(checkOn(alwaysAllowed: false, secretId: "s1"), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey("secret-actions-s2")));
    await tester.pumpAndSettle();
    expect(checkOn(alwaysAllowed: true, secretId: "s2"), findsNothing);
    expect(checkOn(alwaysAllowed: false, secretId: "s2"), findsOneWidget);
  });

  testWidgets("the ⋯ menu sets each secret's permission, and the current one sends nothing", (tester) async {
    when(
      () => cubit.setAlwaysAllowed(
        secretId: any(named: "secretId"),
        alwaysAllowed: any(named: "alwaysAllowed"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => true);
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );

    await choosePermission(tester, secretId: "s2", alwaysAllowed: true);
    await tester.pumpAndSettle();
    verify(
      () => cubit.setAlwaysAllowed(
        secretId: "s2",
        alwaysAllowed: true,
        computer: any(named: "computer"),
      ),
    ).called(1);

    await choosePermission(tester, secretId: "s1", alwaysAllowed: false);
    await tester.pumpAndSettle();
    verify(
      () => cubit.setAlwaysAllowed(
        secretId: "s1",
        alwaysAllowed: false,
        computer: any(named: "computer"),
      ),
    ).called(1);

    await choosePermission(tester, secretId: "s1", alwaysAllowed: true);
    await tester.pumpAndSettle();
    verifyNever(
      () => cubit.setAlwaysAllowed(
        secretId: "s1",
        alwaysAllowed: true,
        computer: any(named: "computer"),
      ),
    );
  });

  testWidgets("a permission the computer never got stays as it was and says why", (tester) async {
    when(
      () => cubit.setAlwaysAllowed(
        secretId: "s2",
        alwaysAllowed: true,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => false);
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );

    await choosePermission(tester, secretId: "s2", alwaysAllowed: true);
    await tester.pump();

    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    expect(find.byKey(const ValueKey("secret-always-allowed-s2")), findsNothing);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a permission the bridge took but never confirmed shows as the bridge holds it", (tester) async {
    final repository = _LostReplySecrets(secrets: [_token, _login]);
    final connectionService = MockConnectionService();
    when(() => connectionService.status).thenAnswer(
      (_) => BehaviorSubject.seeded(const ConnectionStatus.disconnected()),
    );
    when(() => connectionService.events).thenAnswer((_) => const Stream.empty());
    final realCubit = SecretsCubit(repository: repository, connectionService: connectionService);
    addTearDown(realCubit.close);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: "/",
              builder: (_, _) => BlocProvider<SecretsCubit>.value(
                value: realCubit,
                child: SecretsSettingsView(
                  chrome: SettingsPageOwnBar(title: "Secrets", connectionBanner: null),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await choosePermission(tester, secretId: "s2", alwaysAllowed: true);
    await tester.pump();

    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    expect(find.byKey(const ValueKey("secret-always-allowed-s2")), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a permission on its way shows progress on the menu and holds the row", (tester) async {
    when(() => cubit.state).thenReturn(
      SecretsReady(secrets: [_token], pending: const {"s1": SecretChange.permission}),
    );
    await _pumpBusy(tester: tester, cubit: cubit);

    final actions = tester.widget<PregoButtonsSolid>(find.byKey(const ValueKey("secret-actions-s1")));
    expect(actions.isLoading, isTrue);
    expect(actions.onPressed, isNull);
  });

  testWidgets("Remove asks first, and a cancel sends nothing", (tester) async {
    when(
      () => cubit.remove(
        secretId: "s2",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => false);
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
    await tester.tap(find.byKey(const Key("settings-remove-cancel")));
    await tester.pumpAndSettle();
    verifyNever(
      () => cubit.remove(
        secretId: "s2",
        computer: any(named: "computer"),
      ),
    );

    await openRemove();
    await tester.tap(find.byKey(const Key("settings-remove-confirm")));
    await tester.pump();
    await tester.pump();
    verify(
      () => cubit.remove(
        secretId: "s2",
        computer: any(named: "computer"),
      ),
    ).called(1);
    // The computer could not be reached: the user is told, not left guessing.
    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a removal on its way shows progress on the menu and holds the row", (tester) async {
    when(() => cubit.state).thenReturn(
      SecretsReady(secrets: [_token], pending: const {"s1": SecretChange.removal}),
    );
    await _pumpBusy(tester: tester, cubit: cubit);

    final actions = tester.widget<PregoButtonsSolid>(find.byKey(const ValueKey("secret-actions-s1")));
    expect(actions.isLoading, isTrue);
    expect(actions.onPressed, isNull);
  });

  group("with the real font on a narrow phone and large text", () {
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in ["Regular", "Medium"]) {
        font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
      }
      await font.load();
    });

    for (final (width, scale) in [(360.0, 1.3), (390.0, 2.0)]) {
      testWidgets("at ${width.toInt()} pt and ${(scale * 100).toInt()}% the tags wrap below a whole name", (
        tester,
      ) async {
        tester.view.physicalSize = Size(width * 3, 2400);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        when(() => cubit.state).thenReturn(
          SecretsReady(secrets: [_login.copyWith(alwaysAllowed: true)], pending: const {}),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: buildPregoThemeData(brightness: Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child ?? const SizedBox.shrink(),
            ),
            home: BlocProvider<SecretsCubit>.value(
              value: cubit,
              child: SecretsSettingsView(
                chrome: SettingsPageOwnBar(title: "Secrets", connectionBanner: null),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final title = find.text("Staging login");
        final paragraph = tester.renderObject<RenderParagraph>(title);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(paragraph.size.width, greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)));
        final tags = tester.getRect(find.byKey(const ValueKey("secret-tags-s2")));
        expect(tags.top, greaterThanOrEqualTo(tester.getRect(title).bottom));
        expect(find.byKey(const ValueKey("secret-always-allowed-s2")), findsOneWidget);
      });
    }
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

/// Pumps once, not to settle, as a spinner never settles.
Future<void> _pumpBusy({required WidgetTester tester, required SecretsCubit cubit}) async {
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
}

/// A bridge that applies a permission change but whose reply is lost.
final class _LostReplySecrets({required List<SesoriSecretSummary> secrets}) implements SecretsRepository {
  List<SesoriSecretSummary> _secrets = secrets;

  @override
  Future<SecretsLoadResult> list() async => SecretsLoaded(secrets: _secrets);

  @override
  Future<bool> remove({required OnlyComputer computer, required String secretId}) async => false;

  @override
  Future<SecretUpdateResult> update({
    required OnlyComputer computer,
    required String secretId,
    required String? title,
    required String? note,
  }) async => SecretUpdateResult.failed;

  @override
  Future<bool> setAlwaysAllowed({
    required OnlyComputer computer,
    required String secretId,
    required bool alwaysAllowed,
  }) async {
    _secrets = [
      for (final secret in _secrets) secret.id == secretId ? secret.copyWith(alwaysAllowed: alwaysAllowed) : secret,
    ];
    return false;
  }
}
