import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSecretsApi() extends Mock implements SecretsApi;

const _token = SesoriSecretSummary(
  id: "s1",
  title: "Sentry auth token",
  form: PageSecretForm.key,
  retention: PageSecretRetention.ephemeral,
  askedBy: "Builder",
  receivedAt: 1,
  expiresAt: 2,
  lastUsedAt: null,
  alwaysAllowed: true,
);

const _login = SesoriSecretSummary(
  id: "s2",
  title: "Staging login",
  form: PageSecretForm.usernamePassword,
  retention: PageSecretRetention.ephemeral,
  askedBy: null,
  receivedAt: 1,
  expiresAt: 2,
  lastUsedAt: null,
  alwaysAllowed: false,
);

void main() {
  late _MockSecretsApi api;

  setUpAll(() {
    registerFallbackValue(const RemoveSecretRequest(secretId: ""));
    registerFallbackValue(const SetSecretAlwaysAllowedRequest(secretId: "", alwaysAllowed: false));
  });

  setUp(() {
    api = _MockSecretsApi();
    when(
      () => api.list(),
    ).thenAnswer((_) async => ApiResponse.success(const SesoriSecretList(secrets: [_token, _login])));
  });

  Future<SecretsCubit> create() async {
    final cubit = SecretsCubit(repository: SecretsRepository(api: api));
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  test("lists the bridge's secrets", () async {
    final cubit = await create();
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_token, _login]));
  });

  test("an old bridge without the route asks for a bridge update", () async {
    when(() => api.list()).thenAnswer(
      (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "")),
    );
    final cubit = await create();
    expect(cubit.state, isA<SecretsNeedBridgeUpdate>());
  });

  test("remove drops the secret once the bridge deletes it", () async {
    when(
      () => api.remove(request: const RemoveSecretRequest(secretId: "s1")),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();

    final removing = cubit.remove(secretId: "s1");
    expect((cubit.state as SecretsReady).pending, {"s1"});
    expect(await removing, isTrue);
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
    expect((cubit.state as SecretsReady).pending, isEmpty);
  });

  test("stop always allowing sends false and keeps the secret listed", () async {
    when(
      () => api.setAlwaysAllowed(request: const SetSecretAlwaysAllowedRequest(secretId: "s1", alwaysAllowed: false)),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();

    expect(await cubit.stopAlwaysAllowing(secretId: "s1"), isTrue);
    expect((cubit.state as SecretsReady).secrets.first.alwaysAllowed, isFalse);
  });

  test("a change the bridge never got leaves the list as it was", () async {
    when(() => api.remove(request: any(named: "request")))
        .thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = await create();

    expect(await cubit.remove(secretId: "s1"), isFalse);
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_token, _login]));
  });

  test("a list read before a removal landed doesn't bring the row back", () async {
    when(
      () => api.remove(request: const RemoveSecretRequest(secretId: "s1")),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();
    final staleList = Completer<ApiResponse<SesoriSecretList>>();
    when(() => api.list()).thenAnswer((_) => staleList.future);

    final refreshing = cubit.refresh();
    expect(await cubit.remove(secretId: "s1"), isTrue);
    staleList.complete(ApiResponse.success(const SesoriSecretList(secrets: [_token, _login])));
    await refreshing;

    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
  });

  test("a refresh during a removal keeps the row locked until the removal answers", () async {
    final removed = Completer<ApiResponse<SuccessEmptyResponse>>();
    when(() => api.remove(request: const RemoveSecretRequest(secretId: "s1"))).thenAnswer((_) => removed.future);
    final cubit = await create();

    final removing = cubit.remove(secretId: "s1");
    await cubit.refresh();
    expect((cubit.state as SecretsReady).pending, {"s1"});

    removed.complete(ApiResponse.success(const SuccessEmptyResponse()));
    expect(await removing, isTrue);
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
    expect((cubit.state as SecretsReady).pending, isEmpty);
  });
}
