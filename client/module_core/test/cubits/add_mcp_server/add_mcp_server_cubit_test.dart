import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockApi() extends Mock implements AddedMcpServersApi;

class _MockSignIns() extends Mock implements AddedMcpSignInService;

const _added = AddAddedMcpServerResult.added(
  server: AddedMcpServerSummary(
    id: "posts",
    name: "Posts",
    signIn: AddedMcpServerSignIn.key,
    status: AddedMcpServerStatus.ready,
    users: AddedMcpServerUsers.all,
    toolCount: 2,
  ),
);

void main() {
  late _MockApi api;
  late _MockSignIns signIns;
  late AddMcpServerCubit cubit;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(
      const AddAddedMcpServerRequest(attemptId: "", profileId: "", name: "", address: "", key: null),
    );
    registerFallbackValue(const CancelAddedMcpServerAddRequest(attemptId: ""));
    registerFallbackValue(const AddedMcpSignInTarget.unknown());
    registerFallbackValue(({required AddedMcpSignInPhase phase}) {});
  });

  setUp(() {
    api = _MockApi();
    signIns = _MockSignIns();
    cubit = AddMcpServerCubit(
      repository: AddedMcpServersRepository(api: api),
      signIns: signIns,
      profileId: "main",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    addTearDown(cubit.close);
    when(
      () => api.cancelAdd(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
  });

  void answer(Future<ApiResponse<AddAddedMcpServerResult>> response) => when(
    () => api.add(
      request: any(named: "request"),
      computer: any(named: "computer"),
    ),
  ).thenAnswer((_) => response);

  Future<void> add({String? key = "sk-one", bool canSignInInBrowser = true}) => cubit.add(
    name: "Posts",
    address: "https://a.example/mcp",
    key: key,
    canSignInInBrowser: canSignInInBrowser,
  );

  test("sends what was typed for the profile, and is done once the computer added it", () async {
    answer(Future.value(ApiResponse.success(_added)));
    await add();
    final sent =
        verify(
              () => api.add(
                request: captureAny(named: "request"),
                computer: any(named: "computer"),
              ),
            ).captured.single
            as AddAddedMcpServerRequest;
    expect(sent.attemptId, isNotEmpty);
    expect((sent.profileId, sent.name, sent.address, sent.key), ("main", "Posts", "https://a.example/mcp", "sk-one"));
    expect("$sent ${cubit.state}", isNot(contains("sk-one")));
    expect(cubit.state, isA<AddMcpServerDone>());
  });

  test("says why nothing was added, and when that is not sure", () async {
    for (final (response, problem) in [
      (
        ApiResponse.success(const AddAddedMcpServerResult.notAdded(problem: AddedMcpServerProblem.keyRefused)),
        AddedMcpServerProblem.keyRefused,
      ),
      (
        ApiResponse<AddAddedMcpServerResult>.error(ApiError.nonSuccessCode(errorCode: 500, rawErrorString: "")),
        AddedMcpServerProblem.unknown,
      ),
      (ApiResponse.success(const AddAddedMcpServerResult.unknown()), null),
      (ApiResponse<AddAddedMcpServerResult>.error(ApiError.dartHttpClient(TimeoutException("late"))), null),
    ]) {
      answer(Future.value(response));
      await add();
      final failure = (cubit.state as AddMcpServerEditing).failure;
      expect(failure, switch (problem) {
        null => isA<AddMcpServerUnconfirmed>(),
        _ =>
          isA<AddMcpServerRefused>()
              .having((refused) => refused.problem, "problem", problem)
              .having((refused) => refused.name, "name", "Posts"),
      });
    }
  });

  test("a reason from a newer computer is unknown, not a parse failure", () {
    expect(
      AddAddedMcpServerResult.fromJson(const {"type": "notAdded", "problem": "moonPhase"}),
      const AddAddedMcpServerResult.notAdded(problem: AddedMcpServerProblem.unknown),
    );
    expect(AddAddedMcpServerResult.fromJson(const {"type": "later"}), const AddAddedMcpServerResult.unknown());
  });

  test("stopping a try tells the computer, and its late answer changes nothing", () async {
    final late = Completer<ApiResponse<AddAddedMcpServerResult>>();
    answer(late.future);
    final adding = add();
    final attemptId = (cubit.state as AddMcpServerTrying).attemptId;
    cubit.cancel();
    expect(cubit.state, isA<AddMcpServerEditing>().having((state) => state.failure, "failure", isNull));
    verify(
      () => api.cancelAdd(
        request: CancelAddedMcpServerAddRequest(attemptId: attemptId),
        computer: any(named: "computer"),
      ),
    ).called(1);

    late.complete(ApiResponse.success(_added));
    await adding;
    expect(cubit.state, isA<AddMcpServerEditing>());
  });

  test("closing stops a try still running, and nothing else", () async {
    final late = Completer<ApiResponse<AddAddedMcpServerResult>>();
    answer(late.future);
    final adding = add();
    await cubit.close();
    verify(
      () => api.cancelAdd(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).called(1);
    late.complete(ApiResponse.success(_added));
    await adding;
    await cubit.close();
    verifyNever(
      () => api.cancelAdd(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    );
  });

  group("when the server asks for a sign-in", () {
    late Completer<AddedMcpSignInOutcome> outcome;

    void refuse(AddedMcpServerProblem problem) =>
        answer(Future.value(ApiResponse.success(AddAddedMcpServerResult.notAdded(problem: problem))));

    setUp(() {
      outcome = Completer();
      refuse(AddedMcpServerProblem.keyNeeded);
      when(() => signIns.cancel(attemptId: any(named: "attemptId"))).thenAnswer((_) async {});
      when(
        () => signIns.signIn(
          computer: any(named: "computer"),
          attemptId: any(named: "attemptId"),
          target: any(named: "target"),
          onPhase: any(named: "onPhase"),
        ),
      ).thenAnswer((_) => outcome.future);
    });

    Future<void> signIn() => add(key: null);

    test("it is the browser only without a key, and with a computer that can", () async {
      for (final (problem, key, canSignInInBrowser) in [
        (AddedMcpServerProblem.keyNeeded, null, false),
        (AddedMcpServerProblem.keyRefused, "sk-one", true),
        (AddedMcpServerProblem.notAnMcpServer, null, true),
      ]) {
        refuse(problem);
        await add(key: key, canSignInInBrowser: canSignInInBrowser);
        expect(
          (cubit.state as AddMcpServerEditing).failure,
          isA<AddMcpServerRefused>().having((refused) => refused.problem, "problem", problem),
        );
      }
      verifyNever(
        () => signIns.signIn(
          computer: any(named: "computer"),
          attemptId: any(named: "attemptId"),
          target: any(named: "target"),
          onPhase: any(named: "onPhase"),
        ),
      );
    });

    test("a refused access starts it too", () async {
      refuse(AddedMcpServerProblem.accessRefused);
      outcome.complete(const AddedMcpSignInDone());
      await signIn();
      expect(cubit.state, isA<AddMcpServerDone>());
    });

    test("shows each phase, and is done once the computer added it", () async {
      final signing = signIn();
      await pumpEventQueue();
      final [target, onPhase] = verify(
        () => signIns.signIn(
          computer: const OnlyComputer(bridgeId: "bridge"),
          attemptId: any(named: "attemptId"),
          target: captureAny(named: "target"),
          onPhase: captureAny(named: "onPhase"),
        ),
      ).captured;
      expect(
        target,
        const AddedMcpSignInTarget.newServer(profileId: "main", name: "Posts", address: "https://a.example/mcp"),
      );
      expect(cubit.state, isA<AddMcpServerSigningIn>().having((state) => state.phase, "phase", isNull));
      (onPhase as void Function({required AddedMcpSignInPhase phase}))(phase: const AddedMcpSignInInBrowser());
      expect(
        cubit.state,
        isA<AddMcpServerSigningIn>().having((state) => state.phase, "phase", const AddedMcpSignInInBrowser()),
      );
      outcome.complete(const AddedMcpSignInDone());
      await signing;
      expect(cubit.state, isA<AddMcpServerDone>());
    });

    test("says why it failed, and nothing when the user closed the page", () async {
      outcome.complete(const AddedMcpSignInRefused(problem: AddedMcpServerProblem.signInDeclined));
      await signIn();
      expect(
        (cubit.state as AddMcpServerEditing).failure,
        isA<AddMcpServerSignInFailed>().having((failure) => failure.name, "name", "Posts"),
      );
      outcome = Completer()..complete(const AddedMcpSignInCancelled());
      await signIn();
      expect((cubit.state as AddMcpServerEditing).failure, isNull);
    });

    test("a stopped sign-in changes nothing of the try with a key after it", () async {
      final signing = signIn();
      await pumpEventQueue();
      final onPhase =
          verify(
                () => signIns.signIn(
                  computer: any(named: "computer"),
                  attemptId: any(named: "attemptId"),
                  target: any(named: "target"),
                  onPhase: captureAny(named: "onPhase"),
                ),
              ).captured.single
              as void Function({required AddedMcpSignInPhase phase});
      cubit.cancel();
      verify(() => signIns.cancel(attemptId: any(named: "attemptId"))).called(1);

      final late = Completer<ApiResponse<AddAddedMcpServerResult>>();
      answer(late.future);
      final adding = add();
      onPhase(phase: const AddedMcpSignInInBrowser());
      outcome.complete(const AddedMcpSignInDone());
      await signing;
      expect(cubit.state, isA<AddMcpServerTrying>());
      late.complete(ApiResponse.success(_added));
      await adding;
      expect(cubit.state, isA<AddMcpServerDone>());
    });

    test("closing stops it, and its late outcome changes nothing", () async {
      final signing = signIn();
      await pumpEventQueue();
      await cubit.close();
      verify(() => signIns.cancel(attemptId: any(named: "attemptId"))).called(1);
      outcome.complete(const AddedMcpSignInDone());
      await signing;
    });
  });
}
