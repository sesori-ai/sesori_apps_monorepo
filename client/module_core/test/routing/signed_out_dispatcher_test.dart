import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockAuthSession() extends Mock implements AuthSession;

class _MockRouteDispatcher() extends Mock implements RouteDispatcher;

void main() {
  test("only a signed-out account is brought to the sign-in screen", () async {
    final states = BehaviorSubject<AuthState>.seeded(const AuthState.initial());
    addTearDown(states.close);
    final session = _MockAuthSession();
    when(() => session.authStateStream).thenAnswer((_) => states.stream);
    final routes = _MockRouteDispatcher();
    final dispatcher = SignedOutDispatcher(authSession: session, routeDispatcher: routes)..start();
    addTearDown(dispatcher.dispose);

    states
      ..add(const AuthState.authenticating())
      ..add(const AuthState.failed(error: "denied"));
    await pumpEventQueue();
    verifyNever(routes.returnToSignIn);

    states.add(const AuthState.unauthenticated());
    await pumpEventQueue();
    verify(routes.returnToSignIn).called(1);
  });
}
