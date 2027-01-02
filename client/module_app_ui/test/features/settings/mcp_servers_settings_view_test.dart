import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/computer_platform_fixture.dart";

class _MockServersCubit() extends MockCubit<AddedMcpServersState> implements AddedMcpServersCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockAddCubit() extends MockCubit<AddMcpServerState> implements AddMcpServerCubit;

class _MockSignInCubit() extends MockCubit<McpServerSignInState> implements McpServerSignInCubit;

AddedMcpServerSummary _server({
  required String id,
  required AddedMcpServerSignIn signIn,
  required AddedMcpServerStatus status,
  required int? toolCount,
}) => AddedMcpServerSummary(
  id: id,
  name: "Server $id",
  signIn: signIn,
  status: status,
  users: AddedMcpServerUsers.all,
  toolCount: toolCount,
);

final _tickets = _server(
  id: "tickets",
  signIn: AddedMcpServerSignIn.key,
  status: AddedMcpServerStatus.ready,
  toolCount: 14,
);

AddedMcpServersReady _ready({required List<AddedMcpServerSummary> servers, bool canSignInInBrowser = false}) =>
    AddedMcpServersReady(
      profileId: "main",
      servers: servers,
      removing: const {},
      canSignInInBrowser: canSignInInBrowser,
    );

const _address = Key("add-mcp-server-address");
const _name = Key("add-mcp-server-name");
const _key = Key("add-mcp-server-key");
const _useKey = Key("mcp-server-use-key");
const _noKey = Key("mcp-server-no-key");
const _add = Key("add-mcp-server-add");
const _cancel = Key("add-mcp-server-cancel");

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockServersCubit servers;
  late _MockAddCubit adding;
  late _MockSignInCubit signingIn;
  late StreamController<AddMcpServerState> addStates;

  setUp(() {
    servers = _MockServersCubit();
    adding = _MockAddCubit();
    signingIn = _MockSignInCubit();
    addStates = StreamController.broadcast();
    addTearDown(addStates.close);
    whenListen(adding, addStates.stream, initialState: const AddMcpServerEditing(failure: null));
    when(adding.close).thenAnswer((_) async {});
    when(
      () => adding.add(
        name: any(named: "name"),
        address: any(named: "address"),
        key: any(named: "key"),
        canSignInInBrowser: any(named: "canSignInInBrowser"),
      ),
    ).thenAnswer((_) async {});
    when(servers.refresh).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester, {
    required AddedMcpServersState state,
    bool isDark = false,
    BridgePlatform platform = BridgePlatform.macos,
  }) async {
    when(() => servers.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(
          brightness: isDark ? Brightness.dark : Brightness.light,
          extensions: [if (isDark) PregoDesignSystem.dark else PregoDesignSystem.light],
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: "/",
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<AddedMcpServersCubit>.value(value: servers),
                  computerRunning(platform: platform),
                ],
                child: McpServersSettingsView(
                  chrome: SettingsPageOwnBar(title: "MCP servers", connectionBanner: null),
                  createAddCubit: ({required profileId}) => adding,
                  createSignInCubit: ({required serverId}) => signingIn,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> openSheet(WidgetTester tester, {BridgePlatform platform = BridgePlatform.macos}) async {
    await pump(
      tester,
      state: _ready(servers: const []),
      platform: platform,
    );
    await tester.tap(find.byKey(const Key("mcp-servers-add")));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, {required Key key}) async {
    // In the middle, clear of the bar over the page.
    await Scrollable.ensureVisible(tester.element(find.byKey(key)), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(key));
    await tester.pump();
  }

  /// A second of single frames: the sheet scrolls to what appeared once that
  /// has its height.
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(find.byKey(_address), " https://mcp.example.com ");
    await tester.enterText(find.byKey(_name), " Tickets ");
    await tapVisible(tester, key: _useKey);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_key), "made-up");
  }

  group("the list", () {
    testWidgets("says what each server needs, reason first", (tester) async {
      AddedMcpServerSummary asking({required AddedMcpServerSignIn signIn}) =>
          _server(id: signIn.name, signIn: signIn, status: AddedMcpServerStatus.signInNeeded, toolCount: 3);
      await pump(
        tester,
        state: _ready(
          servers: [
            _tickets,
            _server(
              id: "docs",
              signIn: AddedMcpServerSignIn.none,
              status: AddedMcpServerStatus.ready,
              toolCount: null,
            ),
            for (final signIn in AddedMcpServerSignIn.values) asking(signIn: signIn),
            _server(
              id: "new",
              signIn: AddedMcpServerSignIn.key,
              status: AddedMcpServerStatus.unknown,
              toolCount: null,
            ),
          ],
        ),
      );
      for (final text in [
        "All agents · 14 tools",
        "All agents",
        "The server refused your key. To use a new one, remove the server and add it again.",
        "The server no longer answers without a key. Remove it and add it again with one.",
        "Update the app to see its state",
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // A sign-in in the browser shares it with one this app doesn't know.
      expect(find.text("Sign in again"), findsNWidgets(2));
    });

    testWidgets("says who may use each server, with its tools when known", (tester) async {
      await pump(
        tester,
        state: _ready(
          servers: [
            for (final users in AddedMcpServerUsers.values)
              for (final toolCount in [14, 1, null])
                _tickets.copyWith(id: "${users.name}-$toolCount", users: users, toolCount: toolCount),
          ],
        ),
      );
      for (final users in ["All agents", "Some agents", "No agents", "Update the app to see its state"]) {
        for (final text in ["$users · 14 tools", "$users · 1 tool", users]) {
          expect(find.text(text, skipOffstage: false), findsOneWidget, reason: text);
        }
      }
    });

    testWidgets("says when it could not be loaded, and tries again", (tester) async {
      await pump(tester, state: const AddedMcpServersFailed());
      expect(find.text("Couldn't load the MCP servers"), findsOneWidget);
      await tester.tap(find.text("Retry"));
      verify(servers.refresh).called(1);
    });

    testWidgets("removes a server only after asking, and says when that failed", (tester) async {
      when(
        () => servers.remove(
          serverId: "tickets",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => false);
      Future<void> askToRemove() async {
        await tester.tap(find.byKey(const ValueKey("mcp-server-actions-tickets")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey("mcp-server-remove-tickets")));
        await tester.pumpAndSettle();
      }

      await pump(tester, state: _ready(servers: [_tickets]));
      await askToRemove();
      expect(find.text("Remove “Server tickets”?"), findsOneWidget);
      expect(find.textContaining("deletes its key"), findsOneWidget);
      await tester.tap(find.byKey(const Key("settings-remove-cancel")));
      await tester.pumpAndSettle();
      verifyNever(
        () => servers.remove(
          serverId: any(named: "serverId"),
          computer: any(named: "computer"),
        ),
      );

      await askToRemove();
      await tester.tap(find.byKey(const Key("settings-remove-confirm")));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      verify(
        () => servers.remove(
          serverId: "tickets",
          computer: any(named: "computer"),
        ),
      ).called(1);
      expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  });

  group("the add sheet", () {
    testWidgets("asks for what is missing before it tries", (tester) async {
      await openSheet(tester);
      await tapVisible(tester, key: _add);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("add-mcp-server-problem-address")), findsOneWidget);

      await tester.enterText(find.byKey(_address), "https://mcp.example.com");
      await tester.enterText(find.byKey(_name), "");
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("add-mcp-server-problem-address")), findsNothing);
      await tapVisible(tester, key: _add);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("add-mcp-server-problem-name")), findsOneWidget);

      await tester.enterText(find.byKey(_name), "Tickets");
      await tapVisible(tester, key: _useKey);
      await tapVisible(tester, key: _add);
      await tester.pumpAndSettle();
      expect(find.text("Enter the key."), findsOneWidget);
      verifyNever(
        () => adding.add(
          name: any(named: "name"),
          address: any(named: "address"),
          key: any(named: "key"),
          canSignInInBrowser: any(named: "canSignInInBrowser"),
        ),
      );
    });

    for (final (platform, how) in [
      (BridgePlatform.linux, " Kept in a file only your account can read. Not encrypted."),
      (BridgePlatform.unknown, ""),
    ]) {
      testWidgets("doesn't call a sign-in or key safe on a computer on ${platform.name}", (tester) async {
        await openSheet(tester, platform: platform);
        expect(
          find.text(
            "Agents send this server what they need for their work. "
            "If you sign in, your sign\u2011in stays on your computer.$how",
          ),
          findsOneWidget,
        );

        await tapVisible(tester, key: _useKey);
        await tester.pumpAndSettle();
        expect(find.text("The key goes only to your computer.$how"), findsOneWidget);
      });
    }

    testWidgets("sends the hidden key, and none once the user tries without it", (tester) async {
      await openSheet(tester);
      await fill(tester);
      expect(find.textContaining("The key is kept safely on your computer."), findsOneWidget);
      final field = find.descendant(of: find.byKey(_key), matching: find.byType(EditableText));
      expect(tester.widget<EditableText>(field).obscureText, isTrue);
      await tapVisible(tester, key: _add);
      verify(
        () => adding.add(
          name: "Tickets",
          address: "https://mcp.example.com",
          key: "made-up",
          canSignInInBrowser: false,
        ),
      ).called(1);

      // Quick changes of mind, while the field still moves.
      await tapVisible(tester, key: _noKey);
      await tapVisible(tester, key: _useKey);
      await tapVisible(tester, key: _noKey);
      await tester.pumpAndSettle();
      expect(find.byKey(_key), findsNothing);
      await tapVisible(tester, key: _add);
      verify(
        () => adding.add(name: "Tickets", address: "https://mcp.example.com", key: null, canSignInInBrowser: false),
      ).called(1);
      await tapVisible(tester, key: _useKey);
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byKey(_key), matching: find.text("made-up")), findsOneWidget);
    });

    testWidgets("shows it is trying, with a way out that keeps the fields", (tester) async {
      await openSheet(tester);
      await fill(tester);
      clearInteractions(adding);
      addStates.add(const AddMcpServerTrying(attemptId: "a1"));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Trying the server. This can take up to a minute."), findsOneWidget);
      expect(
        tester
            .widget<PregoButtonsSolid>(find.descendant(of: find.byKey(_add), matching: find.byType(PregoButtonsSolid)))
            .isLoading,
        isTrue,
      );

      await tester.ensureVisible(find.byKey(_cancel));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(_cancel));
      verify(adding.cancel).called(1);
      addStates.add(const AddMcpServerEditing(failure: null));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byKey(_key), matching: find.text("made-up")), findsOneWidget);
      verifyNever(adding.close);

      await tapVisible(tester, key: _cancel);
      await tester.pumpAndSettle();
      expect(find.byKey(_cancel), findsNothing, reason: "without a try it closes the sheet");
      verify(adding.close).called(1);
    });

    testWidgets("a press on Cancel that began during the try closes nothing", (tester) async {
      await openSheet(tester);
      await fill(tester);
      addStates.add(const AddMcpServerTrying(attemptId: "a1"));
      await pumpFrames(tester);
      final press = await tester.startGesture(tester.getCenter(find.byKey(_cancel)));
      addStates.add(const AddMcpServerEditing(failure: null));
      await tester.pump();
      await press.up();
      await tester.pumpAndSettle();
      expect(find.byKey(_cancel), findsOneWidget);

      await tapVisible(tester, key: _cancel);
      await tester.pumpAndSettle();
      expect(find.byKey(_cancel), findsNothing);
    });

    group("a key belongs to the server it was typed for:", () {
      const one = "https://one.example.com/mcp";
      const two = "https://two.example.org/mcp";
      const refused = AddMcpServerEditing(
        failure: AddMcpServerRefused(problem: AddedMcpServerProblem.keyNeeded, name: "Tickets"),
      );

      Future<void> type(WidgetTester tester, {required Key field, required String text}) async {
        await tester.showKeyboard(find.byKey(field));
        await tester.enterText(find.byKey(field), text);
        await tester.pumpAndSettle();
      }

      String typedKey(WidgetTester tester) => tester
          .widget<EditableText>(find.descendant(of: find.byKey(_key), matching: find.byType(EditableText)))
          .controller
          .text;

      List<Object?> sent() => verify(
        () => adding.add(
          name: any(named: "name"),
          address: captureAny(named: "address"),
          key: captureAny(named: "key"),
          canSignInInBrowser: any(named: "canSignInInBrowser"),
        ),
      ).captured;

      testWidgets("another address empties the field the user opened", (tester) async {
        await openSheet(tester);
        await type(tester, field: _address, text: one);
        await tapVisible(tester, key: _useKey);
        await type(tester, field: _key, text: "made-up");
        await type(tester, field: _address, text: two);
        expect(typedKey(tester), isEmpty);

        await tapVisible(tester, key: _add);
        await tester.pumpAndSettle();
        expect(find.text("Enter the key."), findsOneWidget);
        await type(tester, field: _key, text: "another");
        await tapVisible(tester, key: _add);
        expect(sent(), [two, "another"]);
      });

      testWidgets("the next server that asks gets an empty field", (tester) async {
        await openSheet(tester);
        await type(tester, field: _address, text: one);
        addStates.add(refused);
        await tester.pumpAndSettle();
        await type(tester, field: _key, text: "made-up");
        await type(tester, field: _address, text: two);
        await tapVisible(tester, key: _add);
        expect(sent(), [two, null]);
        addStates.add(const AddMcpServerTrying(attemptId: "a1"));
        await tester.pump();
        addStates.add(refused);
        await tester.pumpAndSettle();
        expect(typedKey(tester), isEmpty);
      });

      testWidgets("another path keeps it, also with the host in capitals", (tester) async {
        await openSheet(tester);
        await type(tester, field: _address, text: one);
        await tapVisible(tester, key: _useKey);
        await type(tester, field: _key, text: "made-up");
        await type(tester, field: _address, text: "https://ONE.example.com:443/v2/mcp");
        await tapVisible(tester, key: _add);
        expect(sent(), ["https://ONE.example.com:443/v2/mcp", "made-up"]);
      });

      testWidgets("the first address after it, however it is typed, and no other", (tester) async {
        await openSheet(tester);
        await tapVisible(tester, key: _useKey);
        await type(tester, field: _key, text: "made-up");
        for (final part in ["h", "https://o", "https://one", one]) {
          await type(tester, field: _address, text: part);
        }
        await tapVisible(tester, key: _add);
        expect(sent(), [one, "made-up"]);
        await type(tester, field: _address, text: two);
        expect(typedKey(tester), isEmpty);
      });
    });

    testWidgets("the keyboard goes from the address to the next field, then starts", (tester) async {
      await openSheet(tester);
      await tester.showKeyboard(find.byKey(_address));
      await tester.enterText(find.byKey(_address), "https://mcp.example.com");
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      final name = find.descendant(of: find.byKey(_name), matching: find.byType(EditableText));
      expect(tester.widget<EditableText>(name).focusNode.hasFocus, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      verify(
        () => adding.add(
          name: "mcp.example.com",
          address: "https://mcp.example.com",
          key: null,
          canSignInInBrowser: false,
        ),
      ).called(1);
    });

    testWidgets("a key can take over at any time, and ends what still runs", (tester) async {
      await openSheet(tester);
      await tester.enterText(find.byKey(_address), "https://mcp.example.com");
      for (final running in const <AddMcpServerState>[
        AddMcpServerTrying(attemptId: "a1"),
        AddMcpServerSigningIn(
          attemptId: "a1",
          phase: AddedMcpSignInElsewhere(signInHost: "auth.example.org", serverHost: "mcp.example.com"),
        ),
        AddMcpServerSigningIn(attemptId: "a1", phase: AddedMcpSignInInBrowser()),
      ]) {
        clearInteractions(adding);
        addStates.add(running);
        await pumpFrames(tester);
        await tester.pump(const Duration(seconds: 1));
        await Scrollable.ensureVisible(tester.element(find.byKey(_useKey)), alignment: 0.5);
        await tester.pump();
        await tester.tap(find.byKey(_useKey));
        verify(adding.cancel).called(1);
        addStates.add(const AddMcpServerEditing(failure: null));
        await tester.pumpAndSettle();
        expect(find.byKey(_key), findsOneWidget);
        expect(find.text("https://mcp.example.com"), findsOneWidget);
        expect(find.descendant(of: find.byKey(_name), matching: find.text("mcp.example.com")), findsOneWidget);
        await tapVisible(tester, key: _noKey);
        await tester.pumpAndSettle();
      }
    });

    testWidgets("a failed try keeps the address, name and key, and a closed sheet drops them", (tester) async {
      String typedIn(Key field) => tester
          .widget<EditableText>(find.descendant(of: find.byKey(field), matching: find.byType(EditableText)))
          .controller
          .text;
      await openSheet(tester);
      await fill(tester);
      await tapVisible(tester, key: _add);
      addStates.add(const AddMcpServerTrying(attemptId: "a1"));
      await tester.pump();
      addStates.add(
        const AddMcpServerEditing(
          failure: AddMcpServerRefused(problem: AddedMcpServerProblem.keyRefused, name: "Tickets"),
        ),
      );
      await tester.pumpAndSettle();
      expect(typedIn(_address), " https://mcp.example.com ");
      expect(typedIn(_name), " Tickets ");
      expect(typedIn(_key), "made-up");

      Navigator.of(tester.element(find.byKey(_key))).pop();
      await tester.pumpAndSettle();
      verify(adding.close).called(1);
      await tester.tap(find.byKey(const Key("mcp-servers-add")));
      await tester.pumpAndSettle();
      expect([typedIn(_address), typedIn(_name)], everyElement(isEmpty));
      await tapVisible(tester, key: _useKey);
      await tester.pumpAndSettle();
      expect(typedIn(_key), isEmpty);
    });

    testWidgets("closes once the server was added, and leaves the page", (tester) async {
      await openSheet(tester);
      addStates.add(const AddMcpServerDone());
      await tester.pumpAndSettle();
      expect(find.byKey(_add), findsNothing);
      expect(find.byType(McpServersSettingsView), findsOneWidget);
      verify(adding.close).called(1);
    });

    testWidgets("goes once the server was added, also from below what opened over it", (tester) async {
      await openSheet(tester);
      final navigator = Navigator.of(tester.element(find.byKey(_add)));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Text("over it")));
      await tester.pumpAndSettle();
      addStates.add(const AddMcpServerDone());
      await tester.pumpAndSettle();
      expect(find.text("over it"), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(_add), findsNothing);
      expect(find.byType(McpServersSettingsView), findsOneWidget);
    });

    testWidgets("has a sentence for every problem, and keeps the fields", (tester) async {
      await openSheet(tester);
      await fill(tester);
      // What each sentence is shown for; null is the lost connection.
      final sentences = <String, Set<AddedMcpServerProblem?>>{};
      for (final problem in [...AddedMcpServerProblem.values, null]) {
        final AddMcpServerFailure failure = problem == null
            ? const AddMcpServerUnconfirmed()
            : AddMcpServerRefused(problem: problem, name: "Tickets");
        addStates.add(const AddMcpServerTrying(attemptId: "a1"));
        await tester.pump();
        addStates.add(AddMcpServerEditing(failure: failure));
        await tester.pumpAndSettle();
        final mistake = find.byWidgetPredicate(
          (widget) => widget is Text && "${widget.key}".contains("add-mcp-server-problem-"),
        );
        // A server that wants a key gives a reason, which then stays.
        final shown = mistake.evaluate().isEmpty ? find.byKey(const Key("add-mcp-server-key-reason")) : mistake;
        sentences.putIfAbsent(tester.widget<Text>(shown).data ?? "", () => {}).add(problem);
        expect(find.descendant(of: find.byKey(_address), matching: find.textContaining("example")), findsOneWidget);
      }
      // This sheet answers no setup request, so its problem never comes here.
      expect(sentences.values.where((problems) => problems.length > 1), [
        {AddedMcpServerProblem.keyNeeded, AddedMcpServerProblem.browserSignInUnavailable},
        {AddedMcpServerProblem.setupClosed, AddedMcpServerProblem.unknown},
      ]);
      expect(sentences.keys, contains("Tickets didn't accept this key. Nothing was added. Check it and try again."));
      expect(sentences.keys.where((sentence) => sentence.contains("this computer")), isEmpty);
    });
  });

  for (final (label, size, isDark) in [
    ("a small phone", const Size(320, 568), false),
    ("a small phone in dark mode", const Size(320, 568), true),
    ("a desktop window", const Size(960, 760), false),
    ("a desktop window in dark mode", const Size(960, 760), true),
  ]) {
    testWidgets("everything fits on $label with double text size", (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pump(
        tester,
        isDark: isDark,
        state: _ready(
          servers: [
            _tickets,
            _tickets.copyWith(id: "2", name: "Averylongservername" * 4, status: AddedMcpServerStatus.signInNeeded),
          ],
        ),
      );
      await tapVisible(tester, key: const Key("mcp-servers-add"));
      await tester.pumpAndSettle();
      addStates.add(
        const AddMcpServerEditing(
          failure: AddMcpServerRefused(problem: AddedMcpServerProblem.keyRefused, name: "Tickets"),
        ),
      );
      await pumpFrames(tester);
      expect(find.byKey(const Key("add-mcp-server-problem-key")).hitTestable(), findsOneWidget);
      addStates.add(
        const AddMcpServerEditing(
          failure: AddMcpServerRefused(problem: AddedMcpServerProblem.keyNeeded, name: "Tickets"),
        ),
      );
      await pumpFrames(tester);
      final reason = find.byKey(const Key("add-mcp-server-key-reason"));
      expect(reason.hitTestable(), findsOneWidget);
      if (find.byType(PregoTopNavigationSheets).evaluate().isNotEmpty) {
        // Taller than the room there is, it starts below the sheet's header.
        expect(
          tester.getTopLeft(reason).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(find.byType(PregoTopNavigationSheets)).dy),
        );
      }
      addStates.add(const AddMcpServerTrying(attemptId: "a1"));
      await pumpFrames(tester);
      expect(find.byKey(_cancel).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("finds the sign-in itself: the browser, and the key when only that is left", (tester) async {
    await pump(tester, state: _ready(servers: const [], canSignInInBrowser: true));
    await tester.tap(find.byKey(const Key("mcp-servers-add")));
    await tester.pumpAndSettle();
    expect(find.byKey(_key), findsNothing);
    await tester.enterText(find.byKey(_address), "https://mcp.example.com/mcp");
    await tapVisible(tester, key: _add);
    verify(
      () => adding.add(
        name: "mcp.example.com",
        address: "https://mcp.example.com/mcp",
        key: null,
        canSignInInBrowser: true,
      ),
    ).called(1);

    addStates.add(
      const AddMcpServerSigningIn(
        attemptId: "try",
        phase: AddedMcpSignInElsewhere(signInHost: "auth.example.org", serverHost: "mcp.example.com"),
      ),
    );
    await pumpFrames(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Sign-in at"), findsOneWidget);
    expect(find.text("auth.example.org"), findsOneWidget);
    expect(
      find.text("mcp.example.com then gets access to your account there."),
      findsOneWidget,
    );
    expect(find.text("Open the sign-in page"), findsOneWidget);
    expect(find.byKey(_cancel), findsOneWidget);
    // What the page was asked for can't change below it.
    for (final field in [_address, _name]) {
      expect(tester.widget<PregoInputField>(find.byKey(field)).enabled, isFalse);
    }
    await tapVisible(tester, key: _add);
    verify(adding.openPage).called(1);

    addStates.add(const AddMcpServerSigningIn(attemptId: "try", phase: AddedMcpSignInInBrowser()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(_add), warnIfMissed: false);
    verifyNever(adding.openPage);
    await pumpFrames(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Approve access in your browser"), findsOneWidget);
    await tapVisible(tester, key: _add);
    verify(adding.openPage).called(1);

    addStates.add(
      const AddMcpServerEditing(
        failure: AddMcpServerSignInFailed(
          failure: AddedMcpSignInRefused(problem: AddedMcpServerProblem.browserSignInUnavailable),
          name: "Tickets",
        ),
      ),
    );
    await pumpFrames(tester);
    expect(
      find.text("Tickets needs a key. If it doesn't offer one, Sesori can't use it yet."),
      findsOneWidget,
    );
    expect(find.text("Open the sign-in page again"), findsNothing);
    final reason = find.byKey(const Key("add-mcp-server-key-reason"));
    expect(tester.getBottomLeft(reason).dy, lessThan(tester.getTopLeft(find.byKey(_key)).dy));
    // An empty key is never sent, and the tap says why.
    clearInteractions(adding);
    for (final empty in ["", "  "]) {
      await tester.enterText(find.byKey(_key), empty);
      await tapVisible(tester, key: _add);
      await tester.pumpAndSettle();
      expect(find.text("Enter the key.").hitTestable(), findsOneWidget);
    }
    verifyNever(
      () => adding.add(
        name: any(named: "name"),
        address: any(named: "address"),
        key: any(named: "key"),
        canSignInInBrowser: any(named: "canSignInInBrowser"),
      ),
    );
    await tester.enterText(find.byKey(_key), "made-up");
    await tester.pumpAndSettle();
    expect(find.text("Enter the key."), findsNothing);
    expect(reason, findsOneWidget, reason: "typing the key moves nothing");

    // Another address may be another server, which is asked again.
    await tester.enterText(find.byKey(_address), "https://other.example.com/mcp");
    await tester.pumpAndSettle();
    expect(find.byKey(_key), findsNothing);
    expect(reason, findsNothing);
    await tapVisible(tester, key: _add);
    verify(
      () => adding.add(
        name: "other.example.com",
        address: "https://other.example.com/mcp",
        key: null,
        canSignInInBrowser: true,
      ),
    ).called(1);

    // A name of the user's own, and a key they chose, stay.
    await tester.enterText(find.byKey(_name), "Tickets");
    await tapVisible(tester, key: _useKey);
    await tester.enterText(find.byKey(_address), "https://third.example.com/mcp");
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_key), "made-up");
    await tapVisible(tester, key: _add);
    verify(
      () => adding.add(
        name: "Tickets",
        address: "https://third.example.com/mcp",
        key: "made-up",
        canSignInInBrowser: true,
      ),
    ).called(1);
  });

  testWidgets("a double tap never opens a page on another host, which has to be seen first", (tester) async {
    when(
      () => adding.add(
        name: any(named: "name"),
        address: any(named: "address"),
        key: any(named: "key"),
        canSignInInBrowser: any(named: "canSignInInBrowser"),
      ),
    ).thenAnswer((_) async {
      addStates.add(
        const AddMcpServerSigningIn(
          attemptId: "try",
          phase: AddedMcpSignInElsewhere(signInHost: "auth.example.org", serverHost: "mcp.example.com"),
        ),
      );
    });
    await pump(tester, state: _ready(servers: const [], canSignInInBrowser: true));
    await tester.tap(find.byKey(const Key("mcp-servers-add")));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_address), "https://mcp.example.com");
    await tester.enterText(find.byKey(_name), "Tickets");
    await tapVisible(tester, key: _add);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("auth.example.org"), findsOneWidget);
    await tester.tap(find.byKey(_add), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    verifyNever(adding.openPage);
    expect(
      tester
          .widget<PregoButtonsSolid>(find.descendant(of: find.byKey(_add), matching: find.byType(PregoButtonsSolid)))
          .isLoading,
      isTrue,
    );

    await pumpFrames(tester);
    await tester.pump(const Duration(seconds: 1));
    await tapVisible(tester, key: _add);
    verify(adding.openPage).called(1);
  });

  testWidgets("a server whose sign-in ended offers to sign in again, and starts at once", (tester) async {
    final states = StreamController<McpServerSignInState>.broadcast();
    addTearDown(states.close);
    whenListen(signingIn, states.stream, initialState: const McpServerSignInReady(failure: null));
    when(signingIn.close).thenAnswer((_) async {});
    when(signingIn.signIn).thenAnswer((_) async {});
    await pump(
      tester,
      state: _ready(
        servers: [
          _server(
            id: "posts",
            signIn: AddedMcpServerSignIn.browser,
            status: AddedMcpServerStatus.signInNeeded,
            toolCount: null,
          ),
          _server(
            id: "docs",
            signIn: AddedMcpServerSignIn.none,
            status: AddedMcpServerStatus.signInNeeded,
            toolCount: null,
          ),
          _tickets,
        ],
        canSignInInBrowser: true,
      ),
    );
    expect(find.byKey(const ValueKey("mcp-server-sign-in-tickets")), findsNothing);
    expect(find.text("The server now wants you to sign in"), findsOneWidget);
    expect(find.byKey(const ValueKey("mcp-server-sign-in-docs")), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("mcp-server-sign-in-docs")));
    await tester.pumpAndSettle();
    expect(
      find.text("Server docs now wants you to sign in. Agents can't use it until you do."),
      findsOneWidget,
    );
    Navigator.of(tester.element(find.byKey(const Key("mcp-server-sign-in")))).pop();
    await tester.pumpAndSettle();
    clearInteractions(signingIn);
    await tester.tap(find.byKey(const ValueKey("mcp-server-sign-in-posts")));
    await tester.pumpAndSettle();
    verify(signingIn.signIn).called(1);
    expect(find.text("Server posts ended the sign-in. Agents can't use it until you sign in again."), findsOneWidget);

    states.add(
      const McpServerSignInRunning(
        attemptId: "try",
        phase: AddedMcpSignInElsewhere(signInHost: "auth.example.org", serverHost: "mcp.example.com"),
      ),
    );
    await pumpFrames(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text("mcp.example.com then gets access to your account there."),
      findsOneWidget,
    );
    await tester.tap(find.text("Open the sign-in page"));
    verify(signingIn.openPage).called(1);

    states.add(
      const McpServerSignInReady(failure: AddedMcpSignInRefused(problem: AddedMcpServerProblem.signInDeclined)),
    );
    await pumpFrames(tester);
    expect(find.text("You didn't allow access to Server posts. Nothing was saved."), findsOneWidget);
    states.add(const McpServerSignInDone());
    await pumpFrames(tester);
    expect(find.byKey(const Key("mcp-server-sign-in")), findsNothing);
  });
}
