import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSessionRepository() extends Mock implements SessionRepository;

const _excerpt = SessionPromptExcerpt(before: "a ", match: "cake", after: "");

SessionSearchMatch _match({required String id, required int seq}) => SessionSearchMatch(
  messageId: id,
  seq: seq,
  createdAt: null,
  author: SessionSearchAuthor.user,
  excerpt: _excerpt,
);

SessionSearchAvailable _results({required List<SessionSearchMatch> matches, required int? nextCursor}) =>
    SessionSearchAvailable(matches: matches, nextCursor: nextCursor, total: 7);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockSessionRepository repository;
  late Map<(String, int?), Completer<SessionSearchResult>> asked;

  /// Whose messages the latest search asked for.
  SessionSearchAuthor? author;

  setUp(() {
    repository = _MockSessionRepository();
    asked = {};
    when(
      () => repository.searchSession(
        computer: any(named: "computer"),
        sessionId: "s1",
        query: any(named: "query"),
        author: any(named: "author"),
        limit: MessageSearchCubit.pageSize,
        before: any(named: "before"),
      ),
    ).thenAnswer((call) {
      final (query, before) = (call.namedArguments[#query], call.namedArguments[#before]);
      final asksFor = call.namedArguments[#author];
      if (query is! String || before is! int? || asksFor is! SessionSearchAuthor?) {
        throw StateError("unexpected request");
      }
      author = asksFor;
      return (asked[(query, before)] = Completer()).future;
    });
  });

  /// Runs [body] with a cubit on a clock that only [FakeAsync.elapse] moves.
  void withCubit(void Function({required FakeAsync time, required MessageSearchCubit cubit}) body) => fakeAsync((time) {
    final cubit = MessageSearchCubit(
      sessionRepository: repository,
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      sessionId: "s1",
    );
    body(time: time, cubit: cubit);
    unawaited(cubit.close());
    time.flushMicrotasks();
  });

  void answer({
    required FakeAsync time,
    required (String, int?) request,
    required SessionSearchResult result,
  }) {
    final completer = asked.remove(request);
    if (completer == null) throw StateError("not asked");
    completer.complete(result);
    time.flushMicrotasks();
  }

  MessageSearchActive activeOf({required MessageSearchCubit cubit}) => switch (cubit.state) {
    final MessageSearchActive state => state,
    MessageSearchIdle() => fail("not searching"),
  };

  List<String>? idsOf({required MessageSearchCubit cubit}) =>
      activeOf(cubit: cubit).found?.matches.map((match) => match.messageId).toList();

  /// The bridge's prompts p1 to p3, of which its prompt search finds p1 and p3.
  void promptsHold() {
    when(
      () => repository.searchPrompts(
        computer: any(named: "computer"),
        sessionId: "s1",
        query: "cake",
      ),
    ).thenAnswer(
      (_) async => const SessionPromptSearchAvailable(
        matches: [
          SessionPromptSearchMatch(messageId: "p1", excerpt: _excerpt),
          SessionPromptSearchMatch(messageId: "p3", excerpt: _excerpt),
        ],
      ),
    );
    when(
      () => repository.getPromptIndex(
        computer: any(named: "computer"),
        sessionId: "s1",
      ),
    ).thenAnswer(
      (_) async => SessionPromptIndexAvailable(
        entries: [
          for (var number = 1; number <= 3; number++)
            SessionPromptIndexEntry.opener(
              messageId: "p$number",
              seq: number,
              number: number,
              createdAt: number,
              preview: null,
              invocation: null,
            ),
        ],
      ),
    );
  }

  const pause = Duration(milliseconds: 250);

  test(
    "asks once typing pauses, without the whitespace around the words",
    () => withCubit(({
      required time,
      required cubit,
    }) {
      cubit.search(query: "ca");
      time.elapse(const Duration(milliseconds: 100));
      cubit.search(query: " cake ");
      time.elapse(pause);
      expect(asked.keys, [("cake", null)]);
      expect(activeOf(cubit: cubit).query, " cake ");
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.pending);

      time.elapse(const Duration(milliseconds: 150));
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.slow);
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m2", seq: 2)], nextCursor: null),
      );
      expect(idsOf(cubit: cubit), ["m2"]);
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.done);
      expect(activeOf(cubit: cubit).found?.total, 7);

      cubit.search(query: "cake");
      time.elapse(pause);
      expect(asked, isEmpty);
      expect(idsOf(cubit: cubit), ["m2"]);
    }),
  );

  test(
    "an older query's answer never replaces a newer one's",
    () => withCubit(({required time, required cubit}) {
      cubit.search(query: "cake");
      time.elapse(pause);
      cubit.search(query: "bread");
      time.elapse(pause);
      answer(
        time: time,
        request: ("bread", null),
        result: _results(matches: [_match(id: "bread", seq: 1)], nextCursor: null),
      );
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "cake", seq: 2)], nextCursor: null),
      );
      expect(idsOf(cubit: cubit), ["bread"]);

      cubit.search(query: "tart");
      time.elapse(pause);
      cubit.search(query: "");
      answer(
        time: time,
        request: ("tart", null),
        result: _results(matches: [_match(id: "tart", seq: 3)], nextCursor: null),
      );
      time.elapse(const Duration(seconds: 1));
      expect(cubit.state, isA<MessageSearchIdle>());
    }),
  );

  test(
    "nothing shows once the screen has closed",
    () => fakeAsync((time) {
      final cubit = MessageSearchCubit(
        sessionRepository: repository,
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
      )..search(query: "cake");
      time.elapse(pause);
      unawaited(cubit.close());
      time.flushMicrotasks();
      // An emit after closing would throw.
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m1", seq: 1)], nextCursor: null),
      );
      time.elapse(const Duration(seconds: 1));
      expect(cubit.state, isA<MessageSearchActive>().having((state) => state.found, "found", isNull));
    }),
  );

  test(
    "pages join below, a failed page can be asked for again, and a newer search drops one",
    () => withCubit(({
      required time,
      required cubit,
    }) {
      cubit.search(query: "cake");
      time.elapse(pause);
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m9", seq: 9)], nextCursor: 9),
      );
      unawaited(cubit.loadOlder());
      unawaited(cubit.loadOlder());
      answer(
        time: time,
        request: ("cake", 9),
        result: SessionSearchFailure(error: ApiError.generic()),
      );
      expect(activeOf(cubit: cubit).found?.older, MessageSearchOlder.failed);
      unawaited(cubit.loadOlder());
      answer(
        time: time,
        request: ("cake", 9),
        result: _results(matches: [_match(id: "m5", seq: 5)], nextCursor: 5),
      );
      expect(idsOf(cubit: cubit), ["m9", "m5"]);

      unawaited(cubit.loadOlder());
      cubit.search(query: "bread");
      answer(
        time: time,
        request: ("cake", 5),
        result: _results(matches: [_match(id: "m1", seq: 1)], nextCursor: null),
      );
      // The matches on screen stay as they are until the newer search answers.
      expect(idsOf(cubit: cubit), ["m9", "m5"]);
      unawaited(cubit.loadOlder());
      expect(asked, isEmpty);
    }),
  );

  test(
    "a failed search can be retried",
    () => withCubit(({required time, required cubit}) {
      cubit.search(query: "cake");
      time.elapse(pause);
      answer(
        time: time,
        request: ("cake", null),
        result: SessionSearchFailure(error: ApiError.generic()),
      );
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.failed);
      cubit.retry();
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: const [], nextCursor: null),
      );
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.done);
      expect(idsOf(cubit: cubit), isEmpty);
    }),
  );

  test(
    "without an index it searches the prompts, newest first",
    () => withCubit(({required time, required cubit}) {
      promptsHold();
      cubit.search(query: "cake");
      time.elapse(pause);
      answer(time: time, request: ("cake", null), result: const SessionSearchNotIndexedResult());
      expect(idsOf(cubit: cubit), ["p3", "p1"]);
      expect(activeOf(cubit: cubit).found?.total, 2);
      expect(activeOf(cubit: cubit).found?.matches.first.createdAt, 3);
      expect(activeOf(cubit: cubit).found?.older, MessageSearchOlder.end);
    }),
  );

  test(
    "a search that waits for its index shows the matching prompts meanwhile",
    () => withCubit(({
      required time,
      required cubit,
    }) {
      promptsHold();
      cubit.search(query: "cake");
      time.elapse(pause);
      time.elapse(const Duration(milliseconds: 299));
      verifyNever(
        () => repository.searchPrompts(
          computer: any(named: "computer"),
          sessionId: "s1",
          query: "cake",
        ),
      );
      time.elapse(const Duration(milliseconds: 1));
      expect(idsOf(cubit: cubit), ["p3", "p1"]);
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.slow);
      expect(activeOf(cubit: cubit).found?.total, isNull);
      final own = activeOf(cubit: cubit).found?.search;

      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m2", seq: 2)], nextCursor: null),
      );
      expect(idsOf(cubit: cubit), ["m2"]);
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.done);
      expect(activeOf(cubit: cubit).found?.search, isNot(own));

      // The index is ready from now on, so a slow answer is only a slow connection.
      cubit.search(query: "bread");
      time.elapse(const Duration(seconds: 2));
      verifyNever(
        () => repository.searchPrompts(
          computer: any(named: "computer"),
          sessionId: "s1",
          query: "bread",
        ),
      );
    }),
  );

  test(
    "typing on gives up a waiting search and the prompts beside it",
    () => withCubit(({
      required time,
      required cubit,
    }) {
      promptsHold();
      cubit.search(query: "cake");
      time.elapse(pause);
      time.elapse(const Duration(milliseconds: 200));
      cubit.search(query: "cakes");
      time.elapse(pause);
      verifyNever(
        () => repository.searchPrompts(
          computer: any(named: "computer"),
          sessionId: "s1",
          query: "cake",
        ),
      );
      answer(
        time: time,
        request: ("cakes", null),
        result: _results(matches: [_match(id: "cakes", seq: 2)], nextCursor: null),
      );
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "cake", seq: 1)], nextCursor: null),
      );
      expect(idsOf(cubit: cubit), ["cakes"]);
    }),
  );

  test(
    "a prompt search failing beside a waiting search waits for that one",
    () => withCubit(({
      required time,
      required cubit,
    }) {
      promptsHold();
      when(
        () => repository.searchPrompts(
          computer: any(named: "computer"),
          sessionId: "s1",
          query: "cake",
        ),
      ).thenAnswer((_) async => SessionPromptSearchFailure(error: ApiError.generic()));
      cubit.search(query: "cake");
      time.elapse(const Duration(seconds: 5));
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.slow);
      answer(time: time, request: ("cake", null), result: const SessionSearchNotIndexedResult());
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.failed);
    }),
  );

  test(
    "a filter asks at once for that side's messages, and clearing the search drops it",
    () => withCubit(({required time, required cubit}) {
      cubit.search(query: "cake");
      time.elapse(pause);
      expect(author, isNull);
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m2", seq: 2)], nextCursor: null),
      );
      cubit.selectFilter(filter: MessageSearchFilter.sesori);
      expect(author, SessionSearchAuthor.sesori);
      expect(idsOf(cubit: cubit), ["m2"]);
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m1", seq: 1)], nextCursor: 1),
      );
      expect(idsOf(cubit: cubit), ["m1"]);
      unawaited(cubit.loadOlder());
      expect(author, SessionSearchAuthor.sesori);

      cubit.selectFilter(filter: MessageSearchFilter.you);
      expect(author, SessionSearchAuthor.user);
      cubit.search(query: "");
      expect(cubit.state.scope, const MessageSearchEveryone(filter: MessageSearchFilter.all));
    }),
  );

  test(
    "a long wait says only the user's messages can be searched, and the replies still join",
    () => withCubit(({required time, required cubit}) {
      promptsHold();
      cubit.search(query: "cake");
      time.elapse(pause + const Duration(seconds: 2));
      expect(cubit.state.scope, isA<MessageSearchRepliesPending>());
      expect(activeOf(cubit: cubit).progress, MessageSearchProgress.done);
      expect(activeOf(cubit: cubit).found?.total, 2);

      time.elapse(const Duration(seconds: 20));
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m2", seq: 2)], nextCursor: null),
      );
      expect(cubit.state.scope, const MessageSearchEveryone(filter: MessageSearchFilter.all));
      expect(idsOf(cubit: cubit), ["m2"]);
    }),
  );

  test(
    "it asks again until the replies can be searched, and the full matches wait for the reader",
    () => withCubit(({required time, required cubit}) {
      promptsHold();
      cubit.search(query: "cake");
      time.elapse(pause);
      answer(time: time, request: ("cake", null), result: const SessionSearchNotIndexedResult());
      expect(cubit.state.scope, isA<MessageSearchRepliesPending>());
      time.elapse(const Duration(seconds: 3));
      answer(
        time: time,
        request: ("cake", null),
        result: SessionSearchFailure(error: ApiError.generic()),
      );
      expect(idsOf(cubit: cubit), ["p3", "p1"]);

      time.elapse(const Duration(seconds: 3));
      cubit.setReaderBusy(isBusy: true);
      answer(
        time: time,
        request: ("cake", null),
        result: _results(matches: [_match(id: "m2", seq: 2)], nextCursor: null),
      );
      expect(idsOf(cubit: cubit), ["p3", "p1"]);
      expect(cubit.state.scope, isA<MessageSearchRepliesPending>());
      cubit.setReaderBusy(isBusy: false);
      expect(idsOf(cubit: cubit), ["m2"]);
      expect(cubit.state.scope, const MessageSearchEveryone(filter: MessageSearchFilter.all));
      time.elapse(const Duration(minutes: 1));
      expect(asked, isEmpty);
    }),
  );

  test(
    "matches the replies add nothing to stay the same list",
    () => withCubit(({required time, required cubit}) {
      promptsHold();
      cubit.search(query: "cake");
      time.elapse(pause + const Duration(milliseconds: 300));
      final own = activeOf(cubit: cubit).found?.search;
      answer(
        time: time,
        request: ("cake", null),
        result: _results(
          matches: [
            _match(id: "p3", seq: 3),
            _match(id: "p1", seq: 1),
          ],
          nextCursor: null,
        ),
      );
      expect(activeOf(cubit: cubit).found?.search, own);
      expect(activeOf(cubit: cubit).found?.total, 7);
    }),
  );
}
