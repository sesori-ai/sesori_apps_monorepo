import "connection_service.dart";
import "models/connection_status.dart";

/// The computer a request may reach. `RelayHttpApiClient` refuses to send one
/// that is meant for another computer than the connected one.
sealed class const RequestComputer();

/// Only the computer the app worked on when the user acted: a request that
/// changes something, or carries something typed for it. Take it when the user
/// starts the action, before any wait or confirmation, never when sending.
final class const OnlyComputer({required final String? bridgeId}) extends RequestComputer;

/// Whichever computer is connected: a read, or an action on an id that only
/// its own computer knows.
final class const ConnectedComputer() extends RequestComputer;

/// The request was not sent, because the app moved to another computer.
class const OtherComputerConnectedException() implements Exception {
  @override
  String toString() => "Not sent: the app is connected to another computer than the request was made for";
}

extension CurrentComputer on ConnectionService {
  /// The computer the app works on right now.
  OnlyComputer get currentComputer => OnlyComputer(bridgeId: currentStatus.targetBridgeId);
}

/// The computer that one chat, agent or page belongs to: the one it was opened
/// on, or the first one known after that. It stays the same however the app
/// moves meanwhile.
class ContentComputer({required final ConnectionService _connectionService}) {
  OnlyComputer? _known;

  this {
    computer;
  }

  OnlyComputer get computer {
    if (_known case final known?) return known;
    final current = _connectionService.currentComputer;
    if (current.bridgeId != null) _known = current;
    return current;
  }
}
