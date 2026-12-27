import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/inbox_counts.dart";
import "../../services/models/project_list_state.dart";
import "sesori_home_state.dart";

part "sesori_home_surface.freezed.dart";

/// Why Sesori's chat is not live yet. The chat's shape shows at once either
/// way; only what it says over its placeholder differs.
enum SesoriChatPendingReason() {
  /// The computer has not answered yet.
  connecting,

  /// The paired computer is offline or out of reach.
  offline,

  /// The computer answered, but Sesori could not be loaded from it.
  loadFailed,
}

/// What Sesori's home puts on screen, on phone and desktop alike.
///
/// A paired computer opens on the chat at once: its placeholder stands in,
/// saying why, until the computer answers. While the first setup may still be
/// ahead, a neutral page waits for that answer instead. Only setting a computer
/// up, Sesori's first run and a bridge too old for Sesori take the page instead.
@Freezed()
sealed class SesoriHomeSurface with _$SesoriHomeSurface {
  /// The open profile's live chat. It stays while the computer is offline,
  /// with the connection banner saying so.
  const factory chat({required SesoriProfileSummary profile, required InboxCounts? counts}) = SesoriHomeSurfaceChat;

  /// The chat's placeholder, until the computer answers with it.
  const factory pendingChat({required SesoriChatPendingReason reason}) = SesoriHomeSurfacePendingChat;

  /// Whether the chat or the first setup comes next is not known yet, so
  /// neither shows.
  const factory checkingSetup() = SesoriHomeSurfaceCheckingSetup;

  /// No computer was ever paired: the setup checklist.
  const factory connectSetup() = SesoriHomeSurfaceConnectSetup;

  /// Sesori is not set up on the computer yet; see [SesoriHomeFirstRun].
  const factory firstRun({
    required List<SesoriEligibleHarness> eligibleHarnesses,
    required SesoriFirstRunSetup setup,
  }) = SesoriHomeSurfaceFirstRun;

  /// The computer's bridge, at [bridgeVersion], must be updated first.
  const factory bridgeUpdate({required String bridgeVersion}) = SesoriHomeSurfaceBridgeUpdate;

  /// What the home shows for Sesori's [home] state while the project list,
  /// which knows whether the computer is reachable, is in [projects].
  factory of({required SesoriHomeState home, required ProjectListState projects}) {
    final disconnected = switch (projects) {
      ProjectListBridgeDisconnected(:final hasRegisteredBridges) =>
        hasRegisteredBridges ? _Disconnected.paired : _Disconnected.neverPaired,
      ProjectListLoading() || ProjectListLoaded() || ProjectListFailed() => null,
    };
    return switch ((home, disconnected)) {
      // What the chat last showed stays: the banner says the computer is gone.
      (SesoriHomeChat(:final profile, :final counts), _) => SesoriHomeSurface.chat(profile: profile, counts: counts),
      (_, _Disconnected.neverPaired) => const SesoriHomeSurface.connectSetup(),
      (_, _Disconnected.paired) => const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.offline),
      // A list that failed has no connection to wait on, so the page says so.
      (SesoriHomeLoading(setupUnconfirmed: true), null) when projects is! ProjectListFailed =>
        const SesoriHomeSurface.checkingSetup(),
      (SesoriHomeLoading(), null) => const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.connecting),
      (SesoriHomeLoadFailed(), null) => const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.loadFailed),
      (SesoriHomeFirstRun(:final eligibleHarnesses, :final setup), null) => SesoriHomeSurface.firstRun(
        eligibleHarnesses: eligibleHarnesses,
        setup: setup,
      ),
      (SesoriHomeBridgeUpdateRequired(:final bridgeVersion), null) => SesoriHomeSurface.bridgeUpdate(
        bridgeVersion: bridgeVersion,
      ),
    };
  }
}

/// How the project list reports a computer out of reach.
enum _Disconnected() {
  paired,
  neverPaired,
}
