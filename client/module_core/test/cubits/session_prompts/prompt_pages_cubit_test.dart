import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSessionRepository() extends Mock implements SessionRepository;

/// Prompt [number], written on the [number]th day of 2026.
SessionPromptIndexEntry _entry({required int number}) => SessionPromptIndexEntry.opener(
  messageId: "p$number",
  seq: number * 10,
  number: number,
  createdAt: DateTime(2026, 1, number, 9).millisecondsSinceEpoch,
  preview: "Prompt $number",
  invocation: null,
);

SessionPromptPageAvailable _page({required int from, required int to}) => SessionPromptPageAvailable(
  entries: [for (var number = from; number <= to; number++) _entry(number: number)],
  olderCursor: from == 1 ? null : from * 10,
  newerCursor: to == 9 ? null : to * 10,
  total: 9,
);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockSessionRepository repository;
  late Map<SessionPromptPagePosition, Completer<SessionPromptPageResult>> asked;

  setUpAll(() => registerFallbackValue(const SessionPromptPagePosition.newest()));

  setUp(() {
    repository = _MockSessionRepository();
    asked = {};
    when(
      () => repository.getPromptPage(
        computer: any(named: "computer"),
        sessionId: "s1",
        position: any(named: "position"),
        limit: PromptPagesCubit.pageSize,
      ),
    ).thenAnswer((call) {
      final position = call.namedArguments[#position];
      if (position is! SessionPromptPagePosition) throw StateError("no position");
      return (asked[position] = Completer()).future;
    });
  });

  Future<void> answer({
    required SessionPromptPagePosition position,
    required SessionPromptPageResult result,
  }) async {
    final request = asked.remove(position);
    if (request == null) throw StateError("not asked for ${position.toString()}");
    request.complete(result);
    await pumpEventQueue();
  }

  PromptPagesCubit openCubit() {
    final cubit = PromptPagesCubit(
      sessionRepository: repository,
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      sessionId: "s1",
    );
    addTearDown(cubit.close);
    return cubit;
  }

  PromptPagesLoaded loadedOf({required PromptPagesCubit cubit}) => switch (cubit.state) {
    final PromptPagesLoaded state => state,
    final other => fail("not loaded: ${other.toString()}"),
  };

  List<int?> numbersOf({required PromptPagesCubit cubit}) => [
    for (final entry in loadedOf(cubit: cubit).list.entries) entry.number,
  ];

  const newest = SessionPromptPagePosition.newest();

  test("opens at the newest prompts and joins older ones above them", () async {
    final cubit = openCubit();
    expect(cubit.state, const PromptPagesState.loading());
    await answer(
      position: newest,
      result: _page(from: 6, to: 9),
    );
    expect(numbersOf(cubit: cubit), [6, 7, 8, 9]);
    expect(loadedOf(cubit: cubit).total, 9);
    expect(loadedOf(cubit: cubit).older, PromptPageEdge.more);
    expect(loadedOf(cubit: cubit).newer, PromptPageEdge.end);

    unawaited(cubit.loadOlder());
    // The scroll that asked goes on asking.
    unawaited(cubit.loadOlder());
    expect(loadedOf(cubit: cubit).older, PromptPageEdge.loading);
    await answer(
      position: const SessionPromptPagePosition.before(seq: 60),
      result: _page(from: 1, to: 5),
    );
    expect(numbersOf(cubit: cubit), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(loadedOf(cubit: cubit).older, PromptPageEdge.end);

    await cubit.loadOlder();
    await cubit.loadNewer();
    expect(asked, isEmpty);
  });

  test("a failed page can be asked for again", () async {
    final cubit = openCubit();
    await answer(
      position: newest,
      result: _page(from: 6, to: 9),
    );
    unawaited(cubit.loadOlder());
    const before = SessionPromptPagePosition.before(seq: 60);
    await answer(
      position: before,
      result: SessionPromptPageFailure(error: ApiError.generic()),
    );
    expect(loadedOf(cubit: cubit).older, PromptPageEdge.failed);
    expect(numbersOf(cubit: cubit), [6, 7, 8, 9]);

    unawaited(cubit.loadOlder());
    await answer(
      position: before,
      result: _page(from: 1, to: 5),
    );
    expect(numbersOf(cubit: cubit), hasLength(9));
  });

  test("a date jump lands on the day's first prompt, with pages both ways", () async {
    final cubit = openCubit();
    await answer(
      position: newest,
      result: _page(from: 8, to: 9),
    );
    unawaited(cubit.jumpToDay(day: DateTime(2026, 1, 3, 15)));
    expect(loadedOf(cubit: cubit).pendingJump, PromptJump.loading);
    expect(numbersOf(cubit: cubit), [8, 9]);
    final firstJump = loadedOf(cubit: cubit).jump;
    await answer(
      position: SessionPromptPagePosition.date(at: DateTime(2026, 1, 3).millisecondsSinceEpoch),
      result: _page(from: 3, to: 5),
    );
    expect(numbersOf(cubit: cubit), [3, 4, 5]);
    expect(loadedOf(cubit: cubit).targetMessageId, "p3");
    expect(loadedOf(cubit: cubit).pendingJump, PromptJump.none);
    expect(loadedOf(cubit: cubit).jump, isNot(firstJump));

    unawaited(cubit.loadNewer());
    unawaited(cubit.loadOlder());
    await answer(
      position: const SessionPromptPagePosition.after(seq: 50),
      result: _page(from: 6, to: 9),
    );
    await answer(
      position: const SessionPromptPagePosition.before(seq: 30),
      result: _page(from: 1, to: 2),
    );
    expect(numbersOf(cubit: cubit), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(loadedOf(cubit: cubit).newer, PromptPageEdge.end);
  });

  test("a date after every prompt targets none of them", () async {
    final cubit = openCubit();
    await answer(
      position: newest,
      result: _page(from: 8, to: 9),
    );
    unawaited(cubit.jumpToDay(day: DateTime(2026, 2)));
    await answer(
      position: SessionPromptPagePosition.date(at: DateTime(2026, 2).millisecondsSinceEpoch),
      result: _page(from: 8, to: 9),
    );
    expect(loadedOf(cubit: cubit).targetMessageId, isNull);
  });

  test("a page asked for before a jump never joins the list after it", () async {
    final cubit = openCubit();
    await answer(
      position: newest,
      result: _page(from: 8, to: 9),
    );
    unawaited(cubit.loadOlder());
    unawaited(cubit.jumpToDay(day: DateTime(2026, 1, 3)));
    await answer(
      position: SessionPromptPagePosition.date(at: DateTime(2026, 1, 3).millisecondsSinceEpoch),
      result: _page(from: 3, to: 5),
    );
    await answer(
      position: const SessionPromptPagePosition.before(seq: 80),
      result: _page(from: 6, to: 7),
    );
    expect(numbersOf(cubit: cubit), [3, 4, 5]);
  });

  test("only the latest of two jumps lands, and a failed one keeps the list", () async {
    final cubit = openCubit();
    await answer(
      position: newest,
      result: _page(from: 8, to: 9),
    );
    unawaited(cubit.jumpToDay(day: DateTime(2026, 1, 3)));
    unawaited(cubit.jumpToLatest());
    await answer(
      position: SessionPromptPagePosition.date(at: DateTime(2026, 1, 3).millisecondsSinceEpoch),
      result: _page(from: 3, to: 5),
    );
    expect(numbersOf(cubit: cubit), [8, 9]);
    await answer(
      position: newest,
      result: SessionPromptPageFailure(error: ApiError.generic()),
    );
    expect(numbersOf(cubit: cubit), [8, 9]);
    expect(loadedOf(cubit: cubit).pendingJump, PromptJump.failed);
  });

  test("an older bridge is told apart from a failure, which can be retried", () async {
    final older = openCubit();
    await answer(position: newest, result: const SessionPromptPageUnsupported());
    expect(older.state, const PromptPagesState.unsupported());

    final failing = openCubit();
    await answer(
      position: newest,
      result: SessionPromptPageFailure(error: ApiError.generic()),
    );
    expect(failing.state, const PromptPagesState.failed());
    unawaited(failing.retry());
    await answer(
      position: newest,
      result: _page(from: 8, to: 9),
    );
    expect(numbersOf(cubit: failing), [8, 9]);
  });

  test("a prompt repeated by a renumbered history is listed once", () async {
    final cubit = openCubit();
    await answer(
      position: newest,
      result: _page(from: 6, to: 9),
    );
    unawaited(cubit.loadOlder());
    await answer(
      position: const SessionPromptPagePosition.before(seq: 60),
      result: _page(from: 4, to: 6),
    );
    expect(numbersOf(cubit: cubit), [4, 5, 6, 7, 8, 9]);
  });
}
