import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:test/test.dart";

class _InMemoryPersister() extends Fake implements PersisterRepository {
  final Map<String, bool> data = {};

  @override
  Future<bool?> readBool({required BoolPersistenceKey key}) async => data[key.storageKey];

  @override
  Future<void> writeBool({required BoolPersistenceKey key, required bool value}) async => data[key.storageKey] = value;

  @override
  Future<void> deleteBool({required BoolPersistenceKey key}) async => data.remove(key.storageKey);
}

class _MockAuthSession() extends Mock implements AuthSession;

void main() {
  late _InMemoryPersister persister;
  late _MockAuthSession auth;
  late BehaviorSubject<AuthState> authState;

  setUp(() {
    persister = _InMemoryPersister();
    auth = _MockAuthSession();
    authState = BehaviorSubject.seeded(const AuthState.initial());
    when(() => auth.authStateStream).thenAnswer((_) => authState.stream);
  });
  tearDown(() => authState.close());

  /// The store of one launch, with a session on this device or none.
  Future<SesoriSetupStore> launch({required bool signedIn}) async {
    when(auth.hasLocallyValidSession).thenAnswer((_) async => signedIn);
    final store = SesoriSetupStore(persister: persister, authSession: auth);
    addTearDown(store.dispose);
    await store.load();
    return store;
  }

  test("an install signed in all along is never unconfirmed", () async {
    expect((await launch(signedIn: true)).isUnconfirmed, isFalse);
  });

  test("a launch signed out stays unconfirmed across relaunches until the chat opens", () async {
    expect((await launch(signedIn: false)).isUnconfirmed, isTrue);
    // macOS quit and reopened the app after the sign-in, in the middle of the setup.
    final reopened = await launch(signedIn: true);
    expect(reopened.isUnconfirmed, isTrue);

    await reopened.confirm();
    expect(reopened.isUnconfirmed, isFalse);
    expect((await launch(signedIn: true)).isUnconfirmed, isFalse);
  });

  test("signing out makes the setup unconfirmed again, as another account may come next", () async {
    final store = await launch(signedIn: true);
    authState.add(const AuthState.unauthenticated());
    await pumpEventQueue();
    expect(store.isUnconfirmed, isTrue);
  });
}
