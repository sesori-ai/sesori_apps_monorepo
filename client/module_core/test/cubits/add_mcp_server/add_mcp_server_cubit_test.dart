import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockApi() extends Mock implements AddedMcpServersApi;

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
  late AddMcpServerCubit cubit;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(
      const AddAddedMcpServerRequest(attemptId: "", profileId: "", name: "", address: "", key: null),
    );
    registerFallbackValue(const CancelAddedMcpServerAddRequest(attemptId: ""));
  });

  setUp(() {
    api = _MockApi();
    cubit = AddMcpServerCubit(
      repository: AddedMcpServersRepository(api: api),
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

  Future<void> add() => cubit.add(name: "Posts", address: "https://a.example/mcp", key: "sk-one");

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
}
