import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

/// What a computer switcher shows: every computer of the account, most
/// recently seen first, which one the app works on, and which one is this
/// surface's own.
@immutable
final class const ComputerSwitcherState({
  required final List<BridgeSummary> computers,

  /// The computer the app works on, or `null` while none is known yet (no
  /// stored pick and no connection that reached a computer).
  required final String? targetId,

  /// The bridge this surface supervises on its own computer, or `null` when it
  /// supervises none (the phone) or its id is not known yet.
  required final String? localId,

  /// How many questions and To-dos wait on each other computer, by bridge id,
  /// as last read. A computer missing here has not been read, or its read
  /// failed.
  required final Map<String, int> waitingCounts,
}) {
  /// The computer to mark as current. Without a target that is this computer;
  /// a surface without one of its own is served the most recently seen
  /// computer, the list's first, which is also the one the Projects header
  /// names.
  String? get currentId => targetId ?? localId ?? computers.firstOrNull?.id;

  /// The [currentId] computer's name, or null while the list doesn't name it.
  String? get currentName => computers.where((computer) => computer.id == currentId).firstOrNull?.name;

  /// Whether the app works on a computer other than this surface's own. A
  /// missing target counts as this computer.
  bool get viewsAnotherComputer => targetId != null && targetId != localId;

  /// Whether the app is known to work on this surface's own computer: both
  /// ids are known and match. False on the phone and while either is unknown.
  bool get viewsThisComputer => localId != null && targetId == localId;

  /// Whether [bridgeId] is the computer this surface runs on. Never true on a
  /// surface without a computer of its own (the phone).
  bool isThisComputer({required String bridgeId}) => bridgeId == localId;

  /// Whether [bridgeId] can be removed from the account: a listed computer
  /// that is offline and not this surface's own. An online one would only be
  /// taken off the list until its bridge reports in again, and this computer
  /// stops being reachable by turning its bridge off instead.
  bool canRemove({required String bridgeId}) =>
      !isThisComputer(bridgeId: bridgeId) &&
      computers.any((computer) => computer.id == bridgeId && computer.status == BridgeRegistrationStatus.inactive);

  /// How many questions and To-dos wait on [bridgeId], for a badge: 0 for the
  /// current computer, whose profiles carry their own badges, and for one that
  /// is offline or has not been read.
  int waitingCount({required String bridgeId}) {
    if (bridgeId == currentId) return 0;
    final online = computers.any(
      (computer) => computer.id == bridgeId && computer.status == BridgeRegistrationStatus.active,
    );
    return online ? waitingCounts[bridgeId] ?? 0 : 0;
  }
}
