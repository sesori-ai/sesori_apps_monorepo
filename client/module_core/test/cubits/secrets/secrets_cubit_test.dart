import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart" show connectedStatus;

class _MockSecretsApi() extends Mock implements SecretsApi;

const _token = SesoriSecretSummary(
  id: "s1",
  title: "Sentry auth token",
  note: null,
  form: PageSecretForm.key,
  retention: PageSecretRetention.ephemeral,
  askedBy: "Builder",
  receivedAt: 1,
  expiresAt: 2,
  lastUsedAt: null,
  alwaysAllowed: true,
  usableBy: null,
  permission: null,
);

const _login = SesoriSecretSummary(
  id: "s2",
  title: "Staging login",
  note: null,
  form: PageSecretForm.usernamePassword,
  retention: PageSecretRetention.ephemeral,
  askedBy: null,
  receivedAt: 1,
  expiresAt: 2,
  lastUsedAt: null,
  alwaysAllowed: false,
  usableBy: null,
  permission: null,
);

void main() {
  late _MockSecretsApi api;
  late MockConnectionService connectionService;
  late BehaviorSubject<ConnectionStatus> status;
  late StreamController<SseEvent> events;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(const RemoveSecretRequest(secretId: ""));
    registerFallbackValue(const SetSecretAlwaysAllowedRequest(secretId: "", alwaysAllowed: false));
  });

  setUp(() {
    api = _MockSecretsApi();
    connectionService = MockConnectionService();
    status = BehaviorSubject.seeded(connectedStatus());
    events = StreamController.broadcast();
    addTearDown(status.close);
    addTearDown(events.close);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    when(
      () => api.list(),
    ).thenAnswer((_) async => ApiResponse.success(const SesoriSecretList(secrets: [_token, _login])));
  });

  Future<SecretsCubit> create() async {
    final cubit = SecretsCubit(
      repository: SecretsRepository(api: api),
      connectionService: connectionService,
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  test("another computer's secrets take the place of the ones shown, at once", () async {
    ConnectionStatus on({required String bridgeId}) => ConnectionStatus.connected(
      config: ServerConnectionConfig(relayUrl: "fake.example.com", authToken: null, bridgeId: bridgeId),
      health: testHealthResponse(),
    );
    status.add(on(bridgeId: "a"));
    when(() => connectionService.currentStatus).thenAnswer((_) => status.value);
    final cubit = await create();
    final answer = Completer<ApiResponse<SesoriSecretList>>();
    when(() => api.list()).thenAnswer((_) => answer.future);

    status.add(on(bridgeId: "b"));
    await pumpEventQueue();
    expect(cubit.state, isA<SecretsLoading>());

    answer.complete(ApiResponse.success(const SesoriSecretList(secrets: [_login])));
    await pumpEventQueue();
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
  });

  test("lists the bridge's secrets", () async {
    final cubit = await create();
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_token, _login]));
  });

  test("the list follows what changed on the bridge, and catches up after a reconnect", () async {
    final cubit = await create();
    Future<void> expectFollows(void Function() signal, {required String note}) async {
      final changed = _token.copyWith(note: note);
      when(() => api.list()).thenAnswer((_) async => ApiResponse.success(SesoriSecretList(secrets: [changed])));
      signal();
      await pumpEventQueue();
      expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [changed]));
    }

    await expectFollows(
      () => events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged())),
      note: "For crash reports",
    );
    await expectFollows(() => status.add(connectedStatus()), note: "For the weekly crash report");
  });

  test("a failed background reload keeps the list and runs again until it lands", () {
    fakeAsync((async) {
      final cubit = SecretsCubit(
        repository: SecretsRepository(api: api),
        connectionService: connectionService,
      );
      async.flushMicrotasks();
      when(() => api.list()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      async.elapse(const Duration(seconds: 5));
      expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_token, _login]));
      verify(() => api.list()).called(3);

      when(
        () => api.list(),
      ).thenAnswer((_) async => ApiResponse.success(const SesoriSecretList(secrets: [_login])));
      async.elapse(const Duration(minutes: 2));
      expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
      verify(() => api.list()).called(1);
      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test("update shows the new name once the bridge took it, and says why it didn't", () async {
    const request = UpdateSecretRequest(secretId: "s1", title: "Sentry token: test shop", note: null);
    final renamed = _token.copyWith(title: "Sentry token: test shop");
    Future<SecretUpdateResult> update(SecretsCubit cubit) => cubit.update(
      secretId: "s1",
      title: "Sentry token: test shop",
      note: null,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final cubit = await create();

    for (final (error, result) in [
      (ApiError.nonSuccessCode(errorCode: 400, rawErrorString: ""), SecretUpdateResult.refused),
      (ApiError.generic(), SecretUpdateResult.failed),
    ]) {
      when(
        () => api.update(
          request: request,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(error));
      expect(await update(cubit), result);
      expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_token, _login]));
    }

    when(
      () => api.update(
        request: request,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      when(
        () => api.list(),
      ).thenAnswer((_) async => ApiResponse.success(SesoriSecretList(secrets: [renamed, _login])));
      return ApiResponse.success(const SuccessEmptyResponse());
    });
    expect(await update(cubit), SecretUpdateResult.saved);
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [renamed, _login]));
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
      () => api.remove(
        request: const RemoveSecretRequest(secretId: "s1"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();

    final removing = cubit.remove(
      secretId: "s1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect((cubit.state as SecretsReady).pending, {"s1": SecretChange.removal});
    expect(await removing, isTrue);
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
    expect((cubit.state as SecretsReady).pending, isEmpty);
  });

  test("switching the permission shows progress, then the new permission once the bridge took it", () async {
    final saved = Completer<ApiResponse<SuccessEmptyResponse>>();
    when(
      () => api.setAlwaysAllowed(
        request: const SetSecretAlwaysAllowedRequest(secretId: "s1", alwaysAllowed: false),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => saved.future);
    final cubit = await create();

    final switching = cubit.setAlwaysAllowed(
      secretId: "s1",
      alwaysAllowed: false,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(
      cubit.state,
      isA<SecretsReady>().having((s) => s.pending, "pending", {"s1": SecretChange.permission}).having(
        (s) => s.secrets,
        "secrets",
        [_token, _login],
      ),
    );

    saved.complete(ApiResponse.success(const SuccessEmptyResponse()));
    expect(await switching, isTrue);
    expect(
      cubit.state,
      isA<SecretsReady>().having((s) => s.pending, "pending", isEmpty).having((s) => s.secrets, "secrets", [
        _token.copyWith(alwaysAllowed: false),
        _login,
      ]),
    );
  });

  test("a time and its end replace the permission the list shows, for every agent that may use the secret", () async {
    when(
      () => api.list(),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriSecretList(
          secrets: [
            _token.copyWith(usableBy: ["Orders", "Sesori"], permission: const SesoriSecretPermission.always()),
          ],
        ),
      ),
    );
    when(
      () => api.allowForTime(
        request: const AllowSecretForTimeRequest(secretId: "s1", seconds: 3600),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    when(
      () => api.setAlwaysAllowed(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();
    const computer = OnlyComputer(bridgeId: "bridge");
    SesoriSecretSummary shown() => switch (cubit.state) {
      SecretsReady(:final secrets) => secrets.single,
      final other => fail("no list: $other"),
    };

    final before = DateTime.now().millisecondsSinceEpoch;
    expect(await cubit.allowForTime(computer: computer, secretId: "s1", time: const Duration(hours: 1)), isTrue);
    expect(shown().alwaysAllowed, isFalse);
    final times = switch (shown().permission) {
      SesoriSecretAllowedForTime(:final times) => times,
      final other => fail("no time: $other"),
    };
    expect([for (final time in times) time.agentName], ["Orders", "Sesori"]);
    expect({for (final time in times) time.until}.single, inInclusiveRange(before + 3600000, before + 3660000));

    await cubit.setAlwaysAllowed(computer: computer, secretId: "s1", alwaysAllowed: false);
    expect(shown().permission, const SesoriSecretPermission.ask(endedAt: null));
    await cubit.setAlwaysAllowed(computer: computer, secretId: "s1", alwaysAllowed: true);
    expect(shown().permission, const SesoriSecretPermission.always());
  });

  test("a time up to a picked minute reaches that minute, not the second before it", () async {
    final tappedAt = DateTime(2026, 5, 4, 14, 16, 18, 301);
    final picked = DateTime(2026, 5, 4, 14, 19);
    Future<ApiResponse<SuccessEmptyResponse>> sent() => api.allowForTime(
      request: const AllowSecretForTimeRequest(secretId: "s1", seconds: 162),
      computer: any(named: "computer"),
    );
    when(sent).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();

    await cubit.allowForTime(
      computer: const OnlyComputer(bridgeId: "bridge"),
      secretId: "s1",
      time: picked.difference(tappedAt),
    );

    verify(sent).called(1);
  });

  test("a permission the bridge never got stays as it was", () async {
    when(
      () => api.setAlwaysAllowed(
        request: const SetSecretAlwaysAllowedRequest(secretId: "s2", alwaysAllowed: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = await create();

    expect(
      await cubit.setAlwaysAllowed(
        secretId: "s2",
        alwaysAllowed: true,
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isFalse,
    );
    expect(
      cubit.state,
      isA<SecretsReady>().having((s) => s.pending, "pending", isEmpty).having((s) => s.secrets, "secrets", [
        _token,
        _login,
      ]),
    );
  });

  test("a change the bridge never got leaves the list as it was", () async {
    when(
      () => api.remove(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = await create();

    expect(
      await cubit.remove(
        secretId: "s1",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isFalse,
    );
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_token, _login]));
  });

  test("a permission the bridge took but never confirmed shows as the bridge holds it", () async {
    when(
      () => api.setAlwaysAllowed(
        request: const SetSecretAlwaysAllowedRequest(secretId: "s2", alwaysAllowed: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      // The bridge applied it, then the reply was lost.
      when(() => api.list()).thenAnswer(
        (_) async => ApiResponse.success(SesoriSecretList(secrets: [_token, _login.copyWith(alwaysAllowed: true)])),
      );
      return ApiResponse.error(ApiError.generic());
    });
    final cubit = await create();

    expect(
      await cubit.setAlwaysAllowed(
        secretId: "s2",
        alwaysAllowed: true,
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isFalse,
    );
    expect(
      cubit.state,
      isA<SecretsReady>().having((s) => s.pending, "pending", isEmpty).having((s) => s.secrets, "secrets", [
        _token,
        _login.copyWith(alwaysAllowed: true),
      ]),
    );
  });

  test("a row with an unconfirmed change stays locked until the reload lands", () async {
    final reload = Completer<ApiResponse<SesoriSecretList>>();
    when(
      () => api.setAlwaysAllowed(
        request: const SetSecretAlwaysAllowedRequest(secretId: "s2", alwaysAllowed: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      when(() => api.list()).thenAnswer((_) => reload.future);
      return ApiResponse.error(ApiError.generic());
    });
    final cubit = await create();

    final unconfirmed = cubit.setAlwaysAllowed(
      secretId: "s2",
      alwaysAllowed: true,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    await pumpEventQueue();
    expect(cubit.state, isA<SecretsReady>().having((s) => s.pending, "pending", {"s2": SecretChange.permission}));

    reload.complete(ApiResponse.success(SesoriSecretList(secrets: [_token, _login.copyWith(alwaysAllowed: true)])));
    expect(await unconfirmed, isFalse);
    expect(
      cubit.state,
      isA<SecretsReady>().having((s) => s.pending, "pending", isEmpty).having((s) => s.secrets, "secrets", [
        _token,
        _login.copyWith(alwaysAllowed: true),
      ]),
    );
  });

  test("a list read before a removal landed doesn't bring the row back", () async {
    when(
      () => api.remove(
        request: const RemoveSecretRequest(secretId: "s1"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();
    final staleList = Completer<ApiResponse<SesoriSecretList>>();
    when(() => api.list()).thenAnswer((_) => staleList.future);

    final refreshing = cubit.refresh();
    expect(
      await cubit.remove(
        secretId: "s1",
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isTrue,
    );
    // The stale read runs again, and the bridge no longer lists the secret.
    when(() => api.list()).thenAnswer((_) async => ApiResponse.success(const SesoriSecretList(secrets: [_login])));
    staleList.complete(ApiResponse.success(const SesoriSecretList(secrets: [_token, _login])));
    await refreshing;

    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
  });

  test("a reload after an unconfirmed change still lands when another row's change succeeds meanwhile", () async {
    final staleList = Completer<ApiResponse<SesoriSecretList>>();
    when(
      () => api.setAlwaysAllowed(
        request: const SetSecretAlwaysAllowedRequest(secretId: "s2", alwaysAllowed: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      // The bridge applied it, then the reply was lost; the reload is slow.
      when(() => api.list()).thenAnswer((_) => staleList.future);
      return ApiResponse.error(ApiError.generic());
    });
    when(
      () => api.setAlwaysAllowed(
        request: const SetSecretAlwaysAllowedRequest(secretId: "s1", alwaysAllowed: false),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    final cubit = await create();

    final unconfirmed = cubit.setAlwaysAllowed(
      secretId: "s2",
      alwaysAllowed: true,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    await pumpEventQueue();
    expect(
      await cubit.setAlwaysAllowed(
        secretId: "s1",
        alwaysAllowed: false,
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isTrue,
    );
    when(() => api.list()).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriSecretList(secrets: [_token.copyWith(alwaysAllowed: false), _login.copyWith(alwaysAllowed: true)]),
      ),
    );
    staleList.complete(
      ApiResponse.success(SesoriSecretList(secrets: [_token, _login.copyWith(alwaysAllowed: true)])),
    );
    expect(await unconfirmed, isFalse);

    expect(
      cubit.state,
      isA<SecretsReady>().having(
        (s) => s.secrets,
        "secrets",
        [_token.copyWith(alwaysAllowed: false), _login.copyWith(alwaysAllowed: true)],
      ),
    );
  });

  test("a refresh during a removal keeps the row locked until the removal answers", () async {
    final removed = Completer<ApiResponse<SuccessEmptyResponse>>();
    when(
      () => api.remove(
        request: const RemoveSecretRequest(secretId: "s1"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => removed.future);
    final cubit = await create();

    final removing = cubit.remove(
      secretId: "s1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    await cubit.refresh();
    expect((cubit.state as SecretsReady).pending, {"s1": SecretChange.removal});

    removed.complete(ApiResponse.success(const SuccessEmptyResponse()));
    expect(await removing, isTrue);
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_login]));
    expect((cubit.state as SecretsReady).pending, isEmpty);
  });

  test("a failed reload nobody asked for keeps the list", () async {
    final cubit = await create();
    when(() => api.list()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

    status.add(connectedStatus());
    await pumpEventQueue();
    verify(() => api.list()).called(2);
    expect(cubit.state, isA<SecretsReady>().having((s) => s.secrets, "secrets", [_token, _login]));

    await cubit.refresh();
    expect(cubit.state, isA<SecretsFailed>());
  });
}
