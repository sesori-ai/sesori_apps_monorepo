import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:clock/clock.dart";
import "package:flutter/rendering.dart" show RenderParagraph;
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/widgets/choice_row.dart";
import "package:sesori_app_ui/src/widgets/facts_box.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/computer_platform_fixture.dart";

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
  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(Duration.zero);
  });

  late _MockSecretsCubit cubit;

  setUp(() => cubit = _MockSecretsCubit());

  Future<void> pump(
    WidgetTester tester, {
    required SecretsState state,
    BridgePlatform platform = BridgePlatform.macos,
  }) async {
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
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<SecretsCubit>.value(value: cubit),
                  computerRunning(platform: platform),
                ],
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

  /// Opens [secretId] and picks [choice]: ask, time or always.
  Future<void> choosePermission(WidgetTester tester, {required String secretId, required String choice}) async {
    await tester.tap(find.byKey(ValueKey("secret-$secretId")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey("secret-permission-$choice-$secretId")));
    await tester.pump();
  }

  /// What the row of [secretId] is marked with.
  String? mark(WidgetTester tester, {required String secretId}) => tester
      .widgetList<PregoTag>(
        find.descendant(of: find.byKey(ValueKey("secret-$secretId")), matching: find.byType(PregoTag)),
      )
      .map((tag) => tag.label)
      .singleOrNull;

  testWidgets("lists each secret on one line for its name and one for its note, marked with whether it asks", (
    tester,
  ) async {
    const long = "Card reader key for the shop, the market stand and the van that drives to the villages";
    await pump(
      tester,
      state: SecretsReady(
        secrets: [
          _token,
          _login.copyWith(title: long, note: "$long\n$long"),
        ],
        pending: const {},
      ),
    );

    expect(find.text("Deleted after a day"), findsOneWidget);
    expect(find.text("Kept until you remove them"), findsNothing);
    expect(mark(tester, secretId: "s1"), "Always allowed");
    expect(mark(tester, secretId: "s2"), "Asks each time");
    final name = tester.renderObject<RenderParagraph>(find.text(long));
    final note = tester.renderObject<RenderParagraph>(find.byKey(const ValueKey("secret-note-s2")));
    for (final line in [name, note]) {
      expect(line.didExceedMaxLines, isTrue);
      expect(line.size.height, lessThan(40));
    }
  });

  testWidgets("a secret opens in full, and says exactly who may use it and when it is deleted", (tester) async {
    final secret = _login.copyWith(
      note: "Reads the bookings.\nChanges nothing.",
      usableBy: ["Orders", "Website", "Sesori"],
      permission: const SesoriSecretPermission.ask(endedAt: null),
    );
    await pump(
      tester,
      state: SecretsReady(secrets: [secret, _token], pending: const {}),
    );
    await tester.tap(find.byKey(const ValueKey("secret-s2")));
    await tester.pumpAndSettle();

    final facts = find.byType(FactsBox);
    for (final text in ["Can be used by", "Orders, Website and Sesori", "Login", "3h ago"]) {
      expect(
        find.descendant(of: facts, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(find.descendant(of: facts, matching: find.textContaining("In 3 hours")), findsOneWidget);
    expect(find.text("Reads the bookings.\nChanges nothing."), findsNWidgets(2), reason: "the row and in full");
    expect(tester.widget<ChoiceRow>(find.byKey(const ValueKey("secret-permission-ask-s2"))).selected, isTrue);
  });

  group("a permission for a time", () {
    SesoriSecretSummary allowed({required Map<String, Duration> left}) => _login.copyWith(
      retention: PageSecretRetention.persistent,
      expiresAt: null,
      usableBy: ["Orders", "Sesori"],
      permission: SesoriSecretPermission.forTime(
        times: [
          for (final MapEntry(:key, :value) in left.entries)
            SesoriSecretTime(agentName: key, until: clock.now().add(value).millisecondsSinceEpoch),
        ],
      ),
    );
    bool selected(WidgetTester tester, {required String choice}) =>
        tester.widget<ChoiceRow>(find.byKey(ValueKey("secret-permission-$choice-s2"))).selected;

    testWidgets("shows its end and what is left, and that it is over once the clock says so", (tester) async {
      var now = DateTime(2026, 5, 4, 16, 30);
      await withClock(Clock(() => now), () async {
        const left = Duration(hours: 2, minutes: 10);
        await pump(
          tester,
          state: SecretsReady(
            secrets: [
              allowed(left: {"Orders": left, "Sesori": left}),
            ],
            pending: const {},
          ),
        );
        expect(mark(tester, secretId: "s2"), startsWith("Until "));
        await tester.tap(find.byKey(const ValueKey("secret-s2")));
        await tester.pumpAndSettle();
        expect(find.textContaining("2h 10m left"), findsOneWidget);
        expect(selected(tester, choice: "time"), isTrue);

        now = now.add(const Duration(minutes: 1));
        await tester.pump(const Duration(minutes: 1));
        expect(find.textContaining("2h 9m left"), findsOneWidget);

        now = DateTime(2026, 5, 4, 18, 40);
        await tester.pump(const Duration(minutes: 1));
        await tester.pumpAndSettle();
        expect(find.textContaining("The allowed time ended at "), findsOneWidget);
        expect(selected(tester, choice: "ask"), isTrue);
        expect(selected(tester, choice: "time"), isFalse);
        expect(mark(tester, secretId: "s2"), "Asks each time");
      });
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("rounds what is left to the minute, never to 0m and without empty parts", (tester) async {
      final picked = DateTime(2026, 5, 4, 12);
      var now = picked;
      await withClock(Clock(() => now), () async {
        for (final (chosen, passed, shown) in const [
          (Duration(hours: 4), Duration.zero, "4h left"),
          (Duration(hours: 4), Duration(seconds: 3), "4h left"),
          // The computer's clock is ahead of the phone's.
          (Duration(hours: 4), Duration(seconds: -3), "4h left"),
          (Duration(hours: 4), Duration(seconds: 50), "3h 59m left"),
          (Duration(days: 7), Duration(seconds: 3), "7d left"),
          (Duration(days: 7), Duration(minutes: 1), "6d 23h left"),
          (Duration(minutes: 5), Duration(minutes: 4, seconds: 50), "1m left"),
        ]) {
          now = picked;
          final secret = allowed(left: {"Orders": chosen, "Sesori": chosen});
          now = picked.add(passed);
          await tester.pumpWidget(const SizedBox());
          await pump(
            tester,
            state: SecretsReady(secrets: [secret], pending: const {}),
          );
          await tester.tap(find.byKey(const ValueKey("secret-s2")));
          await tester.pumpAndSettle();
          expect(find.textContaining(", $shown"), findsOneWidget, reason: "$chosen, $passed later");
        }
      });
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("names the agents it counts for when it isn't all of them", (tester) async {
      await withClock(Clock.fixed(DateTime(2026, 5, 4, 16, 30)), () async {
        await pump(
          tester,
          state: SecretsReady(
            secrets: [
              allowed(left: const {"Orders": Duration(minutes: 40)}),
            ],
            pending: const {},
          ),
        );
        await tester.tap(find.byKey(const ValueKey("secret-s2")));
        await tester.pumpAndSettle();
        expect(find.textContaining(RegExp("^Orders · Until .*, 40m left")), findsOneWidget);
      });
    });

    testWidgets("is set for everyone the sheet names, for a time or up to a picked end", (tester) async {
      final sent = <Duration>[];
      when(
        () => cubit.allowForTime(
          computer: any(named: "computer"),
          secretId: "s2",
          time: any(named: "time"),
        ),
      ).thenAnswer((call) async {
        if (call.namedArguments[#time] case final Duration time) sent.add(time);
        return true;
      });
      final now = DateTime(2026, 5, 4, 16, 30);
      await withClock(Clock.fixed(now), () async {
        await pump(
          tester,
          state: SecretsReady(
            secrets: [
              allowed(left: const {}).copyWith(permission: const SesoriSecretPermission.ask(endedAt: null)),
            ],
            pending: const {},
          ),
        );
        await choosePermission(tester, secretId: "s2", choice: "time");
        await tester.pumpAndSettle();
        expect(
          find.text("Orders and Sesori can use it without asking until then, also for commands waiting now."),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key("sesori-secret-time-240")));
        await tester.pump();
        await tester.tap(find.byKey(const Key("sesori-secret-time-allow")));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey("secret-permission-time-s2")));
        await tester.pumpAndSettle();
        final another = tester.widget<PregoDateTimeField>(find.byKey(const Key("sesori-secret-time-another-end")));
        expect(another.maximum, now.add(const Duration(days: 30)));
        another.onChanged(DateTime(2026, 5, 6, 9));
        await tester.pump();
        await tester.tap(find.text("Allow until then"));
        await tester.pumpAndSettle();
      });
      expect(sent, const [Duration(hours: 4), Duration(hours: 40, minutes: 30)]);
    });

    testWidgets("isn't offered by an older bridge, and a kind from a newer one is never shown as allowed", (
      tester,
    ) async {
      await pump(
        tester,
        state: SecretsReady(
          secrets: [
            _login,
            _token.copyWith(permission: const SesoriSecretPermission.unknown()),
          ],
          pending: const {},
        ),
      );
      expect(mark(tester, secretId: "s1"), null);
      await tester.tap(find.byKey(const ValueKey("secret-s2")));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey("secret-permission-always-s2")), findsOneWidget);
      expect(find.byKey(const ValueKey("secret-permission-time-s2")), findsNothing);
      Navigator.of(tester.element(find.byType(ChoiceRow).first)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey("secret-s1")));
      await tester.pumpAndSettle();
      expect(tester.widgetList<ChoiceRow>(find.byType(ChoiceRow)).where((row) => row.selected), isEmpty);
    });
  });

  testWidgets("the open details close once the secret is gone, also under another sheet", (tester) async {
    final states = StreamController<SecretsState>.broadcast();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: const SecretsLoading());
    await pump(
      tester,
      state: SecretsReady(secrets: [_token, _login], pending: const {}),
    );
    await tester.tap(find.byKey(const ValueKey("secret-s1")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("secret-edit-s1")));
    await tester.pumpAndSettle();
    final left = SecretsReady(secrets: [_login], pending: const {});
    when(() => cubit.state).thenReturn(left);
    states.add(left);
    await tester.pumpAndSettle();
    expect(find.byType(FactsBox), findsNothing);
    expect(find.byKey(const Key("secret-edit-name")), findsOneWidget, reason: "what is typed stays");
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
      await tester.tap(find.byKey(const ValueKey("secret-s1")));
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
    await tester.tap(find.byKey(const ValueKey("secret-s1")));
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
      await tester.tap(find.byKey(const ValueKey("secret-s1")));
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

  testWidgets("a secret from a newer bridge still lists with the day-long ones, without its type", (tester) async {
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
    await tester.tap(find.byKey(const ValueKey("secret-s9")));
    await tester.pumpAndSettle();
    expect(find.text("Type"), findsNothing);
  });

  testWidgets("the details set each secret's permission, and the current one sends nothing", (tester) async {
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

    await choosePermission(tester, secretId: "s2", choice: "always");
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(ChoiceRow).first)).pop();
    await tester.pumpAndSettle();
    verify(
      () => cubit.setAlwaysAllowed(
        secretId: "s2",
        alwaysAllowed: true,
        computer: any(named: "computer"),
      ),
    ).called(1);

    await choosePermission(tester, secretId: "s1", choice: "ask");
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(ChoiceRow).first)).pop();
    await tester.pumpAndSettle();
    verify(
      () => cubit.setAlwaysAllowed(
        secretId: "s1",
        alwaysAllowed: false,
        computer: any(named: "computer"),
      ),
    ).called(1);

    await choosePermission(tester, secretId: "s1", choice: "always");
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

    await choosePermission(tester, secretId: "s2", choice: "always");
    await tester.pump();

    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    expect(mark(tester, secretId: "s2"), "Asks each time");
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
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<SecretsCubit>.value(value: realCubit),
                  computerRunning(platform: BridgePlatform.macos),
                ],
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

    await choosePermission(tester, secretId: "s2", choice: "always");
    await tester.pump();

    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    expect(mark(tester, secretId: "s2"), "Always allowed");
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a change on its way shows in the row and holds the choices", (tester) async {
    for (final change in SecretChange.values) {
      when(() => cubit.state).thenReturn(SecretsReady(secrets: [_token], pending: {"s1": change}));
      await tester.pumpWidget(const SizedBox());
      await _pumpBusy(tester: tester, cubit: cubit);
      final row = find.byKey(const ValueKey("secret-s1"));
      expect(find.descendant(of: row, matching: find.byType(PregoActivityIndicator)), findsOneWidget);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final always = tester.widget<ChoiceRow>(find.byKey(const ValueKey("secret-permission-always-s1")));
      expect(always.busy, change == SecretChange.permission);
      expect(always.onTap, isNull);
      expect(
        tester.widget<PregoButtonsSolid>(find.byKey(const ValueKey("secret-remove-s1"))).isLoading,
        change == SecretChange.removal,
      );
    }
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
      await tester.tap(find.byKey(const ValueKey("secret-s2")));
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

  group("with the real font on a narrow phone and large text", () {
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in ["Regular", "Medium"]) {
        font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
      }
      await font.load();
    });

    for (final (width, scale) in [(360.0, 1.3), (320.0, 2.0)]) {
      testWidgets("at ${width.toInt()} pt and ${(scale * 100).toInt()}% the list, the details and the times fit", (
        tester,
      ) async {
        tester.view.physicalSize = Size(width * 3, 2100);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final until = DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch;
        await pump(
          tester,
          state: SecretsReady(
            secrets: [
              _login.copyWith(
                title: "Read-only sales database password",
                note: "Reads yesterday's sales for the accountant",
                expiresAt: null,
                usableBy: ["Newsletter and customer announcements", "Sesori"],
                permission: SesoriSecretPermission.forTime(
                  times: [SesoriSecretTime(agentName: "Newsletter and customer announcements", until: until)],
                ),
              ),
            ],
            pending: const {},
          ),
        );
        expect(tester.takeException(), isNull);
        final name = tester.widget<Text>(find.text("Read-only sales database password"));
        expect(name.maxLines, scale > 1.3 ? 2 : 1);
        await tester.tap(find.byKey(const ValueKey("secret-s2")));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final remove = find.byKey(const ValueKey("secret-remove-s2"));
        await tester.ensureVisible(remove);
        await tester.pumpAndSettle();
        expect(remove.hitTestable(), findsOneWidget);
        final change = find.byKey(const ValueKey("secret-permission-time-s2"));
        await tester.ensureVisible(change);
        await tester.pumpAndSettle();
        await tester.tap(change);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final allow = find.byKey(const Key("sesori-secret-time-allow"));
        await tester.ensureVisible(allow);
        await tester.pumpAndSettle();
        expect(allow.hitTestable(), findsOneWidget);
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

  for (final (platform, secrets, says) in [
    (
      BridgePlatform.linux,
      [_login, _login.copyWith(id: "s3", retention: PageSecretRetention.persistent)],
      findsOneWidget,
    ),
    (BridgePlatform.linux, [_login], findsNothing),
    (BridgePlatform.macos, [_login.copyWith(retention: PageSecretRetention.persistent)], findsNothing),
  ]) {
    testWidgets("${platform.name} with ${secrets.length} secrets says how the lasting ones are kept", (tester) async {
      await pump(
        tester,
        state: SecretsReady(secrets: secrets, pending: const {}),
        platform: platform,
      );
      expect(find.text("Kept in a file only your account can read. Not encrypted."), says);
    });
  }
}

/// Pumps once, not to settle, as a spinner never settles.
Future<void> _pumpBusy({required WidgetTester tester, required SecretsCubit cubit}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<SecretsCubit>.value(value: cubit),
          computerRunning(platform: BridgePlatform.macos),
        ],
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
  Future<bool> allowForTime({
    required OnlyComputer computer,
    required String secretId,
    required Duration time,
  }) async => false;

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
