import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/cubits/splash/splash_cubit.dart";
import "package:sesori_dart_core/src/cubits/splash/splash_state.dart";
import "package:sesori_dart_core/src/routing/app_routes.dart";
import "package:test/test.dart";

class _MockAuthSession() extends Mock implements AuthSession;

void main() {
  group("SplashCubit", () {
    late _MockAuthSession authSession;

    setUp(() {
      authSession = _MockAuthSession();
    });

    test("initial state is SplashInitializing", () {
      when(authSession.hasLocallyValidSession).thenAnswer((_) async => false);

      final cubit = SplashCubit(authSession);
      addTearDown(cubit.close);

      expect(cubit.state, isA<SplashInitializing>());
    });

    test("emits SplashReady(sesori) when local session appears valid", () async {
      when(authSession.hasLocallyValidSession).thenAnswer((_) async => true);
      when(() => authSession.restoreLocalSession()).thenAnswer((_) async => true);

      final cubit = SplashCubit(authSession);
      addTearDown(cubit.close);
      final completed = cubit.stream.firstWhere((s) => s is SplashReady);

      final state = await completed;

      expect(state, isA<SplashReady>());
      expect((state as SplashReady).route, isA<AppRouteSesori>());
      verify(() => authSession.restoreLocalSession()).called(1);
      verifyNever(() => authSession.restoreSession());
    });

    test("emits SplashReady(login) when no local session is available", () async {
      when(authSession.hasLocallyValidSession).thenAnswer((_) async => false);

      final cubit = SplashCubit(authSession);
      addTearDown(cubit.close);
      final state = await cubit.stream.firstWhere((s) => s is SplashReady);

      expect((state as SplashReady).route, isA<AppRouteLogin>());
      verifyNever(() => authSession.restoreLocalSession());
      verifyNever(() => authSession.restoreSession());
    });

    test("emits SplashReady(login) when local session check throws", () async {
      when(authSession.hasLocallyValidSession).thenThrow(StateError("storage failed"));

      final cubit = SplashCubit(authSession);
      addTearDown(cubit.close);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, isA<SplashReady>());
      expect((cubit.state as SplashReady).route, isA<AppRouteLogin>());
      verifyNever(() => authSession.restoreSession());
    });

    test("times out a session check that never returns, and retry runs it again", () {
      fakeAsync((async) {
        final stuckRead = Completer<bool>();
        when(authSession.hasLocallyValidSession).thenAnswer((_) => stuckRead.future);

        final cubit = SplashCubit(authSession);
        async.elapse(SplashCubit.sessionCheckTimeout - const Duration(milliseconds: 1));
        expect(cubit.state, isA<SplashInitializing>());

        async.elapse(const Duration(milliseconds: 1));
        expect(cubit.state, isA<SplashTimedOut>());

        when(authSession.hasLocallyValidSession).thenAnswer((_) async => false);
        cubit.retry();
        expect(cubit.state, isA<SplashInitializing>());
        async.flushMicrotasks();

        expect((cubit.state as SplashReady).route, isA<AppRouteLogin>());
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });
  });
}
