import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/rendering.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/widgets/secret_input.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/computer_platform_fixture.dart";

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit;

class _MockInbox() extends Mock implements InboxRepository;

class _MockServers() extends Mock implements AddedMcpServersRepository;

class _MockProfiles() extends Mock implements SesoriProfileService;

class _MockSignIns() extends Mock implements AddedMcpSignInService;

const _key = "sk-FAKE-6f1c";
const _computer = OnlyComputer(bridgeId: "studio");

McpServerSetupConnection _web({required String address, bool needsKey = true}) => McpServerSetupConnection.web(
  address: address,
  signIn: needsKey ? AddedMcpServerSignIn.key : AddedMcpServerSignIn.none,
);

SesoriInboxTodo _setup({
  McpServerSetupConnection? connection,
  McpServerSetupReplaced? replaces,
  McpServerSetupAccess access = const McpServerSetupAccess.chosenAgents(
    agents: [McpServerSetupAgent(id: "marketing", name: "Marketing")],
  ),
  SesoriInboxTodoState state = const SesoriInboxTodoState.open(),
}) => SesoriInboxTodo(
  id: "setup",
  title: "Set up Typefully",
  details: "Everything the request says, for apps that can't show it.",
  summary: null,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: state,
  kind: SesoriInboxApproval.mcpServerSetup(
    serverName: "Typefully",
    connection: connection ?? _web(address: "https://mcp.typefully.com/mcp"),
    replaces: replaces,
    access: access,
    purpose: "Social posts",
    why: "Marketing needs it for the launch posts.",
  ),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  handedOverAt: null,
  returnedAt: null,
  notificationId: null,
  result: null,
);

final _moved = _setup(
  connection: _web(address: "https://new.typefully.com/mcp"),
  replaces: McpServerSetupReplaced(
    serverId: "s1",
    connection: _web(address: "https://old.typefully.com/mcp"),
  ),
);

InboxLoaded _loaded({List<SesoriInboxTodo> open = const [], List<SesoriInboxTodo> settled = const []}) => InboxLoaded(
  olderPages: const InboxOlder.none(),
  olderTodos: const InboxOlder.none(),
  filter: settled.isEmpty ? InboxFilter.open : InboxFilter.done,
  itemFilter: InboxItemFilter.none,
  waitingPages: const [],
  answeredPages: const [],
  openTodos: open,
  settledTodos: settled,
  todoOutcomes: const {},
  tracksRead: false,
  handsOver: false,
  handedOverPages: const [],
  handedOverTodos: const [],
);

void main() {
  late _MockInboxCubit inboxCubit;
  late _MockInbox inbox;
  late _MockServers servers;
  late _MockSignIns signIns;
  late _MockProfiles profiles;
  late StreamController<InboxState> states;

  final sheet = find.byType(SesoriTodoDetail);
  final keyField = find.byKey(const Key("sesori-setup-key"));
  final noteField = find.byKey(const Key("sesori-setup-note"));
  final allowButton = find.byKey(const Key("sesori-setup-allow"));
  final declineButton = find.byKey(const Key("sesori-setup-decline"));
  final cancelButton = find.byKey(const Key("sesori-setup-cancel"));
  final problem = find.byKey(const Key("sesori-setup-problem"));

  /// Whether the computer takes another sign-in than the request names.
  void computerTakes({required bool choice}) => when(() => profiles.computer).thenAnswer(
    (_) => BehaviorSubject.seeded(
      SesoriComputerState.ready(
        bridgeId: "studio",
        sesori: SesoriState(
          profiles: const [],
          eligibleHarnesses: const [],
          supportsAddedMcpSetupSignInChoice: choice,
        ),
        openProfile: const SesoriProfileSummary(
          id: "work",
          name: "Work",
          pluginId: "claude",
          openCount: 0,
          agentCount: 0,
          skillCount: 0,
          orchestrator: null,
        ),
      ),
    ).stream,
  );

  setUp(() {
    inboxCubit = _MockInboxCubit();
    when(() => inboxCubit.computer).thenReturn(_computer);
    inbox = _MockInbox();
    servers = _MockServers();
    signIns = _MockSignIns();
    profiles = _MockProfiles();
    computerTakes(choice: false);
    states = StreamController<InboxState>.broadcast();
    addTearDown(states.close);
    when(() => inboxCubit.markTodoRead(todoId: any(named: "todoId"))).thenAnswer((_) async {});
    when(() => inboxCubit.refresh()).thenAnswer((_) async {});
    when(
      () => servers.cancelAdd(
        computer: _computer,
        attemptId: any(named: "attemptId"),
      ),
    ).thenAnswer((_) async {});
  });

  /// The Inbox over which the To-do opens in the sheet or dialog the apps use.
  Future<void> pumpInbox(
    WidgetTester tester, {
    required SesoriInboxTodo todo,
    Size size = const Size(390, 844),
    double textScale = 1,
    PregoDesignSystem? theme,
    bool settled = false,
    BridgePlatform platform = BridgePlatform.macos,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      inboxCubit,
      states.stream,
      initialState: settled ? _loaded(settled: [todo]) : _loaded(open: [todo]),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [theme ?? PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child ?? const SizedBox(),
        ),
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider<InboxCubit>.value(value: inboxCubit),
              computerRunning(platform: platform),
            ],
            child: Builder(
              builder: (context) => SesoriInboxView(
                onOpenPage: ({required page}) {},
                onOpenTodo: ({required todo}) => unawaited(
                  showSesoriTodo(
                    context: context,
                    todo: todo,
                    openExternalLink: ({required url, required mode}) async => true,
                    createFilePreviewCubit: ({required reference, required computer}) => throw UnimplementedError(),
                    knownClosed: false,
                    createMcpSignInCubit: ({required inventory, required serverKey}) => throw UnimplementedError(),
                    createMcpServerSetupCubit: ({required computer, required todoId}) => McpServerSetupCubit(
                      inbox: inbox,
                      servers: servers,
                      signIns: signIns,
                      profiles: profiles,
                      computer: computer,
                      todoId: todoId,
                    ),
                    openIssueReportEditor: ({required context, required origin}) async {},
                    openSender: ({required agent}) {},
                  ),
                ),
                showsHeading: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {required SesoriInboxTodo todo, Size size = const Size(390, 844)}) async {
    await pumpInbox(tester, todo: todo, size: size);
    await tester.tap(find.byKey(const Key("sesori-todo-setup")));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    // In the middle, clear of the sheet's header.
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(target);
  }

  void onAllow(Future<McpServerSetupOutcome> Function() outcome) => when(
    () => inbox.allowSetup(
      computer: _computer,
      todoId: any(named: "todoId"),
      note: any(named: "note"),
      key: any(named: "key"),
      attemptId: any(named: "attemptId"),
    ),
  ).thenAnswer((_) => outcome());

  int allowed({String? note, String? key}) => verify(
    () => inbox.allowSetup(
      computer: _computer,
      todoId: "setup",
      note: note,
      key: key,
      attemptId: any(named: "attemptId"),
    ),
  ).callCount;

  String shown(WidgetTester tester) =>
      [for (final text in tester.widgetList<Text>(find.byType(Text))) ?text.data].join("\n");

  testWidgets("the row says what it is about and opens the whole request, which it can't answer itself", (
    tester,
  ) async {
    await pumpInbox(tester, todo: _setup());
    expect(find.widgetWithText(PregoTag, "Setup"), findsOneWidget);
    expect(find.widgetWithText(PregoTag, "Sesori"), findsOneWidget);
    expect(find.widgetWithText(PregoTag, "Approval"), findsNothing);
    expect(find.text("Set up Typefully"), findsOneWidget);
    expect(find.text("mcp.typefully.com · for Marketing · needs a key"), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key("sesori-todo-setup")), matching: find.byType(PregoButtonsSolid)),
      findsNothing,
      reason: "no Allow or Decline without the whole request",
    );
    expect(allowButton, findsNothing);

    await tester.tap(find.byKey(const Key("sesori-todo-setup")));
    await tester.pumpAndSettle();
    final text = shown(tester);
    for (final line in [
      "Sesori: “Marketing needs it for the launch posts.”",
      "Web address",
      "https://mcp.typefully.com/mcp",
      "What it's for",
      "Social posts",
      "Who can use it",
      "Marketing",
      "Tools",
      "All its tools run without asking",
      "The key is kept safely on your computer. Agents never see\u00a0it.",
    ]) {
      expect(text, contains(line));
    }
    expect(text, isNot(contains("this computer")));
    expect(text, isNot(contains("for apps that can't show it")));
  });

  testWidgets("on Linux a request says that its key or sign-in is not encrypted", (tester) async {
    for (final (signIn, line) in [
      (AddedMcpServerSignIn.key, "The key goes only to your computer."),
      (
        AddedMcpServerSignIn.browser,
        "Next, Typefully opens in your browser. Your sign\u2011in stays on your computer.",
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpInbox(
        tester,
        todo: _setup(
          connection: McpServerSetupConnection.web(address: "https://mcp.typefully.com/mcp", signIn: signIn),
        ),
        platform: BridgePlatform.linux,
      );
      await tester.tap(find.byKey(const Key("sesori-todo-setup")));
      await tester.pumpAndSettle();
      expect(
        find.text("$line Kept in a file only your account can read. Not encrypted."),
        findsOneWidget,
        reason: signIn.name,
      );
    }
  });

  testWidgets("a server for all agents without a key, on a port of its own", (tester) async {
    await open(
      tester,
      todo: _setup(
        connection: _web(address: "http://127.0.0.1:8080/mcp", needsKey: false),
        access: const McpServerSetupAccess.allAgents(),
      ),
    );
    expect(find.text("127.0.0.1:8080 · for all agents", skipOffstage: false), findsOneWidget);
    expect(find.text("All agents"), findsOneWidget);
    expect(keyField, findsNothing);

    onAllow(() async => const McpServerSetupAnswered());
    await tap(tester, allowButton);
    await tester.pumpAndSettle();
    expect(allowed(), 1);
    expect(sheet, findsNothing);
    verify(() => inboxCubit.refresh()).called(1);
  });

  testWidgets("Allow asks for the missing key, then sends what was typed once", (tester) async {
    await open(tester, todo: _setup());
    onAllow(() async => const McpServerSetupAnswered());
    await tap(tester, allowButton);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(problem).data, "Enter the key.");

    await tester.enterText(keyField, _key);
    await tester.pumpAndSettle();
    expect(problem, findsNothing, reason: "typing answers it");
    await tester.enterText(noteField, " Go ahead ");
    await tap(tester, allowButton);
    await tester.pumpAndSettle();
    expect(allowed(note: "Go ahead", key: _key), 1);
    expect(sheet, findsNothing);
  });

  testWidgets("the key is hidden, is no draft, and is gone once the page closes", (tester) async {
    await open(tester, todo: _setup());
    await tester.enterText(keyField, _key);
    final field = tester.widget<EditableText>(find.descendant(of: keyField, matching: find.byType(EditableText)));
    expect((field.obscureText, field.autocorrect, field.enableSuggestions), (true, false, false));
    expect(field.autofillHints, isNull);
    expect(find.text("Kept until you remove it"), findsOneWidget);
    await tap(tester, find.byKey(const Key("secret-input-eye")));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.descendant(of: keyField, matching: find.byType(EditableText))).obscureText,
      isFalse,
    );

    Navigator.of(tester.element(sheet)).pop();
    await tester.pumpAndSettle();
    expect(() => field.controller.addListener(() {}), throwsFlutterError, reason: "disposed with the page");
    await tester.tap(find.byKey(const Key("sesori-todo-setup")));
    await tester.pumpAndSettle();
    expect(find.text(_key), findsNothing);
    verifyNever(
      () => inbox.allowSetup(
        computer: _computer,
        todoId: any(named: "todoId"),
        note: any(named: "note"),
        key: any(named: "key"),
        attemptId: any(named: "attemptId"),
      ),
    );
  });

  testWidgets("Decline sends the note but never the key", (tester) async {
    await open(tester, todo: _setup());
    when(
      () => inbox.declineSetup(
        computer: _computer,
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => const McpServerSetupUnconfirmed());
    await tester.enterText(keyField, _key);
    await tester.enterText(noteField, "Not this one");
    await tap(tester, declineButton);
    await tester.pumpAndSettle();
    expect(problem, findsOneWidget);
    expect(find.text("Not this one"), findsOneWidget);

    when(
      () => inbox.declineSetup(
        computer: _computer,
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => const McpServerSetupAnswered());
    await tap(tester, declineButton);
    await tester.pumpAndSettle();
    verify(() => inbox.declineSetup(computer: _computer, todoId: "setup", note: "Not this one")).called(2);
    expect(sheet, findsNothing);
  });

  testWidgets("a note too long for the computer is not sent", (tester) async {
    await open(tester, todo: _setup());
    await tester.enterText(noteField, "x" * 4001);
    await tap(tester, declineButton);
    await tester.pumpAndSettle();
    verifyNever(
      () => inbox.declineSetup(
        computer: _computer,
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );
    expect(find.textContaining("4,000 characters"), findsOneWidget);
    expect(sheet, findsOneWidget);
  });

  for (final needsKey in [true, false]) {
    testWidgets("while the computer tries, Cancel takes Decline's place and nothing moves, "
        "${needsKey ? "with" : "without"} a key", (tester) async {
      Future<void> frames() async {
        // The button spins, so nothing ever settles.
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      final trying = find.text("Trying the server. This can take up to a minute.");
      double opacityOf(Finder text) =>
          tester.widget<AnimatedOpacity>(find.ancestor(of: text, matching: find.byType(AnimatedOpacity)).first).opacity;

      await open(
        tester,
        todo: _setup(
          connection: _web(address: "https://a.example/mcp", needsKey: needsKey),
        ),
      );
      // A failure from before keeps its room too.
      onAllow(() async => const McpServerSetupTryFailed(problem: AddedMcpServerProblem.keyRefused));
      if (needsKey) await tester.enterText(keyField, _key);
      await tap(tester, allowButton);
      await tester.pumpAndSettle();
      await tester.ensureVisible(declineButton);
      await tester.pumpAndSettle();
      final places = [
        for (final part in [sheet, noteField, allowButton, declineButton]) tester.getRect(part),
      ];
      expect(opacityOf(trying), 0);

      final running = Completer<McpServerSetupOutcome>();
      onAllow(() => running.future);
      await tester.tap(allowButton);
      await frames();
      expect(declineButton, findsNothing);
      expect(
        [
          for (final part in [sheet, noteField, allowButton, cancelButton]) tester.getRect(part),
        ],
        places,
      );
      expect((opacityOf(trying), opacityOf(problem)), (1, 0));

      await tester.tap(cancelButton);
      await tester.pumpAndSettle();
      verify(
        () => servers.cancelAdd(
          computer: _computer,
          attemptId: any(named: "attemptId"),
        ),
      ).called(1);
      expect(cancelButton, findsNothing);
      expect(tester.getRect(declineButton), places.last);
      if (needsKey) expect(tester.widget<SecretInput>(keyField).controller.text, _key);
      running.complete(const McpServerSetupAnswered());
      await tester.pumpAndSettle();
    });
  }

  testWidgets("a tap on Cancel as the try ends doesn't decline the request", (tester) async {
    await open(tester, todo: _setup());
    final running = Completer<McpServerSetupOutcome>();
    onAllow(() => running.future);
    await tester.enterText(keyField, _key);
    await tap(tester, allowButton);
    await tester.pump(const Duration(seconds: 1));
    final place = tester.getCenter(cancelButton);
    running.complete(const McpServerSetupTryFailed(problem: AddedMcpServerProblem.unreachable));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(place);
    await tester.pumpAndSettle();
    verifyNever(
      () => inbox.declineSetup(
        computer: _computer,
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );
    expect(declineButton, findsOneWidget);
  });

  testWidgets("closing the page stops the try", (tester) async {
    await open(
      tester,
      todo: _setup(connection: _web(address: "https://a.example/mcp", needsKey: false)),
    );
    onAllow(() => Completer<McpServerSetupOutcome>().future);
    await tap(tester, allowButton);
    await tester.pump(const Duration(seconds: 1));
    Navigator.of(tester.element(sheet)).pop();
    await tester.pumpAndSettle();
    verify(
      () => servers.cancelAdd(
        computer: _computer,
        attemptId: any(named: "attemptId"),
      ),
    ).called(1);
  });

  group("a failed try stays on the page, fields still filled, and says why", () {
    const again = "Decline it and";
    for (final (change, outcome, text) in [
      (false, AddedMcpServerProblem.keyRefused, "Typefully didn't accept this key. Nothing was added."),
      (true, AddedMcpServerProblem.keyRefused, "The old address stays."),
      (false, AddedMcpServerProblem.keyNeeded, "Nothing was added. $again tell Sesori that a key is needed."),
      (true, AddedMcpServerProblem.keyNeeded, "Nothing was changed. $again tell Sesori that a key is needed."),
      (false, AddedMcpServerProblem.redirect, "Nothing was added. $again ask Sesori for the final address."),
      (true, AddedMcpServerProblem.redirect, "Nothing was changed. $again ask Sesori for the final address."),
      (false, null, "The server may have been added."),
      (true, null, "The address may have been changed."),
    ]) {
      testWidgets("${outcome?.name ?? "connection lost"}${change ? " for a new address" : ""}", (tester) async {
        await open(tester, todo: change ? _moved : _setup());
        onAllow(
          () async => outcome == null ? const McpServerSetupUnconfirmed() : McpServerSetupTryFailed(problem: outcome),
        );
        await tester.enterText(keyField, _key);
        await tester.enterText(noteField, "Go");
        await tap(tester, allowButton);
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(problem).data, contains(text));
        expect(problem.hitTestable(), findsOneWidget, reason: "in sight");
        expect(tester.widget<SecretInput>(keyField).controller.text, _key);
        expect(tester.widget<PregoInputField>(noteField).controller.text, "Go");
        expect(
          allowed(note: "Go", key: _key),
          1,
          reason: "never sent again by itself",
        );
      });
    }
  });

  testWidgets("a new address shows the old one too, and that the key is needed again", (tester) async {
    await open(tester, todo: _moved);
    final text = shown(tester);
    for (final line in [
      "Old web address",
      "https://old.typefully.com/mcp",
      "New web address",
      "https://new.typefully.com/mcp",
      "Enter the key again for the new address.",
      "Allow and change",
    ]) {
      expect(text, contains(line));
    }
  });

  testWidgets("closed from elsewhere while open: the fields go, with the key, and it says how it ended", (
    tester,
  ) async {
    await open(tester, todo: _setup());
    await tester.enterText(keyField, _key);
    final typed = tester.widget<SecretInput>(keyField).controller;
    states.add(
      _loaded(
        settled: [_setup(state: const SesoriInboxTodoState.withdrawn(reason: "Sesori asked again.", settledAt: 5))],
      ),
    );
    await tester.pumpAndSettle();
    expect(allowButton, findsNothing);
    expect(() => typed.addListener(() {}), throwsFlutterError, reason: "the key went with the field");
    expect(find.descendant(of: sheet, matching: find.textContaining("Sesori asked again.")), findsOneWidget);
  });

  testWidgets("an answer that comes too late says so until the outcome arrives", (tester) async {
    await open(tester, todo: _setup());
    onAllow(() async => const McpServerSetupNotOpen());
    await tester.enterText(keyField, _key);
    await tap(tester, allowButton);
    await tester.pumpAndSettle();
    expect(allowButton, findsNothing);
    expect(find.byKey(const Key("sesori-todo-known-closed")), findsOneWidget);
    verify(() => inboxCubit.refresh()).called(1);
  });

  for (final (state, tag) in [
    (const SesoriInboxTodoState.done(note: "Go", settledAt: 5), "Allowed"),
    (const SesoriInboxTodoState.cantDo(note: "Not now", settledAt: 5), "Declined"),
  ]) {
    testWidgets("the history shows it as $tag, and it can't be answered again", (tester) async {
      await pumpInbox(tester, todo: _setup(state: state), settled: true);
      expect(find.textContaining(tag), findsWidgets);
      await tester.tap(find.text("Set up Typefully"));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(allowButton, findsNothing);
      expect(keyField, findsNothing);
    });
  }

  for (final (name, todo) in [
    ("connection", _setup(connection: const McpServerSetupConnection.unknown())),
    ("access", _setup(access: const McpServerSetupAccess.unknown())),
    (
      "sign-in",
      _setup(
        connection: const McpServerSetupConnection.web(
          address: "https://mcp.typefully.com/mcp",
          signIn: AddedMcpServerSignIn.unknown,
        ),
      ),
    ),
  ]) {
    testWidgets("a request with an unknown $name can't be answered here", (tester) async {
      await pumpInbox(tester, todo: todo);
      await tester.tap(find.text("Set up Typefully"));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(find.text("Approve"), findsNothing);
      expect(allowButton, findsNothing);
    });
  }

  for (final (name, theme) in [("light", PregoDesignSystem.light), ("dark", PregoDesignSystem.dark)]) {
    testWidgets("fits a small phone with the largest text and a computer window, $name", (tester) async {
      for (final (size, scale) in [(const Size(320, 640), 2.0), (const Size(1200, 800), 1.0)]) {
        await pumpInbox(tester, todo: _moved, size: size, textScale: scale, theme: theme);
        await tap(tester, find.byKey(const Key("sesori-todo-setup")));
        await tester.pumpAndSettle();
        await tester.ensureVisible(declineButton);
        expect(tester.takeException(), isNull);
        for (final button in [allowButton, declineButton]) {
          final label = find.descendant(of: button, matching: find.byType(RichText)).first;
          expect(tester.renderObject<RenderParagraph>(label).didExceedMaxLines, isFalse, reason: "not cut");
        }
        Navigator.of(tester.element(sheet)).pop();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets("a server with a sign-in in the browser is allowed by signing in", (tester) async {
    registerFallbackValue(_computer);
    registerFallbackValue(const AddedMcpSignInTarget.unknown());
    registerFallbackValue(({required AddedMcpSignInPhase phase}) {});
    final opened = Completer<void>();
    when(
      () => signIns.signIn(
        computer: any(named: "computer"),
        attemptId: any(named: "attemptId"),
        target: any(named: "target"),
        onPhase: any(named: "onPhase"),
      ),
    ).thenAnswer((call) async {
      if (call.namedArguments[#onPhase] case final void Function({required AddedMcpSignInPhase phase}) onPhase) {
        onPhase(
          phase: const AddedMcpSignInElsewhere(signInHost: "auth.example.org", serverHost: "mcp.typefully.com"),
        );
      }
      await opened.future;
      return const AddedMcpSignInRefused(problem: AddedMcpServerProblem.browserSignInUnavailable);
    });
    when(() => signIns.openPage(attemptId: any(named: "attemptId"))).thenAnswer((_) async => opened.complete());
    await open(
      tester,
      todo: _setup(
        connection: const McpServerSetupConnection.web(
          address: "https://mcp.typefully.com/mcp",
          signIn: AddedMcpServerSignIn.browser,
        ),
      ),
    );
    expect(keyField, findsNothing);
    expect(find.text("Allow and sign in"), findsOneWidget);
    await tap(tester, allowButton);
    await tester.pump(const Duration(milliseconds: 100));
    // The second tap of a double tap opens nothing.
    await tester.tap(allowButton, warnIfMissed: false);
    verifyNever(() => signIns.openPage(attemptId: any(named: "attemptId")));
    await tester.pumpAndSettle();
    expect(
      find.text("mcp.typefully.com then gets access to your account there."),
      findsOneWidget,
    );
    expect(find.text("Cancel"), findsOneWidget);
    await tap(tester, find.text("Open the sign-in page"));
    await tester.pumpAndSettle();
    verify(
      () => signIns.signIn(
        computer: _computer,
        attemptId: any(named: "attemptId"),
        target: const AddedMcpSignInTarget.setupRequest(todoId: "setup", note: null),
        onPhase: any(named: "onPhase"),
      ),
    ).called(1);
    expect(
      tester.widget<Text>(problem).data,
      contains("Decline, and tell Sesori in the note if Typefully gives out keys"),
    );
  });

  group("when the server wants another sign-in than the request names,", () {
    const web = "https://mcp.typefully.com/mcp";
    final reason = find.byKey(const Key("sesori-setup-reason"));
    final useKey = find.byKey(const Key("mcp-server-use-key"));
    final noKey = find.byKey(const Key("mcp-server-no-key"));
    late AddedMcpSignInOutcome signedIn;

    setUp(() {
      registerFallbackValue(_computer);
      registerFallbackValue(const AddedMcpSignInTarget.unknown());
      registerFallbackValue(({required AddedMcpSignInPhase phase}) {});
      computerTakes(choice: true);
      onAllow(() async => const McpServerSetupTryFailed(problem: AddedMcpServerProblem.keyNeeded));
      signedIn = const AddedMcpSignInRefused(problem: AddedMcpServerProblem.browserSignInUnavailable);
      when(
        () => signIns.signIn(
          computer: any(named: "computer"),
          attemptId: any(named: "attemptId"),
          target: any(named: "target"),
          onPhase: any(named: "onPhase"),
        ),
      ).thenAnswer((_) async => signedIn);
    });

    void neverSignedIn() => verifyNever(
      () => signIns.signIn(
        computer: any(named: "computer"),
        attemptId: any(named: "attemptId"),
        target: any(named: "target"),
        onPhase: any(named: "onPhase"),
      ),
    );

    Future<void> allow(WidgetTester tester) async {
      await tap(tester, allowButton);
      await tester.pumpAndSettle();
    }

    for (final change in [false, true]) {
      testWidgets("the card asks for it, and only the next tap signs in${change ? ", for a new address" : ""}", (
        tester,
      ) async {
        final connection = _web(address: web, needsKey: false);
        await open(
          tester,
          todo: change
              ? _setup(
                  connection: connection,
                  replaces: McpServerSetupReplaced(
                    serverId: "typefully",
                    connection: _web(address: "https://old.typefully.com/mcp", needsKey: false),
                  ),
                )
              : _setup(connection: connection),
        );
        expect(useKey, findsNothing);
        await allow(tester);
        expect(allowed(), 1);
        neverSignedIn();
        expect(
          tester.widget<Text>(reason).data,
          "Typefully wants you to sign in first. Nothing was ${change ? "changed" : "added"} yet.",
        );
        expect(problem, findsNothing);
        expect(find.text("Allow and sign in"), findsOneWidget);

        signedIn = const AddedMcpSignInDone();
        await allow(tester);
        verify(
          () => signIns.signIn(
            computer: _computer,
            attemptId: any(named: "attemptId"),
            target: const AddedMcpSignInTarget.setupRequest(todoId: "setup", note: null),
            onPhase: any(named: "onPhase"),
          ),
        ).called(1);
        expect(sheet, findsNothing);
      });
    }

    testWidgets("the key field opens when the browser can't, and what is below it stays in place", (tester) async {
      List<double> places() => [
        for (final part in [noteField, allowButton, declineButton]) tester.getTopLeft(part).dy,
      ];
      // The test font is wide, so the card needs a tall screen to fit.
      await open(
        tester,
        todo: _setup(
          connection: _web(address: web, needsKey: false),
        ),
        size: const Size(390, 1800),
      );
      final before = places();
      await allow(tester);
      expect(places(), before);
      final link = tester.getTopLeft(useKey);
      await allow(tester);
      expect(keyField, findsOneWidget);
      expect(places(), before);
      expect(tester.getTopLeft(noKey), link);
      expect(tester.widget<Text>(reason).data, contains("Typefully needs a key."));
      expect(tester.getBottomLeft(reason).dy, lessThan(tester.getTopLeft(keyField).dy));

      await tester.enterText(keyField, _key);
      await tester.pumpAndSettle();
      expect(reason, findsOneWidget, reason: "typing moves nothing");
      onAllow(() async => const McpServerSetupAnswered());
      await allow(tester);
      expect(allowed(key: _key), 1);
      expect(sheet, findsNothing);
    });

    testWidgets("a request that names a key can be tried without one, which never sends what was typed", (
      tester,
    ) async {
      await open(tester, todo: _setup());
      await tester.enterText(keyField, _key);
      await tap(tester, noKey);
      await tester.pumpAndSettle();
      expect(keyField, findsNothing);
      expect(find.text("Allow and add"), findsOneWidget);
      await allow(tester);
      expect(allowed(), 1);
      expect(find.text("Allow and sign in"), findsOneWidget);
      await tap(tester, useKey);
      await tester.pumpAndSettle();
      expect(keyField, findsOneWidget);
      expect(reason, findsNothing);
      neverSignedIn();
    });

    testWidgets("Allow with an empty key says what is missing and sends nothing", (tester) async {
      await open(
        tester,
        todo: _setup(
          connection: _web(address: web, needsKey: false),
        ),
      );
      await allow(tester);
      expect(allowed(), 1);
      Future<void> saysSo() async {
        for (final empty in ["", "  "]) {
          await tester.enterText(keyField, empty);
          await allow(tester);
          expect(tester.widget<Text>(problem).data, "Enter the key.");
          expect(problem.hitTestable(), findsOneWidget, reason: "in sight");
        }
        verifyNever(
          () => inbox.allowSetup(
            computer: _computer,
            todoId: any(named: "todoId"),
            note: any(named: "note"),
            key: any(named: "key"),
            attemptId: any(named: "attemptId"),
          ),
        );
      }

      // The user chose the key, then the browser can't be used.
      await tap(tester, useKey);
      await tester.pumpAndSettle();
      await saysSo();
      neverSignedIn();
      await tap(tester, noKey);
      await tester.pumpAndSettle();
      await allow(tester);
      expect(reason, findsOneWidget);
      await saysSo();
      expect(reason, findsOneWidget);
    });

    testWidgets("a request that names the browser takes a key once the browser can't", (tester) async {
      await open(
        tester,
        todo: _setup(
          connection: const McpServerSetupConnection.web(address: web, signIn: AddedMcpServerSignIn.browser),
        ),
      );
      expect(useKey, findsNothing);
      await allow(tester);
      expect(keyField, findsOneWidget);
      await tap(tester, noKey);
      await tester.pumpAndSettle();
      expect(find.text("Allow and sign in"), findsOneWidget);
      expect(find.textContaining("Next, Typefully opens in your browser."), findsOneWidget);
    });

    testWidgets("every step fits a small phone with the largest text", (tester) async {
      await pumpInbox(
        tester,
        todo: _setup(connection: _web(address: web, needsKey: false)),
        size: const Size(320, 640),
        textScale: 2,
      );
      await tap(tester, find.byKey(const Key("sesori-todo-setup")));
      await tester.pumpAndSettle();
      for (final part in [useKey, noKey]) {
        await allow(tester);
        expect(tester.takeException(), isNull);
        expect(reason.hitTestable(), findsOneWidget, reason: "in sight");
        for (final button in [part, allowButton]) {
          final label = find.descendant(of: button, matching: find.byType(RichText)).first;
          expect(tester.renderObject<RenderParagraph>(label).didExceedMaxLines, isFalse, reason: "not cut");
        }
      }
      expect(tester.getSize(find.text("Kept until you remove it")).width, lessThan(320 - 64));
    });
  });
}
