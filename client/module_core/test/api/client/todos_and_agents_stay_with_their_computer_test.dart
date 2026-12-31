import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../cubits/agents/sesori_agents_fixtures.dart";
import "../../helpers/test_helpers.dart";

class _MockSectionsStore() extends Mock implements InboxSectionsStore;

class _MockWatchRepository() extends Mock implements PullRequestWatchRepository;

class _MockAbortService() extends Mock implements SessionAbortService;

const _todo = SesoriInboxTodo(
  id: "dns",
  title: "Add the record",
  details: "",
  summary: null,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: SesoriInboxTodoState.open(),
  kind: SesoriInboxTodoOrdinary(),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  handedOverAt: null,
  result: null,
);

/// What is on screen can still be acted on while the app moves to another
/// computer: it reaches its own computer or none.
void main() {
  late TwoComputers computers;

  setUpAll(registerAllFallbackValues);

  setUp(() {
    computers = TwoComputers();
    addTearDown(computers.dispose);
  });

  group("To-dos", () {
    late InboxCubit inbox;
    late TodoNoteDraftRepository notes;

    setUp(() async {
      computers.answers["GET /inbox"] = () => (
        status: 200,
        body: const SesoriInbox(
          pages: [],
          todos: [_todo],
          settledPageCount: 0,
          settledTodoCount: 0,
          olderPages: null,
          olderTodos: null,
          unread: 1,
          handedOverPages: null,
          handedOverTodos: null,
        ).toJson(),
      );
      final profiles = MockSesoriProfileService();
      final shown = BehaviorSubject<SesoriComputerState>.seeded(
        const SesoriComputerState.ready(
          bridgeId: "a",
          sesori: SesoriState(profiles: [mainProfile], eligibleHarnesses: []),
          openProfile: mainProfile,
        ),
      );
      addTearDown(shown.close);
      when(() => profiles.computer).thenAnswer((_) => shown);
      final sections = _MockSectionsStore();
      when(
        () => sections.readExpanded(
          bridgeId: any(named: "bridgeId"),
          profileId: any(named: "profileId"),
        ),
      ).thenAnswer((_) async => const {});
      notes = TodoNoteDraftRepository();
      inbox = InboxCubit(
        profileService: profiles,
        inboxRepository: InboxRepository(
          api: InboxApi(client: computers.client),
          connectionService: computers.connection,
        ),
        connectionService: computers.connection,
        productAnalyticsService: stubbedProductAnalyticsService(),
        sectionsStore: sections,
        noteDrafts: notes,
        fileReferenceOpener: MockFileReferenceOpenService(),
        failureReporter: MockFailureReporter(),
      );
      addTearDown(inbox.close);
      await pumpEventQueue();
      expect(inbox.state, isA<InboxLoaded>());
      inbox.setTodoNote(todoId: "dns", note: "done it");
      computers.switchToB();
    });

    for (final (name, act) in <(String, Future<Object?> Function())>[
      ("done", () => inbox.markDone(todoId: "dns", note: "done it")),
      ("a rejection", () => inbox.reject(todoId: "dns", note: "done it")),
      ("an approval", () => inbox.answerApproval(todoId: "dns", decision: SesoriApprovalDecision.approve)),
      ("a request to refine", () => inbox.refine(todoId: "dns", note: "done it")),
      ("read", () => inbox.markTodoRead(todoId: "dns")),
    ]) {
      test("$name is not sent to another computer, and the note stays", () async {
        await act();
        await pumpEventQueue();

        expect(computers.changes, {"a": isEmpty, "b": isEmpty});
        expect(notes.get(todoId: "dns"), "done it");
      });
    }
  });

  group("agents", () {
    late SesoriAiWriteService writes;
    late AgentDetailCubit page;

    setUp(() {
      final profiles = MockSesoriProfileService();
      when(() => profiles.computer).thenAnswer((_) => BehaviorSubject.seeded(const SesoriComputerState.pending()));
      final agents = SesoriAgentsService(
        agentsRepository: AgentsRepository(api: AgentsApi(client: computers.client)),
        calendarRepository: MockCalendarRepository(),
        pullRequestWatchRepository: _MockWatchRepository(),
        sessionRepository: MockSessionRepository(),
        pluginManagementService: stubbedPluginManagementService(),
        profileService: profiles,
        connectionService: computers.connection,
      );
      writes = SesoriAiWriteService(agentsService: agents, connectionService: computers.connection);
      addTearDown(writes.dispose);
      page = AgentDetailCubit(
        agentId: "seo",
        profileService: profiles,
        agentsService: agents,
        sseEventTracker: MockSseEventTracker(),
        connectionService: computers.connection,
        abortService: _MockAbortService(),
        aiWriteService: writes,
      );
      addTearDown(page.close);
      computers.switchToB();
    });

    test("an open agent's actions are not sent to another computer", () async {
      expect(await page.setPaused(paused: true), AgentPauseOutcome.failed);
      expect(await page.setPaused(paused: false), AgentPauseOutcome.failed);
      expect(await page.removeWorktree(worktreeId: "worktree"), isA<AgentWorktreeRemoveFailed>());
      expect(computers.changes, {"a": isEmpty, "b": isEmpty});
    });
  });
}
