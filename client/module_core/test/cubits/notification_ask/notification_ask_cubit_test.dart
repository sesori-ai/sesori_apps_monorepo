import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockNotificationRegistrationService() extends Mock implements NotificationRegistrationService;

void main() {
  setUpAll(registerAllFallbackValues);

  const pause = Duration(milliseconds: 20);
  late MockSessionApi api;
  late SessionRepository sessions;
  late ComposerDraftRepository drafts;
  late NotificationAskCubit cubit;
  final home = SesoriChatHome();

  setUp(() {
    api = MockSessionApi();
    sessions = SessionRepository(api: api);
    addTearDown(sessions.dispose);
    drafts = inMemoryComposerDraftRepository();
    addTearDown(drafts.dispose);
    final service = _MockNotificationRegistrationService();
    when(service.shouldAskPermission).thenAnswer((_) async => true);
    cubit = NotificationAskCubit(service: service, drafts: drafts, sessionRepository: sessions, pause: pause)
      ..setChatInFront(home: home, sessionId: "sesori");
    addTearDown(cubit.close);
  });

  Future<void> send({required String sessionId, required bool accepted}) async {
    when(
      () => api.sendMessage(
        promptId: any(named: "promptId"),
        attachments: const [],
        sessionId: any(named: "sessionId"),
        text: any(named: "text"),
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        commandSource: null,
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => accepted
          ? ApiResponse.success(null)
          : ErrorResponse(NonSuccessCodeError(errorCode: 409, rawErrorString: "busy")),
    );
    await sessions.sendMessage(
      sessionId: sessionId,
      promptId: "prompt-1",
      text: "hello",
      attachments: const [],
      agent: null,
      model: null,
      variant: null,
      fastMode: false,
      command: null,
      commandSource: null,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> endPause() => Future<void>.delayed(pause * 3);

  test("asks in the new home after the one it replaced is gone", () async {
    cubit
      ..setChatInFront(home: SesoriChatHome(), sessionId: "sesori")
      ..setChatInFront(home: home, sessionId: null);
    await send(sessionId: "sesori", accepted: true);
    await Future<void>.delayed(pause * 3);

    expect(cubit.state, NotificationAskState.asking);
  });

  test("a failed send does not ask, and the next accepted message does", () async {
    await send(sessionId: "sesori", accepted: false);
    await endPause();
    expect(cubit.state, NotificationAskState.waiting);

    await send(sessionId: "sesori", accepted: true);
    expect(cubit.state, NotificationAskState.waiting);
    await endPause();
    expect(cubit.state, NotificationAskState.asking);
  });

  test("typing again within the pause skips the question until the next message", () async {
    await send(sessionId: "sesori", accepted: true);
    await drafts.saveForSession(
      sessionId: "sesori",
      draft: ComposerDraft.typed(text: "and"),
    );
    await endPause();
    expect(cubit.state, NotificationAskState.waiting);

    await drafts.clearForSession(sessionId: "sesori");
    await send(sessionId: "sesori", accepted: true);
    await endPause();
    expect(cubit.state, NotificationAskState.asking);
  });

  test("a message in another session does not ask", () async {
    await send(sessionId: "agent", accepted: true);
    await endPause();
    expect(cubit.state, NotificationAskState.waiting);
  });
}
