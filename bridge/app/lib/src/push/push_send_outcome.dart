/// Whether a push that a caller waits on reached the user's devices, as far
/// as the auth server knows.
sealed class const PushSendOutcome();

/// The push service accepted the push for [devices] devices. That is not
/// proof the user saw it.
final class const PushSent({required final int devices}) extends PushSendOutcome;

final class const PushNotDelivered({required final PushUndeliveredReason reason}) extends PushSendOutcome;

/// Why a push reached no device.
enum PushUndeliveredReason() {
  /// The user has no device registered for push.
  noDevice,

  /// Every device had notifications denied in its OS settings.
  permissionDenied,

  /// Every device turned this kind of push off in Sesori's settings.
  turnedOff,

  /// No device that took it was seen in the last 30 days.
  inactiveDevices,

  /// The auth server or the push service failed, or could not be reached.
  pushError,
}
