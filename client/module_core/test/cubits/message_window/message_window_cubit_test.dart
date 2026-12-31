import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/cubits/message_window/message_window_cubit.dart";
import "package:sesori_dart_core/src/cubits/message_window/message_window_state.dart";
import "package:sesori_dart_core/src/repositories/models/session_message_window_result.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

const _sessionId = "session-1";

MessageWithParts _message(int seq) => MessageWithParts(
  info: Message.assistant(
    id: "m$seq",
    sessionID: _sessionId,
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
  parts: const [],
);

List<MessageWithParts> _messages({required int from, required int to}) => [
  for (var seq = from; seq <= to; seq++) _message(seq),
];

SessionMessageWindowAvailable _window({required int from, required int to, required int newest}) =>
    SessionMessageWindowAvailable(
      messages: _messages(from: from, to: to),
      olderCursor: from == 1 ? null : from,
      newerCursor: to == newest ? null : to,
      promptBefore: const SessionPromptBefore.none(),
    );

ApiResponse<MessageWithPartsResponse> _older({required int from, required int to}) => ApiResponse.success(
  MessageWithPartsResponse(
    messages: _messages(from: from, to: to),
    nextCursor: from == 1 ? null : from,
    replayedPromptDefaults: null,
    userMessagesBefore: from - 1,
    promptBefore: const SessionPromptBefore.none(),
    cannotContinueMessage: null,
  ),
);

final _error = ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  setUpAll(() => registerFallbackValue(const SessionMessageWindowPosition.around(seq: 0)));

  late MockSessionRepository repository;

  void onWindow(SessionMessageWindowPosition position, Future<SessionMessageWindowResult> Function() result) => when(
    () => repository.getMessageWindow(
      computer: any(named: "computer"),
      sessionId: _sessionId,
      position: position,
      limit: any(named: "limit"),
    ),
  ).thenAnswer((_) => result());

  void onOlder({required int before, required Future<ApiResponse<MessageWithPartsResponse>> Function() result}) => when(
    () => repository.getMessages(
      computer: any(named: "computer"),
      sessionId: _sessionId,
      limit: MessageWindowCubit.pageSize + 1,
      before: before,
      storedOnly: true,
    ),
  ).thenAnswer((_) => result());

  MessageWindowCubit build() {
    final cubit = MessageWindowCubit(
      sessionRepository: repository,
      computer: () => const OnlyComputer(bridgeId: "bridge-a"),
      sessionId: _sessionId,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<MessageWindowOpening> open(MessageWindowCubit cubit, {int seq = 50, int? transcriptCursor = 101}) =>
      cubit.open(messageId: "m$seq", seq: seq, transcriptCursor: transcriptCursor);

  /// Shows m40 to m60 around m50, of a history that ends at m100.
  Future<MessageWindowCubit> openAroundM50() async {
    onWindow(const SessionMessageWindowPosition.around(seq: 50), () async => _window(from: 40, to: 60, newest: 100));
    final cubit = build();
    expect(await open(cubit), MessageWindowOpening.ready);
    expect(cubit.show(messageId: "m50"), isTrue);
    return cubit;
  }

  MessageWindowLoaded loaded(MessageWindowCubit cubit) => switch (cubit.state) {
    final MessageWindowLoaded state => state,
    MessageWindowClosed() => fail("no window shows"),
  };
  List<String> ids(MessageWindowCubit cubit) => [for (final message in loaded(cubit).messages) message.info.id];
  List<String> idsOf({required int from, required int to}) => [for (var seq = from; seq <= to; seq++) "m$seq"];

  setUp(() => repository = MockSessionRepository());

  test("grows in both directions without a gap or a double, up to both ends", () async {
    final cubit = await openAroundM50();
    expect(ids(cubit), idsOf(from: 40, to: 60));

    onOlder(
      before: 41,
      result: () async => _older(from: 1, to: 40),
    );
    onWindow(
      const SessionMessageWindowPosition.after(seq: 59),
      () async => _window(from: 60, to: 100, newest: 100),
    );
    await Future.wait([cubit.loadOlder(), cubit.loadNewer()]);

    expect(ids(cubit), idsOf(from: 1, to: 100));
    expect(loaded(cubit).olderCursor, isNull);
    expect(loaded(cubit).newerCursor, isNull);
    expect(loaded(cubit).isLoadingOlder || loaded(cubit).isLoadingNewer, isFalse);

    clearInteractions(repository);
    await cubit.loadOlder();
    await cubit.loadNewer();
    verifyZeroInteractions(repository);
  });

  test("asks once for a page, however often the reader reaches the edge", () async {
    final cubit = await openAroundM50();
    final page = Completer<SessionMessageWindowResult>();
    onWindow(const SessionMessageWindowPosition.after(seq: 59), () => page.future);

    final first = cubit.loadNewer();
    await cubit.loadNewer();
    expect(loaded(cubit).isLoadingNewer, isTrue);
    page.complete(_window(from: 60, to: 80, newest: 100));
    await first;

    expect(ids(cubit), idsOf(from: 40, to: 80));
    verify(
      () => repository.getMessageWindow(
        computer: any(named: "computer"),
        sessionId: _sessionId,
        position: const SessionMessageWindowPosition.after(seq: 59),
        limit: MessageWindowCubit.pageSize + 1,
      ),
    ).called(1);
  });

  test("a failed page keeps the window, and asking again brings it", () async {
    final cubit = await openAroundM50();
    onOlder(before: 41, result: () async => ApiResponse.error(_error));
    onWindow(const SessionMessageWindowPosition.after(seq: 59), () async => SessionMessageWindowFailure(error: _error));
    await cubit.loadOlder();
    await cubit.loadNewer();
    expect(ids(cubit), idsOf(from: 40, to: 60));
    expect(loaded(cubit).isStale, isFalse);

    onOlder(
      before: 41,
      result: () async => _older(from: 20, to: 40),
    );
    await cubit.loadOlder();
    expect(ids(cubit), idsOf(from: 20, to: 60));
  });

  group("a renumbered history joins nothing and stops the paging", () {
    test("above", () async {
      final cubit = await openAroundM50();
      onOlder(
        before: 41,
        result: () async => _older(from: 1, to: 39),
      );
      await cubit.loadOlder();
      expect(loaded(cubit).isStale, isTrue);
      expect(ids(cubit), idsOf(from: 40, to: 60));

      clearInteractions(repository);
      await cubit.loadNewer();
      verifyZeroInteractions(repository);
    });

    test("below", () async {
      final cubit = await openAroundM50();
      onWindow(
        const SessionMessageWindowPosition.after(seq: 59),
        () async => _window(from: 61, to: 80, newest: 100),
      );
      await cubit.loadNewer();
      expect(loaded(cubit).isStale, isTrue);
      expect(ids(cubit), idsOf(from: 40, to: 60));
    });
  });

  for (final (name, result, opening) in [
    ("a window without the message", _window(from: 60, to: 70, newest: 100), MessageWindowOpening.messageGone),
    ("an older bridge", const SessionMessageWindowUnsupported(), MessageWindowOpening.loadThrough),
    ("a failure", SessionMessageWindowFailure(error: _error), MessageWindowOpening.failed),
  ]) {
    test("$name shows none", () async {
      onWindow(const SessionMessageWindowPosition.around(seq: 50), () async => result);
      final cubit = build();
      expect(await open(cubit), opening);
      expect(cubit.show(messageId: "m50"), isFalse);
      expect(cubit.state, isA<MessageWindowClosed>());
    });
  }

  test("a message near the live transcript, or in it, asks for no window", () async {
    final cubit = build();
    expect(await open(cubit, transcriptCursor: 100), MessageWindowOpening.loadThrough);
    expect(await open(cubit, transcriptCursor: null), MessageWindowOpening.loadThrough);
    verifyZeroInteractions(repository);
  });

  for (final (name, moveOn) in <(String, void Function(MessageWindowCubit))>[
    ("leaves", (cubit) => cubit.leave()),
    ("goes to another message", (cubit) => cubit.show(messageId: "m90")),
    ("closes the screen it was tapped on", (cubit) => cubit.cancelOpening()),
  ]) {
    test("a window that loads after the reader $name is dropped", () async {
      final result = Completer<SessionMessageWindowResult>();
      onWindow(const SessionMessageWindowPosition.around(seq: 50), () => result.future);
      final cubit = build();
      final opening = open(cubit);
      moveOn(cubit);
      result.complete(_window(from: 40, to: 60, newest: 100));

      expect(await opening, MessageWindowOpening.superseded);
      expect(cubit.show(messageId: "m50"), isFalse);
    });
  }

  test("a page of the window shown before joins nothing", () async {
    final cubit = await openAroundM50();
    final page = Completer<SessionMessageWindowResult>();
    onWindow(const SessionMessageWindowPosition.after(seq: 59), () => page.future);
    final paging = cubit.loadNewer();
    onWindow(const SessionMessageWindowPosition.around(seq: 20), () async => _window(from: 10, to: 30, newest: 100));
    await open(cubit, seq: 20);
    cubit.show(messageId: "m20");
    page.complete(_window(from: 60, to: 80, newest: 100));
    await paging;

    expect(ids(cubit), idsOf(from: 10, to: 30));
    expect(loaded(cubit).isStale, isFalse);
  });
}
