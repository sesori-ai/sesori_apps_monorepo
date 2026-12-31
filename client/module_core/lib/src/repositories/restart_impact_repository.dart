import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/restart_impact_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";

@lazySingleton
class RestartImpactRepository({required final RestartImpactApi _api}) {
  /// How long the restart question waits for the answer before it does without.
  static const Duration timeout = Duration(seconds: 5);

  /// What a restart of [computer]'s bridge would stop right now; null when
  /// that isn't known, because the bridge is too old or didn't answer in time.
  Future<RestartImpact?> read({required OnlyComputer computer}) => _read(computer: computer).timeout(
    timeout,
    onTimeout: () {
      logw("The bridge took too long to say what a restart stops");
      return null;
    },
  );

  Future<RestartImpact?> _read({required OnlyComputer computer}) async {
    switch (await _api.getImpact(computer: computer)) {
      case SuccessResponse(:final data):
        return data;
      case ErrorResponse(error: NonSuccessCodeError(errorCode: 404)):
        return null;
      case ErrorResponse(:final error):
        logw("Failed to read what a restart of the bridge stops", error);
        return null;
    }
  }
}
