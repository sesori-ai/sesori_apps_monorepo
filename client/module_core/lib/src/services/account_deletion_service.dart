import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/relay/relay_device_signer.dart";
import "../logging/logging.dart";
import "../platform/url_launcher.dart";
import "../repositories/account_deletion_repository.dart";
import "../repositories/models/account_deletion_models.dart";
import "../repositories/product_analytics_preference_repository.dart";

const _browserPollDelay = Duration(seconds: 1);
const _retryDelay = Duration(seconds: 2);
const _maxDeleteRequests = 4;
const _refreshDeadline = Duration(seconds: 20);

/// The delete request and its retries must not start with a token about to expire.
const _minTokenTtl = Duration(minutes: 2);

sealed class const AccountDeletionOutcome();

final class const AccountDeleted({required final String userId}) extends AccountDeletionOutcome;

/// Trying again needs a new proof.
final class const AccountDeletionNeedsProof() extends AccountDeletionOutcome;

/// Trying again may send the same pass.
final class const AccountDeletionFailed() extends AccountDeletionOutcome;

/// Deletes the signed-in account: proves it's the owner, asks the server, then
/// removes what the account left on this device.
@lazySingleton
class AccountDeletionService({
  required final AccountDeletionRepository _repository,
  required final ProductAnalyticsPreferenceRepository _analyticsPreferenceRepository,
  required final RelayDeviceSigner _deviceSigner,
  required final AuthSession _authSession,
  required final AuthTokenProvider _authTokenProvider,
  required final UrlLauncher _urlLauncher,
}) {
  final BehaviorSubject<AppleAccess?> _deleted = BehaviorSubject.seeded(null);

  /// Non-null from a deletion until [dismissDeleted]: the sign-in screen shows
  /// "Account deleted" meanwhile. The value says what became of the account's
  /// Apple access.
  ValueStream<AppleAccess?> get deleted => _deleted.stream;

  late final StreamSubscription<AuthState> _authStates;
  bool _isDeleting = false;

  /// The account a delete request got no clear answer for, until its session
  /// ends or someone signs in.
  String? _unansweredUserId;

  this {
    _authStates = _authSession.authStateStream.listen((state) {
      // While deleting, the requests themselves find out.
      if (_isDeleting) return;
      switch (state) {
        case AuthUnauthenticated(sessionEnded: true):
          // The deletion arrived and ended the session.
          if (_unansweredUserId case final userId?) {
            unawaited(_finish(userId: userId, appleAccess: AppleAccess.unknown));
          }
        case AuthUnauthenticated() || AuthAuthenticated():
          _unansweredUserId = null;
        case AuthInitial() || AuthAuthenticating() || AuthFailed():
          break;
      }
    });
  }

  /// Whether the account may already be deleted, so nobody can say that it's
  /// still there.
  bool get mayBeDeleted => _unansweredUserId != null;

  void dismissDeleted() => _deleted.add(null);

  Future<bool> isOffered() => _repository.isOffered();

  Future<AccountProof> proveWithApple({required AppleSignInProof proof}) => _repository.proveWithApple(proof: proof);

  Future<AccountProof> proveWithPassword({required String password}) =>
      _repository.proveWithPassword(password: password);

  /// Opens the sign-in page and waits for its result. Once [isCancelled], it
  /// stops asking, and a confirmation in the browser deletes nothing.
  Future<AccountProof> proveInBrowser({required bool Function() isCancelled}) async {
    final proof = await _repository.startBrowserProof();
    if (proof == null) return const AccountProofFailed();
    if (isCancelled()) return const AccountProofWithdrawn();
    if (!await _urlLauncher.launch(proof.authUrl)) return const AccountProofFailed();

    var expired = false;
    final expiry = Timer(proof.expiresIn, () => expired = true);
    try {
      while (!expired && !isCancelled()) {
        final result = await _repository.readBrowserProof(sessionToken: proof.sessionToken);
        if (result != null) return result;
        await Future<void>.delayed(_browserPollDelay);
      }
      return const AccountProofWithdrawn();
    } finally {
      expiry.cancel();
    }
  }

  /// Deletes the account. The request is safe to repeat, so one without an
  /// answer is sent again.
  Future<AccountDeletionOutcome> deleteAccount({required String deletionPass}) async {
    _isDeleting = true;
    try {
      return await _delete(deletionPass: deletionPass);
    } finally {
      _isDeleting = false;
    }
  }

  Future<AccountDeletionOutcome> _delete({required String deletionPass}) async {
    final authState = _authSession.currentState;
    if (authState is! AuthAuthenticated) return const AccountDeletionFailed();
    final userId = authState.user.id;
    try {
      final token = await _authTokenProvider.getFreshAccessToken(minTtl: _minTokenTtl).timeout(_refreshDeadline);
      if (token == null && _authSession.currentState is AuthAuthenticated) return const AccountDeletionFailed();
    } on TimeoutException catch (error, stackTrace) {
      logw("Failed to get a token for deleting the account", error, stackTrace);
      return const AccountDeletionFailed();
    }

    for (var request = 1; request <= _maxDeleteRequests; request++) {
      // The pass is this account's, so it's never sent as another one.
      if (_isReplaced(userId: userId)) break;
      final wasUnanswered = _unansweredUserId == userId;
      // Until a clear answer, also when something throws.
      _unansweredUserId = userId;
      final answer = await _repository.deleteAccount(deletionPass: deletionPass);
      switch (answer) {
        case AccountDeletionDone(:final appleAccess):
          await _finish(userId: userId, appleAccess: appleAccess);
          return AccountDeleted(userId: userId);
        case AccountDeletionPassInvalid():
          // A recorded deletion answers 200 whatever the pass, so there is none.
          _unansweredUserId = null;
          return const AccountDeletionNeedsProof();
        case AccountDeletionRefused():
          // Says nothing about an earlier request that may have arrived.
          if (!wasUnanswered) _unansweredUserId = null;
          return const AccountDeletionFailed();
        case AccountDeletionUnanswered():
          break;
        case AccountDeletionNotAuthenticated():
          if (!wasUnanswered) _unansweredUserId = null;
          if (_authSession.currentState case AuthUnauthenticated(:final sessionEnded)) {
            // An earlier request arrived: the deletion ended this session.
            if (sessionEnded && wasUnanswered) {
              await _finish(userId: userId, appleAccess: AppleAccess.unknown);
              return AccountDeleted(userId: userId);
            }
            return const AccountDeletionFailed();
          }
      }
      if (request < _maxDeleteRequests) await Future<void>.delayed(_retryDelay);
    }
    switch (_authSession.currentState) {
      case AuthUnauthenticated(sessionEnded: true) when mayBeDeleted:
        await _finish(userId: userId, appleAccess: AppleAccess.unknown);
        return AccountDeleted(userId: userId);
      case AuthAuthenticated(:final user) when user.id == userId:
        return const AccountDeletionFailed();
      case AuthInitial() || AuthUnauthenticated() || AuthAuthenticating() || AuthAuthenticated() || AuthFailed():
        _unansweredUserId = null;
        return const AccountDeletionFailed();
    }
  }

  Future<void> _finish({required String userId, required AppleAccess appleAccess}) async {
    if (!_isReplaced(userId: userId)) {
      // Before signing out, so the sign-in screen has it from its first frame.
      _deleted.add(appleAccess);
      // Signing out also deletes what the user left unsent.
      await _authSession.clearDeletedAccount(userId: userId);
      await _attempt(what: "device key", action: _deviceSigner.forgetDeviceKey);
    }
    await _attempt(
      what: "analytics choice",
      action: () => _analyticsPreferenceRepository.deleteLocal(userId: userId),
    );
    _unansweredUserId = null;
  }

  /// Whether another account signed in since, for example while an answer was
  /// on its way.
  bool _isReplaced({required String userId}) => switch (_authSession.currentState) {
    AuthAuthenticated(:final user) => user.id != userId,
    AuthInitial() || AuthUnauthenticated() || AuthAuthenticating() || AuthFailed() => false,
  };

  Future<void> _attempt({required String what, required Future<void> Function() action}) async {
    try {
      await action();
    } on Object catch (error, stackTrace) {
      loge("Failed to remove the deleted account's $what", error, stackTrace);
    }
  }

  @disposeMethod
  Future<void> dispose() async {
    await _authStates.cancel();
    await _deleted.close();
  }
}
