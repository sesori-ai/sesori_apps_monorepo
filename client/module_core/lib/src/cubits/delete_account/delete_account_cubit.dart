import "dart:async";

import "package:bloc/bloc.dart";

import "../../logging/logging.dart";
import "../../repositories/models/account_deletion_models.dart";
import "../../services/account_deletion_service.dart";
import "delete_account_state.dart";

/// The Account page's "Delete account", from the row to the deleted account.
class DeleteAccountCubit({
  required final AccountDeletionService _service,

  /// What this device still has to end once the account is gone, such as the
  /// bridge the desktop app runs. Runs even when the page has closed.
  required final Future<void> Function({required String userId}) _onDeleted,
}) extends Cubit<DeleteAccountState> {
  /// Counts up to leave a proof behind: only the latest attempt's result counts.
  int _attempt = 0;
  String? _deletionPass;

  this : super(const DeleteAccountState.unavailable()) {
    unawaited(_askWhetherOffered());
  }

  Future<void> _askWhetherOffered() async {
    try {
      final offered = await _service.isOffered();
      if (offered && !isClosed) emit(const DeleteAccountState.confirming());
    } on Object catch (error, stackTrace) {
      logw("Failed to ask whether the account can be deleted", error, stackTrace);
    }
  }

  void confirm() {
    if (state is DeleteAccountConfirming) emit(const DeleteAccountState.signingIn(problem: null, waiting: false));
  }

  /// Leaves the flow. The server is already deleting once that has started.
  void cancel() {
    if (state is DeleteAccountUnavailable || state is DeleteAccountDeleting) return;
    _attempt++;
    _deletionPass = null;
    emit(const DeleteAccountState.confirming());
  }

  Future<void> proveInBrowser() => _prove(proof: (isCancelled) => _service.proveInBrowser(isCancelled: isCancelled));

  /// [showSheet] returns null when the user closed Apple's sheet.
  Future<void> proveWithApple({required Future<AppleSignInProof?> Function() showSheet}) => _prove(
    proof: (isCancelled) async {
      final proof = await showSheet();
      return proof == null || isCancelled()
          ? const AccountProofWithdrawn()
          : await _service.proveWithApple(proof: proof);
    },
  );

  Future<void> proveWithPassword({required String password}) =>
      _prove(proof: (_) => _service.proveWithPassword(password: password));

  Future<void> _prove({required Future<AccountProof> Function(bool Function() isCancelled) proof}) async {
    if (state case DeleteAccountSigningIn(waiting: false)) {
      final attempt = ++_attempt;
      bool isCancelled() => _attempt != attempt;
      emit(const DeleteAccountState.signingIn(problem: null, waiting: true));
      AccountProof result;
      try {
        result = await proof(isCancelled);
      } on Object catch (error, stackTrace) {
        loge("Failed to confirm the account's owner", error, stackTrace);
        result = const AccountProofFailed();
      }
      if (isCancelled()) return;
      switch (result) {
        case AccountProofPassed(:final deletionPass):
          _deletionPass = deletionPass;
          await _delete(deletionPass: deletionPass);
        case AccountProofDifferentAccount():
          emit(const DeleteAccountState.signingIn(problem: DeleteAccountProofProblem.differentAccount, waiting: false));
        case AccountProofWrongPassword():
          emit(const DeleteAccountState.signingIn(problem: DeleteAccountProofProblem.wrongPassword, waiting: false));
        case AccountProofWithdrawn():
          emit(const DeleteAccountState.signingIn(problem: null, waiting: false));
        case AccountProofFailed():
          emit(DeleteAccountState.failed(mayBeDeleted: _service.mayBeDeleted));
      }
    }
  }

  Future<void> retry() async {
    if (state is! DeleteAccountFailed) return;
    if (_deletionPass case final deletionPass?) return await _delete(deletionPass: deletionPass);
    emit(const DeleteAccountState.signingIn(problem: null, waiting: false));
  }

  Future<void> _delete({required String deletionPass}) async {
    emit(const DeleteAccountState.deleting());
    AccountDeletionOutcome outcome;
    try {
      outcome = await _service.deleteAccount(deletionPass: deletionPass);
    } on Object catch (error, stackTrace) {
      loge("Failed to delete the account", error, stackTrace);
      outcome = const AccountDeletionFailed();
    }
    switch (outcome) {
      case AccountDeleted(:final userId):
        // The sign-in screen has replaced this page.
        await _onDeleted(userId: userId);
        return;
      case AccountDeletionNeedsProof():
        _deletionPass = null;
      case AccountDeletionFailed():
        break;
    }
    if (!isClosed) emit(DeleteAccountState.failed(mayBeDeleted: _service.mayBeDeleted));
  }

  @override
  Future<void> close() {
    _attempt++;
    return super.close();
  }
}
