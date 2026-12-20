import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

/// The outcome of reading a bridge's update status.
sealed class const HostUpdateLoadResult();

final class const HostUpdateLoaded({required final HostUpdateStatus status}) extends HostUpdateLoadResult;

/// The bridge predates the update routes.
final class const HostUpdateLoadUnsupported() extends HostUpdateLoadResult;

final class const HostUpdateLoadFailure({required final ApiError error}) extends HostUpdateLoadResult;

/// The outcome of asking a bridge to check for and install an update.
sealed class const HostUpdateCheckResult();

final class const HostUpdateCheckStarted() extends HostUpdateCheckResult;

/// The bridge predates the update routes.
final class const HostUpdateCheckUnsupported() extends HostUpdateCheckResult;

final class const HostUpdateCheckFailure({required final ApiError error}) extends HostUpdateCheckResult;

/// The outcome of asking a bridge to restart into its installed update.
enum HostRestartResult() {
  accepted,

  /// The bridge can't restart here: no systemd unit that brings it back, no
  /// install waiting, or a bridge older than the route.
  unavailable,
  failed,
}

/// The outcome of reading the version a bridge runs.
sealed class const HostRunningVersionResult();

final class const HostRunningVersionLoaded({required final String version}) extends HostRunningVersionResult;

final class const HostRunningVersionFailure({required final ApiError error}) extends HostRunningVersionResult;
