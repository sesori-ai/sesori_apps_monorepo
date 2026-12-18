import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class MockNotificationPreferencesRepository() extends Mock implements NotificationPreferencesRepository;

const _userA = AuthUser(
  id: "user-a",
  provider: AuthProvider.github,
  providerUserId: "github-a",
  providerUsername: "alpha",
  email: null,
);
const _userB = AuthUser(
  id: "user-b",
  provider: AuthProvider.google,
  providerUserId: "google-b",
  providerUsername: "beta",
  email: null,
);
const _preferences = NotificationPreferences(
  toggles: {
    NotificationCategory.aiInteraction: true,
    NotificationCategory.connectionStatus: true,
    NotificationCategory.systemUpdate: false,
  },
  inboxThreshold: NotificationInboxThreshold.high,
);
final _userBPreferences = _preferences.copyWith(
  toggles: {..._preferences.toggles, NotificationCategory.systemUpdate: true},
);

void main() {
  late MockAuthSession authSession;
  late MockNotificationPreferencesRepository repository;
  late BehaviorSubject<AuthState> authStates;
  late NotificationPreferencesService service;

  setUp(() {
    authSession = MockAuthSession();
    repository = MockNotificationPreferencesRepository();
    authStates = BehaviorSubject.seeded(const AuthState.authenticated(user: _userA));
    when(() => authSession.currentState).thenAnswer((_) => authStates.value);
    when(() => authSession.authStateStream).thenAnswer((_) => authStates.stream);
    service = NotificationPreferencesService(authSession: authSession, repository: repository);
  });

  tearDown(() async {
    await service.dispose();
    await authStates.close();
  });

  test("rejects obsolete results and reloads through the replacement account", () async {
    final userAResponse = Completer<NotificationPreferences>();
    when(() => repository.getAll(userId: _userA.id)).thenAnswer((_) => userAResponse.future);
    when(
      () => repository.getAll(userId: _userB.id),
    ).thenAnswer((_) async => _userBPreferences);

    final obsolete = service.getAll();
    authStates.add(const AuthState.authenticated(user: _userB));
    await Future<void>.delayed(Duration.zero);
    userAResponse.complete(_preferences);

    await expectLater(obsolete, throwsA(isA<NotAuthenticatedError>()));
    expect(await service.getAll(), _userBPreferences);
    verify(() => repository.clearCache(userId: _userA.id)).called(1);
    verify(() => repository.getAll(userId: _userB.id)).called(1);
  });

  test("publishes account availability and blocks requests after logout", () async {
    final statuses = <NotificationPreferencesAccountStatus>[];
    final subscription = service.accountStatusStream.listen(statuses.add);
    await Future<void>.delayed(Duration.zero);

    authStates.add(const AuthState.unauthenticated());
    await Future<void>.delayed(Duration.zero);

    expect(statuses, [
      NotificationPreferencesAccountStatus.available,
      NotificationPreferencesAccountStatus.unavailable,
    ]);
    await expectLater(service.getAll(), throwsA(isA<NotAuthenticatedError>()));
    await subscription.cancel();
  });

  test("foreground lookup defaults to enabled when account-bound loading fails", () async {
    when(
      () => repository.isEnabled(
        userId: _userA.id,
        category: NotificationCategory.aiInteraction,
      ),
    ).thenThrow(ApiError.generic());

    expect(
      await service.isEnabled(category: NotificationCategory.aiInteraction),
      isTrue,
    );
  });

  test("foreground lookup is disabled when no account is available", () async {
    authStates.add(const AuthState.unauthenticated());
    await Future<void>.delayed(Duration.zero);

    expect(
      await service.isEnabled(category: NotificationCategory.aiInteraction),
      isFalse,
    );
    verifyNever(
      () => repository.isEnabled(
        userId: _userA.id,
        category: NotificationCategory.aiInteraction,
      ),
    );
  });

  test("foreground lookup uses current auth state before its stream event arrives", () async {
    when(() => authSession.currentState).thenReturn(const AuthState.unauthenticated());

    expect(
      await service.isEnabled(category: NotificationCategory.aiInteraction),
      isFalse,
    );
    verifyNever(
      () => repository.isEnabled(
        userId: _userA.id,
        category: NotificationCategory.aiInteraction,
      ),
    );
  });

  test("unknown foreground category is disabled when no account is available", () async {
    authStates.add(const AuthState.unauthenticated());
    await Future<void>.delayed(Duration.zero);

    expect(
      await service.isEnabled(category: NotificationCategory.unknown),
      isFalse,
    );
  });

  test("foreground lookup is disabled when its account becomes obsolete", () async {
    final response = Completer<bool>();
    when(
      () => repository.isEnabled(
        userId: _userA.id,
        category: NotificationCategory.aiInteraction,
      ),
    ).thenAnswer((_) => response.future);

    final enabled = service.isEnabled(category: NotificationCategory.aiInteraction);
    authStates.add(const AuthState.authenticated(user: _userB));
    await Future<void>.delayed(Duration.zero);
    response.complete(true);

    expect(await enabled, isFalse);
  });

  test("in-flight foreground lookup rechecks current auth state before its stream event arrives", () async {
    final response = Completer<bool>();
    when(
      () => repository.isEnabled(
        userId: _userA.id,
        category: NotificationCategory.aiInteraction,
      ),
    ).thenAnswer((_) => response.future);

    final enabled = service.isEnabled(category: NotificationCategory.aiInteraction);
    when(() => authSession.currentState).thenReturn(const AuthState.unauthenticated());
    response.complete(true);

    expect(await enabled, isFalse);
  });

  test("foreground lookup defaults to enabled after the repository deadline", () async {
    when(
      () => repository.isEnabled(
        userId: _userA.id,
        category: NotificationCategory.aiInteraction,
      ),
    ).thenThrow(TimeoutException("Notification preference read timed out"));

    expect(
      await service.isEnabled(category: NotificationCategory.aiInteraction),
      isTrue,
    );
  });
}
