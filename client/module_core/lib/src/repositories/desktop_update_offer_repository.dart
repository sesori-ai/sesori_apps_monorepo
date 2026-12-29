import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/desktop_update_offer_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "models/desktop_update_offer_result.dart";

@lazySingleton
class DesktopUpdateOfferRepository({required final DesktopUpdateOfferApi _api}) {
  Future<DesktopUpdateOfferResult> load() async => _resultOf(response: await _api.getOffer());

  Future<DesktopUpdateOfferResult> requestRestart({
    required OnlyComputer computer,
    required DesktopRestartTiming timing,
  }) async => _resultOf(
    response: await _api.requestRestart(timing: timing, computer: computer),
  );

  Future<DesktopUpdateOfferResult> cancelPendingRestart({required OnlyComputer computer}) async =>
      _resultOf(response: await _api.cancelPendingRestart(computer: computer));

  static DesktopUpdateOfferResult _resultOf({required ApiResponse<DesktopUpdateOffer> response}) => switch (response) {
    SuccessResponse(:final data) => DesktopUpdateOfferLoaded(offer: data),
    ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const DesktopUpdateOfferUnsupported(),
    ErrorResponse(error: NonSuccessCodeError(errorCode: 409)) => const DesktopUpdateNotReady(),
    ErrorResponse(:final error) => DesktopUpdateOfferFailure(error: error),
  };
}
