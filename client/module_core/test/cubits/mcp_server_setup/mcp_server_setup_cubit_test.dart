import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockInboxApi() extends Mock implements InboxApi;

class _MockServersApi() extends Mock implements AddedMcpServersApi;

class _MockSignIns() extends Mock implements AddedMcpSignInService;

class _MockProfiles() extends Mock implements SesoriProfileService;

const _computer = OnlyComputer(bridgeId: "studio");

void main() {
  late _MockInboxApi api;
  late _MockServersApi serversApi;
  late MockConnectionService connectionService;
  late _MockSignIns signIns;
  late _MockProfiles profiles;
  late McpServerSetupCubit cubit;

  setUpAll(() {
    registerFallbackValue(
      const AnswerApprovalRequest(
        todoId: "",
        decision: SesoriApprovalDecision.deny,
        allowForSeconds: null,
        note: null,
        key: null,
        attemptId: null,
      ),
    );
    registerFallbackValue(const CancelAddedMcpServerAddRequest(attemptId: ""));
    registerFallbackValue(Duration.zero);
    registerFallbackValue(_computer);
    registerFallbackValue(const AddedMcpSignInTarget.unknown());
    registerFallbackValue(({required AddedMcpSignInPhase phase}) {});
  });

  setUp(() {
    api = _MockInboxApi();
    connectionService = MockConnectionService();
    when(() => connectionService.events).thenAnswer((_) => const Stream.empty());
    serversApi = _MockServersApi();
    signIns = _MockSignIns();
    profiles = _MockProfiles();
    when(
      () => serversApi.cancelAdd(
        computer: any(named: "computer"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    cubit = McpServerSetupCubit(
      inbox: InboxRepository(api: api, connectionService: connectionService),
      servers: AddedMcpServersRepository(api: serversApi),
      signIns: signIns,
      profiles: profiles,
      computer: _computer,
      todoId: "setup",
    );
    addTearDown(cubit.close);
  });

  void answer(Future<ApiResponse<TodoSettleResult>> response) => when(
    () => api.answerApproval(
      computer: any(named: "computer"),
      request: any(named: "request"),
      timeout: any(named: "timeout"),
    ),
  ).thenAnswer((_) => response);

  List<Object?> sent() => verify(
    () => api.answerApproval(
      computer: _computer,
      request: captureAny(named: "request"),
      timeout: captureAny(named: "timeout"),
    ),
  ).captured;

  List<Object?> cancelled() => verify(
    () => serversApi.cancelAdd(
      computer: _computer,
      request: captureAny(named: "request"),
    ),
  ).captured;

  Future<void> allow() => cubit.allow(note: "Go", key: "sk-one");

  test("allows with the key, which stays out of every state and text, and waits longer than the computer", () async {
    final states = <McpServerSetupState>[];
    final listening = cubit.stream.listen(states.add);
    addTearDown(listening.cancel);
    answer(Future.value(ApiResponse.success(const TodoSettleResult.accepted())));
    await allow();
    await pumpEventQueue();

    final [request as AnswerApprovalRequest, timeout as Duration] = sent();
    expect(request.todoId, "setup");
    expect((request.decision, request.note, request.key), (SesoriApprovalDecision.approve, "Go", "sk-one"));
    expect(timeout, greaterThan(const Duration(seconds: 50)));
    expect(states, [isA<McpServerSetupTrying>(), isA<McpServerSetupDone>()]);
    expect("$request $states $cubit", isNot(contains("sk-one")));
  });

  test("declines without trying anything", () async {
    answer(Future.value(ApiResponse.success(const TodoSettleResult.accepted())));
    await cubit.decline(note: null);
    final [request as AnswerApprovalRequest, _] = sent();
    expect((request.decision, request.note, request.key), (SesoriApprovalDecision.deny, null, null));
    expect(cubit.state, isA<McpServerSetupDone>());
  });

  test("says why an answer didn't count, and never sends it again by itself", () async {
    final lost = ApiResponse<TodoSettleResult>.error(ApiError.dartHttpClient(TimeoutException("late")));
    for (final (response, failure) in [
      (
        ApiResponse.success(const TodoSettleResult.tryFailed(problem: AddedMcpServerProblem.keyRefused)),
        isA<McpServerSetupRefused>().having((it) => it.problem, "problem", AddedMcpServerProblem.keyRefused),
      ),
      (
        ApiResponse<TodoSettleResult>.error(ApiError.nonSuccessCode(errorCode: 500, rawErrorString: "")),
        isA<McpServerSetupRefused>().having((it) => it.problem, "problem", AddedMcpServerProblem.unknown),
      ),
      (ApiResponse.success(const TodoSettleResult.unknown()), isA<McpServerSetupAllowUnconfirmed>()),
      (lost, isA<McpServerSetupAllowUnconfirmed>()),
    ]) {
      answer(Future.value(response));
      await allow();
      expect(cubit.state, isA<McpServerSetupEditing>().having((it) => it.failure, "failure", failure));
      expect(sent(), hasLength(2), reason: "one request and its timeout");
    }
    answer(Future.value(lost));
    await cubit.decline(note: null);
    expect(
      cubit.state,
      isA<McpServerSetupEditing>().having((it) => it.failure, "failure", isA<McpServerSetupDeclineFailed>()),
    );
  });

  test("closes when the request was answered or replaced elsewhere", () async {
    answer(Future.value(ApiResponse.success(const TodoSettleResult.alreadySettled())));
    await allow();
    expect(cubit.state, isA<McpServerSetupClosed>());
  });

  test("a second answer waits for the first; Cancel stops the try on the computer and its late result", () async {
    final first = Completer<ApiResponse<TodoSettleResult>>();
    answer(first.future);
    final allowing = allow();
    await allow();
    await cubit.decline(note: null);
    final [request as AnswerApprovalRequest, _] = sent();

    cubit.cancel();
    expect(cubit.state, isA<McpServerSetupEditing>().having((it) => it.failure, "failure", isNull));
    final id = request.attemptId;
    if (id == null) fail("the try has no id");
    expect(cancelled(), [CancelAddedMcpServerAddRequest(attemptId: id)]);
    first.complete(ApiResponse.success(const TodoSettleResult.tryFailed(problem: AddedMcpServerProblem.cancelled)));
    await allowing;
    expect(cubit.state, isA<McpServerSetupEditing>().having((it) => it.failure, "failure", isNull));

    // So that a late stop of the first try can't end this one.
    answer(Future.value(ApiResponse.success(const TodoSettleResult.accepted())));
    await allow();
    final [retry as AnswerApprovalRequest, _] = sent();
    expect(retry.attemptId, allOf(isNotNull, isNot(id)));
    expect(cubit.state, isA<McpServerSetupDone>());
  });

  test("closing the page stops a running try, and only that", () async {
    final running = Completer<ApiResponse<TodoSettleResult>>();
    answer(running.future);
    final allowing = allow();
    await cubit.close();
    expect(cancelled(), hasLength(1));
    running.complete(ApiResponse.success(const TodoSettleResult.accepted()));
    await allowing;

    await McpServerSetupCubit(
      inbox: InboxRepository(api: api, connectionService: connectionService),
      servers: AddedMcpServersRepository(api: serversApi),
      signIns: signIns,
      profiles: profiles,
      computer: _computer,
      todoId: "setup",
    ).close();
    verifyNever(
      () => serversApi.cancelAdd(
        computer: any(named: "computer"),
        request: any(named: "request"),
      ),
    );
  });

  test("signing in in the browser allows the request, and one closed meanwhile shows as closed", () async {
    var outcome = Completer<AddedMcpSignInOutcome>();
    when(() => signIns.cancel(attemptId: any(named: "attemptId"))).thenAnswer((_) async {});
    when(
      () => signIns.signIn(
        computer: any(named: "computer"),
        attemptId: any(named: "attemptId"),
        target: any(named: "target"),
        onPhase: any(named: "onPhase"),
      ),
    ).thenAnswer((_) => outcome.future);

    final stopped = cubit.signIn(note: "Go");
    final attemptId = (cubit.state as McpServerSetupSigningIn).attemptId;
    cubit.cancel();
    verify(() => signIns.cancel(attemptId: attemptId)).called(1);
    outcome.complete(const AddedMcpSignInDone());
    await stopped;
    expect(cubit.state, isA<McpServerSetupEditing>());

    outcome = Completer()..complete(const AddedMcpSignInUnconfirmed());
    await cubit.signIn(note: "Go");
    expect((cubit.state as McpServerSetupEditing).failure, isA<McpServerSetupSignInFailed>());

    outcome = Completer()..complete(const AddedMcpSignInRefused(problem: AddedMcpServerProblem.setupClosed));
    await cubit.signIn(note: "Go");
    expect(cubit.state, isA<McpServerSetupClosed>());
    expect(
      verify(
        () => signIns.signIn(
          computer: _computer,
          attemptId: any(named: "attemptId"),
          target: captureAny(named: "target"),
          onPhase: any(named: "onPhase"),
        ),
      ).captured.last,
      const AddedMcpSignInTarget.setupRequest(todoId: "setup", note: "Go"),
    );
    verifyNever(
      () => serversApi.cancelAdd(
        computer: any(named: "computer"),
        request: any(named: "request"),
      ),
    );
  });

  test("offers another sign-in only for a computer that takes one, never for the one before", () {
    void open({required String bridgeId, required bool takesChoice}) => when(() => profiles.computer).thenAnswer(
      (_) => BehaviorSubject.seeded(
        SesoriComputerState.ready(
          bridgeId: bridgeId,
          sesori: SesoriState(
            profiles: const [],
            eligibleHarnesses: const [],
            supportsAddedMcpSetupSignInChoice: takesChoice,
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
    open(bridgeId: "studio", takesChoice: true);
    expect(cubit.canChooseSignIn, isTrue);
    open(bridgeId: "studio", takesChoice: false);
    expect(cubit.canChooseSignIn, isFalse);
    open(bridgeId: "laptop", takesChoice: true);
    expect(cubit.canChooseSignIn, isFalse);
  });
}
