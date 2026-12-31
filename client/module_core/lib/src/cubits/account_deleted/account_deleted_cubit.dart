import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/account_deletion_service.dart";

const _noteDuration = Duration(seconds: 6);

/// The sign-in screen's "Account deleted" note: what became of the account's
/// Apple access, or null while there is no note.
class AccountDeletedCubit({required final AccountDeletionService _service}) extends Cubit<AppleAccess?> {
  late final StreamSubscription<AppleAccess?> _deleted;
  Timer? _timer;

  this : super(_service.deleted.value) {
    _deleted = _service.deleted.listen((appleAccess) {
      _timer?.cancel();
      _timer = switch (appleAccess) {
        // It asks for something, so it stays until the user closes it.
        AppleAccess.notRemoved || null => null,
        AppleAccess.removed ||
        AppleAccess.notApplicable ||
        AppleAccess.unknown => Timer(_noteDuration, _service.dismissDeleted),
      };
      emit(appleAccess);
    });
  }

  void dismiss() => _service.dismissDeleted();

  /// The note belongs to this sign-in screen and must not show at a later one.
  @override
  Future<void> close() async {
    _timer?.cancel();
    await _deleted.cancel();
    _service.dismissDeleted();
    return await super.close();
  }
}
