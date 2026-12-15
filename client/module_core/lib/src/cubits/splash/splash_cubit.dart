import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../routing/app_routes.dart";
import "splash_state.dart";

/// Resolves the startup route from local token storage only.
///
/// Splash stays intentionally lightweight: it never calls the auth server and
/// never validates tokens over the network. Downstream screens and services
/// own real connection/auth validation.
class SplashCubit({
  required final AuthSession _authSession,
  required final FailureReporter _failureReporter,
}) extends Cubit<SplashState> {
  /// The token reads go through native secure storage, which has no timeout of
  /// its own. A read that never returns must not hold the splash forever.
  static const sessionCheckTimeout = Duration(seconds: 10);

  this : super(const SplashState.initializing()) {
    _checkSession();
  }

  /// Runs the local session check again after it timed out.
  void retry() {
    if (state is! SplashTimedOut) return;
    _authSession.forgetPendingLocalSessionReads();
    emit(const SplashState.initializing());
    _checkSession();
  }

  void _checkSession() {
    _resolveInitialRoute()
        .timeout(sessionCheckTimeout)
        .then(
          (route) {
            if (!isClosed) emit(SplashState.ready(route: route));
          },
          onError: (Object error, StackTrace stackTrace) {
            if (isClosed) return;
            if (error is TimeoutException) {
              loge("Splash: local session check timed out", error, stackTrace);
              unawaited(
                _failureReporter
                    .recordFailure(
                      error: error,
                      stackTrace: stackTrace,
                      uniqueIdentifier: "splash_session_check_timeout",
                      fatal: false,
                      reason: "Splash local session check timed out",
                      information: const [],
                    )
                    .catchError((Object error, StackTrace stackTrace) {
                      logw("Failed to record splash session check timeout", error, stackTrace);
                    }),
              );
              emit(const SplashState.timedOut());
              return;
            }
            loge("Splash: local session check failed", error, stackTrace);
            emit(const SplashState.ready(route: AppRoute.login()));
          },
        )
        .ignore();
  }

  Future<AppRoute> _resolveInitialRoute() async {
    if (!await _authSession.hasLocallyValidSession()) return const AppRoute.login();
    // Best-effort, network-free rehydrate of the in-memory auth state so
    // downstream screens (e.g. onboarding) know the signed-in account after a
    // restart. Never affects routing.
    await _authSession.restoreLocalSession();
    return const AppRoute.sesori();
  }
}
