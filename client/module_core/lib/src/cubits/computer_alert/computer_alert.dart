import "package:meta/meta.dart";

/// News about the account's computers, to announce over whatever is on
/// screen. Every announcement is a distinct value, so a listener sees each one
/// even when two name the same computer.
@immutable
sealed class const ComputerAlert();

/// A computer that was just linked to the account, to announce with an offer
/// to switch to it.
final class const LinkedComputerAlert({
  required final String bridgeId,
  required final String name,
}) extends ComputerAlert;

/// The computer the app just left by itself, because it was removed from the
/// account on another device. [name] is null when no list named it since the
/// app started.
final class const RemovedComputerAlert({required final String? name}) extends ComputerAlert;
