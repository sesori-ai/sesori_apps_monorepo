import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../api/host_update_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "models/host_update_result.dart";

@lazySingleton
class HostUpdateRepository({required final HostUpdateApi _api}) {
  Future<HostUpdateLoadResult> load() async => switch (await _api.getStatus()) {
    SuccessResponse(:final data) => HostUpdateLoaded(status: data),
    ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const HostUpdateLoadUnsupported(),
    ErrorResponse(:final error) => HostUpdateLoadFailure(error: error),
  };

  Future<HostUpdateCheckResult> startCheck({required OnlyComputer computer}) async =>
      switch (await _api.startCheck(computer: computer)) {
        // The bridge accepts a check with a bodiless 202.
        SuccessResponse() || ErrorResponse(error: EmptyResponseError()) => const HostUpdateCheckStarted(),
        ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const HostUpdateCheckUnsupported(),
        ErrorResponse(:final error) => HostUpdateCheckFailure(error: error),
      };

  Future<HostRestartResult> requestRestart({required OnlyComputer computer}) async =>
      switch (await _api.requestRestart(computer: computer)) {
        // The bridge accepts a restart with a bodiless 202.
        SuccessResponse() || ErrorResponse(error: EmptyResponseError()) => HostRestartResult.accepted,
        ErrorResponse(error: NonSuccessCodeError(errorCode: 404 || 409)) => HostRestartResult.unavailable,
        ErrorResponse(:final error) => _failed(error: error),
      };

  /// The version the bridge runs, read fresh from its health.
  Future<HostRunningVersionResult> loadRunningVersion() async => switch (await _api.getHealth()) {
    SuccessResponse(:final data) => HostRunningVersionLoaded(version: data.version),
    ErrorResponse(:final error) => HostRunningVersionFailure(error: error),
  };

  static HostRestartResult _failed({required ApiError error}) {
    logw("Failed to ask the bridge to restart into its update", error);
    return HostRestartResult.failed;
  }
}
