import "dart:async";
import "dart:convert";
import "dart:io" show ContentType;

import "package:fake_async/fake_async.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late _Server server;
  late _AuthSession authSession;
  late _AnalyticsPreferences analyticsPreferences;
  late _DeviceSigner deviceSigner;
  late MockUrlLauncher urlLauncher;
  late _TokenProvider tokenProvider;
  late AccountDeletionService service;

  setUpAll(registerCoreFallbackValues);

  AccountDeletionService createService() => AccountDeletionService(
    repository: AccountDeletionRepository(
      api: AccountDeletionApi(client: server),
      deviceDescriptorProvider: _DeviceDescriptor(),
    ),
    analyticsPreferenceRepository: analyticsPreferences,
    deviceSigner: deviceSigner,
    authSession: authSession,
    authTokenProvider: tokenProvider,
    urlLauncher: urlLauncher,
  );

  setUp(() {
    server = _Server();
    authSession = _AuthSession();
    analyticsPreferences = _AnalyticsPreferences();
    when(() => analyticsPreferences.deleteLocal(userId: any(named: "userId"))).thenAnswer((_) async {});
    deviceSigner = _DeviceSigner();
    when(deviceSigner.forgetDeviceKey).thenAnswer((_) async {});
    tokenProvider = _TokenProvider();
    when(() => tokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl"))).thenAnswer((_) async => "token");
    urlLauncher = MockUrlLauncher();
    when(() => urlLauncher.launch(any())).thenAnswer((_) async => true);
    service = createService();
  });

  group("offer", () {
    for (final (name, status, extra, offered) in [
      ("a server that has it", 200, {"accountDeletion": true}, true),
      ("a server that switched it off", 200, {"accountDeletion": false}, false),
      ("a server from before it", 200, <String, bool>{}, false),
      ("a failing server", 500, {"accountDeletion": true}, false),
    ]) {
      test("$name: $offered", () async {
        server.answers.add((status, {"user": testAuthUser().toJson(), ...extra}));
        expect(await service.isOffered(), offered);
      });
    }
  });

  group("browser proof", () {
    void answerStart() => server.answers.add((200, {"authUrl": "https://example.com/confirm", "expiresIn": 600}));

    AccountProof? prove() => fakeAsync((async) {
      AccountProof? result;
      unawaited(service.proveInBrowser(isCancelled: () => false).then((value) => result = value));
      async.elapse(const Duration(minutes: 1));
      return result;
    });

    test("opens the page, waits through no result and a restart, and returns the pass", () {
      answerStart();
      server.answers.addAll([
        (200, {"status": "pending"}),
        (503, {"status": "error", "message": "service_restarting"}),
        null,
        (200, {"status": "complete", "deletionPass": "pass-1", "expiresIn": 600}),
      ]);

      expect(prove(), isA<AccountProofPassed>().having((it) => it.deletionPass, "pass", "pass-1"));

      verify(() => urlLauncher.launch(Uri.parse("https://example.com/confirm"))).called(1);
      final start = server.requests.first;
      expect((start.method, start.url.path), ("POST", "/auth/account-deletion/browser"));
      expect(jsonDecode(start.body), {
        "clientType": "app_ios",
        "device": {"name": "Test iPhone", "osVersion": "iOS 26.1", "appVersion": "2.0.4"},
      });
      final tokens = {for (final request in server.requests) request.headers["X-Sesori-Session-Token"]};
      expect(tokens.single, matches(RegExp(r"^[0-9a-f]{64}$")));

      // A finished attempt's token stays finished, so the next one is new.
      server.requests.clear();
      answerStart();
      server.answers.add((200, {"status": "denied"}));
      expect(prove(), isA<AccountProofWithdrawn>());
      expect(tokens, isNot(contains(server.requests.first.headers["X-Sesori-Session-Token"])));
    });

    test("tells the results apart", () {
      for (final (status, matcher) in [
        ("different_account", isA<AccountProofDifferentAccount>()),
        ("denied", isA<AccountProofWithdrawn>()),
        ("expired", isA<AccountProofWithdrawn>()),
        ("error", isA<AccountProofFailed>()),
        ("something_new", isA<AccountProofFailed>()),
      ]) {
        answerStart();
        server.answers.add((200, {"status": status}));
        expect(prove(), matcher, reason: status);
      }
    });

    test("a server without the route, and a page that didn't open, fail", () {
      server.answers.add((404, {"error": "not_found"}));
      expect(prove(), isA<AccountProofFailed>());

      answerStart();
      when(() => urlLauncher.launch(any())).thenAnswer((_) async => false);
      expect(prove(), isA<AccountProofFailed>());
    });

    test(
      "stops asking once cancelled or expired",
      () => fakeAsync((async) {
        server.answers.add((200, {"authUrl": "https://example.com/confirm", "expiresIn": 60}));
        server.fallback = (200, {"status": "pending"});
        var cancelled = false;
        AccountProof? result;
        unawaited(service.proveInBrowser(isCancelled: () => cancelled).then((value) => result = value));
        async.elapse(const Duration(seconds: 10));
        cancelled = true;
        async.elapse(const Duration(seconds: 2));
        expect(result, isA<AccountProofWithdrawn>());

        server.answers.add((200, {"authUrl": "https://example.com/confirm", "expiresIn": 60}));
        cancelled = false;
        result = null;
        unawaited(service.proveInBrowser(isCancelled: () => cancelled).then((value) => result = value));
        async.elapse(const Duration(seconds: 62));
        expect(result, isA<AccountProofWithdrawn>());
      }),
    );
  });

  group("direct proofs", () {
    const appleProof = AppleSignInProof(idToken: "id-token", nonce: "nonce", authorizationCode: "code");

    test("the password and Apple's sheet give a pass", () async {
      server.answers.addAll([
        (200, {"deletionPass": "pass-1", "expiresIn": 600}),
        (200, {"deletionPass": "pass-2", "expiresIn": 600}),
      ]);
      expect(await service.proveWithPassword(password: "secret"), isA<AccountProofPassed>());
      expect(await service.proveWithApple(proof: appleProof), isA<AccountProofPassed>());
      expect(
        {for (final request in server.requests) request.url.path: jsonDecode(request.body)},
        {
          "/auth/account-deletion/password": {"password": "secret"},
          "/auth/account-deletion/apple": {"idToken": "id-token", "nonce": "nonce", "authorizationCode": "code"},
        },
      );
    });

    test("a rejected proof is a wrong password, but a failed Apple sign-in", () async {
      server.fallback = (403, {"error": "proof_rejected"});
      expect(await service.proveWithPassword(password: "wrong"), isA<AccountProofWrongPassword>());
      expect(await service.proveWithApple(proof: appleProof), isA<AccountProofFailed>());
    });

    test("another Apple account, too many tries, an unknown code and no answer", () async {
      server.answers.addAll([
        (409, {"error": "different_account"}),
        (429, {"error": "too_many_requests"}),
        (400, {"error": "something_new"}),
        null,
      ]);
      expect(await service.proveWithApple(proof: appleProof), isA<AccountProofDifferentAccount>());
      expect(await service.proveWithPassword(password: "secret"), isA<AccountProofFailed>());
      expect(await service.proveWithPassword(password: "secret"), isA<AccountProofFailed>());
      expect(await service.proveWithPassword(password: "secret"), isA<AccountProofFailed>());
    });
  });

  group("delete", () {
    AccountDeletionOutcome? delete() => fakeAsync((async) {
      AccountDeletionOutcome? result;
      unawaited(service.deleteAccount(deletionPass: "pass-1").then((value) => result = value));
      async.elapse(const Duration(minutes: 3));
      return result;
    });

    void expectCleared({required bool cleared}) {
      expect(authSession.cleared, cleared ? ["user-1"] : isEmpty);
      if (cleared) {
        verify(deviceSigner.forgetDeviceKey).called(1);
        verify(() => analyticsPreferences.deleteLocal(userId: "user-1")).called(1);
      } else {
        verifyNever(deviceSigner.forgetDeviceKey);
        verifyNever(() => analyticsPreferences.deleteLocal(userId: any(named: "userId")));
        expect(service.deleted.value, isNull);
      }
    }

    test("clears this device and announces it before the sign-out", () {
      server.answers.add((200, {"status": "deleted", "appleAccess": "not_removed"}));
      authSession.onClear = () => expect(service.deleted.value, AppleAccess.notRemoved);

      expect(delete(), isA<AccountDeleted>().having((it) => it.userId, "user", "user-1"));

      expect(jsonDecode(server.requests.single.body), {"deletionPass": "pass-1"});
      expectCleared(cleared: true);
      service.dismissDeleted();
      expect(service.deleted.value, isNull);
    });

    test("one clean-up that fails doesn't stop the others", () {
      server.answers.add((200, {"status": "deleted", "appleAccess": "something_new"}));
      when(deviceSigner.forgetDeviceKey).thenThrow(StateError("keychain"));
      expect(delete(), isA<AccountDeleted>().having((it) => it.userId, "user", "user-1"));
      expect(service.deleted.value, AppleAccess.unknown);
      expectCleared(cleared: true);
    });

    test("sends it again when there was no answer", () {
      server.answers.addAll([
        null,
        (200, {"status": "deleted", "appleAccess": "not_applicable"}),
      ]);
      expect(delete(), isA<AccountDeleted>().having((it) => it.userId, "user", "user-1"));
      expect(server.requests, hasLength(2));
      expectCleared(cleared: true);
    });

    test("a session that ends after an unanswered request means it's deleted", () {
      server.answers.add(null);
      server.onRequest = () {
        if (server.requests.length > 1) authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
      };
      server.fallback = (401, {"error": "unauthorized"});
      expect(delete(), isA<AccountDeleted>().having((it) => it.userId, "user", "user-1"));
      expectCleared(cleared: true);
    });

    test("a session that ended elsewhere before any request arrived isn't a deletion", () {
      server.onRequest = () => authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
      server.fallback = (401, {"error": "unauthorized"});
      expect(delete(), const AccountDeletionFailed());
      expectCleared(cleared: false);
    });

    test("a refusal deletes nothing here, and says whether the pass still counts", () {
      for (final (status, code, outcome) in [
        (403, "deletion_pass_invalid", const AccountDeletionNeedsProof()),
        (500, "internal", const AccountDeletionFailed()),
        (404, "not_found", const AccountDeletionFailed()),
      ]) {
        server.requests.clear();
        server.answers.add((status, {"error": code}));
        expect(delete(), outcome, reason: code);
        expect(server.requests, hasLength(1));
        expect(service.mayBeDeleted, isFalse, reason: code);
        expectCleared(cleared: false);
      }
    });

    test("a request that arrived, with every answer lost, may have deleted the account; Try again finds out", () {
      // The server records the deletion, but no answer comes back.
      expect(delete(), const AccountDeletionFailed());
      expect(server.requests, hasLength(4));
      expect(service.mayBeDeleted, isTrue);
      expectCleared(cleared: false);

      // A failure of its own says nothing about the earlier request.
      server.answers.add((500, {"error": "internal"}));
      expect(delete(), const AccountDeletionFailed());
      expect(service.mayBeDeleted, isTrue);

      server.answers.add((200, {"status": "deleted", "appleAccess": "not_applicable"}));
      expect(delete(), isA<AccountDeleted>());
      expectCleared(cleared: true);
    });

    group("the account is already gone, but every answer got lost:", () {
      late DeleteAccountCubit flow;

      // The sheet's own flow, up to "We couldn't reach Sesori".
      void loseEveryAnswer(FakeAsync async) {
        server.answers.addAll([
          (200, {"user": testAuthUser().toJson(), "accountDeletion": true}),
          (200, {"deletionPass": "pass-1", "expiresIn": 600}),
        ]);
        // Its listener has to run on the fake clock too.
        service = createService();
        flow = DeleteAccountCubit(service: service, onDeleted: ({required userId}) async {});
        async.flushMicrotasks();
        flow.confirm();
        unawaited(flow.proveWithPassword(password: "secret"));
        async.elapse(const Duration(minutes: 1));
        expect(flow.state, const DeleteAccountState.failed(mayBeDeleted: true));
        expect(service.deleted.value, isNull);
      }

      for (final tokenRefused in [false, true]) {
        test("Try again ends on Account deleted${tokenRefused ? ", also when the token is refused" : ""}", () {
          fakeAsync((async) {
            loseEveryAnswer(async);
            final states = <DeleteAccountState>[];
            final subscription = flow.stream.listen(states.add);
            if (tokenRefused) {
              server.onRequest = () => authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
              server.fallback = (401, {"error": "unauthorized"});
            } else {
              server.answers.add((200, {"status": "deleted", "appleAccess": "not_applicable"}));
            }
            unawaited(flow.retry());
            async.elapse(const Duration(seconds: 3));

            expect(service.deleted.value, isNotNull);
            expect(authSession.cleared, ["user-1"]);
            expect(states, [const DeleteAccountState.deleting()]);
            unawaited(subscription.cancel());
          });
        });
      }

      test("after Close, the next refused refresh says Account deleted", () {
        fakeAsync((async) {
          loseEveryAnswer(async);
          flow.cancel();
          async.elapse(const Duration(minutes: 5));
          expect(service.deleted.value, isNull);

          authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
          async.flushMicrotasks();
          expect(service.deleted.value, AppleAccess.unknown);
          expect(authSession.cleared, ["user-1"]);
          verify(deviceSigner.forgetDeviceKey).called(1);
        });
      });

      test("logging out or signing in again proves nothing, and a later end is an ordinary one", () {
        for (final state in [
          const AuthState.unauthenticated(),
          AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2")),
        ]) {
          fakeAsync((async) {
            loseEveryAnswer(async);
            authSession.emit(state);
            async.flushMicrotasks();
            authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
            async.flushMicrotasks();
            expect(service.deleted.value, isNull);
            expect(authSession.cleared, isEmpty);
            authSession.emit(AuthState.authenticated(user: testAuthUser()));
            async.flushMicrotasks();
          });
        }
      });
    });

    test("a pass the server refuses proves that the earlier request didn't arrive", () {
      expect(delete(), const AccountDeletionFailed());
      server.answers.add((403, {"error": "deletion_pass_invalid"}));
      expect(delete(), const AccountDeletionNeedsProof());
      expect(service.mayBeDeleted, isFalse);
    });

    test("a gateway's error isn't the server's answer", () {
      server.fallback = (502, {"message": "Bad gateway"});
      expect(delete(), const AccountDeletionFailed());
      expect(server.requests, hasLength(4));
      expect(service.mayBeDeleted, isTrue);
    });

    test("a session that ends on Try again, after no answer at all, means it's deleted", () {
      expect(delete(), const AccountDeletionFailed());
      when(() => tokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl"))).thenAnswer((_) async {
        authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
        return null;
      });
      server.fallback = (401, {"error": "unauthorized"});
      expect(delete(), isA<AccountDeleted>());
      expectCleared(cleared: true);
    });

    test("sends nothing without a token, and doesn't wait forever for one", () {
      for (final token in [Future<String?>.value(), Completer<String?>().future]) {
        when(() => tokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl"))).thenAnswer((_) => token);
        expect(delete(), const AccountDeletionFailed());
        expect(server.requests, isEmpty);
        expect(service.mayBeDeleted, isFalse);
      }
    });

    test("another server's page isn't an answer", () {
      server.fallback = (200, {"page": "Welcome to our Wi-Fi"});
      expect(delete(), const AccountDeletionFailed());
      expect(server.requests, hasLength(4));
      expectCleared(cleared: false);
    });

    test("another account that signed in meanwhile keeps its session and device key", () {
      server.answers.add((200, {"status": "deleted", "appleAccess": "not_applicable"}));
      server.onRequest = () => authSession.emit(AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2")));
      expect(delete(), isA<AccountDeleted>());
      expect(service.deleted.value, isNull);
      expect(authSession.cleared, isEmpty);
      verifyNever(deviceSigner.forgetDeviceKey);
      verify(() => analyticsPreferences.deleteLocal(userId: "user-1")).called(1);
    });

    test("isn't sent again once another account signed in", () {
      server.onRequest = () => authSession.emit(AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2")));
      expect(delete(), const AccountDeletionFailed());
      expect(server.requests, hasLength(1));
      expect(service.mayBeDeleted, isFalse);
      expectCleared(cleared: false);
    });

    test("gives up after a while without any answer", () {
      expect(delete(), const AccountDeletionFailed());
      expect(server.requests, hasLength(4));
      expectCleared(cleared: false);
    });
  });
}

/// Answers in order; null and an empty list are a lost connection.
class _Server() extends Fake implements AuthenticatedHttpApiClient {
  final List<(int, Map<String, Object?>)?> answers = [];
  final List<http.Request> requests = [];
  (int, Map<String, Object?>)? fallback;
  void Function()? onRequest;

  late final HttpApiClient _client = HttpApiClient(
    MockClient((request) async {
      requests.add(request);
      onRequest?.call();
      final answer = answers.isEmpty ? fallback : answers.removeAt(0);
      if (answer == null) throw http.ClientException("no answer");
      return http.Response(jsonEncode(answer.$2), answer.$1);
    }),
  );

  @override
  Future<ApiResponse<T>> get<T>(
    Uri url, {
    required T Function(dynamic json) fromJson,
    Map<String, String>? headers,
    ContentType? contentType,
    bool logBody = false,
  }) => _client.get(url, fromJson: fromJson, headers: headers);

  @override
  Future<ApiResponse<T>> post<T>(
    Uri url, {
    required T Function(dynamic json) fromJson,
    Map<String, String>? headers,
    required Object? body,
    ContentType? contentType,
    bool logBody = false,
  }) => _client.post(url, fromJson: fromJson, headers: headers, body: body);
}

class _AuthSession() extends Fake implements AuthSession {
  final BehaviorSubject<AuthState> _states = BehaviorSubject.seeded(AuthState.authenticated(user: testAuthUser()));
  final List<String> cleared = [];
  void Function()? onClear;

  @override
  AuthState get currentState => _states.value;

  @override
  ValueStream<AuthState> get authStateStream => _states.stream;

  void emit(AuthState state) => _states.add(state);

  @override
  Future<void> clearDeletedAccount({required String userId}) async {
    onClear?.call();
    cleared.add(userId);
  }
}

class _AnalyticsPreferences() extends Mock implements ProductAnalyticsPreferenceRepository;

class _DeviceSigner() extends Mock implements RelayDeviceSigner;

class _TokenProvider() extends Mock implements AuthTokenProvider;

class _DeviceDescriptor() implements OAuthDeviceDescriptorProvider {
  @override
  Future<OAuthDeviceDescriptor> describe() async => const OAuthDeviceDescriptor(
    clientType: AuthClientType.appIos,
    device: DeviceInfo(name: "Test iPhone", osVersion: "iOS 26.1", appVersion: "2.0.4"),
  );
}
