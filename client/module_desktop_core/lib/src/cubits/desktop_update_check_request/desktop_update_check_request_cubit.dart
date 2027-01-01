import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../services/desktop_update_service.dart";

/// Counts each "Check for Updates…" chosen in the macOS app menu, so the shell
/// opens Settings on the update row for it.
class DesktopUpdateCheckRequestCubit({required DesktopUpdateService service}) extends Cubit<int> {
  late final StreamSubscription<void> _subscription;

  this : super(0) {
    _subscription = service.checkRequests.listen(
      (_) => emit(state + 1),
      onError: (Object error, StackTrace stackTrace) {
        loge("Desktop update check request stream failed", error, stackTrace);
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
