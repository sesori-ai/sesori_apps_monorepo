import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../push/push_send_outcome.dart";
import "../repositories/disk_space_repository.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "session_notice_service.dart";
import "user_notification_service.dart";

/// Warns before the disk holding the user's home folder fills, as it did
/// during agent builds on 2026-12-14. Below [warnBelowBytes] free, each
/// orchestrator gets one notice; below [criticalBelowBytes], one more, and the
/// user's phone gets an urgent notification. Each warning goes out once per
/// fall, and is armed again only once free space is back [rearmMarginBytes]
/// above its line. Nothing is kept across a bridge restart, so a bridge
/// started on a full disk warns again.
class LowDiskSpaceService({
  required final DiskSpaceRepository _disk,
  required final SesoriProfileRepository _profiles,
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
  required final UserNotificationService _notifications,
}) {
  static const int _gibibyte = 1024 * 1024 * 1024;
  static const int warnBelowBytes = 5 * _gibibyte;
  static const int criticalBelowBytes = 1 * _gibibyte;
  static const int rearmMarginBytes = _gibibyte ~/ 2;

  /// The collapse key of the phone alert.
  static const String _alertKey = "bridge-alert-disk-space";

  /// The warning sent for the current fall below each line, or null while
  /// that line is armed. A critical warning also takes the low line, so a
  /// queued low warning is dropped once it is superseded.
  _SentWarning? _low;
  _SentWarning? _critical;

  /// Whether the current critical fall's phone alert failed to send, so the
  /// next check sends it again.
  bool _phonePending = false;

  /// Reads the free space once and sends the warnings a fall below a line
  /// calls for. Never throws.
  Future<void> check() async {
    try {
      final free = await _disk.homeFreeBytes();
      if (_low != null && free >= warnBelowBytes + rearmMarginBytes) _low = null;
      if (_critical != null && free >= criticalBelowBytes + rearmMarginBytes) {
        _critical = null;
        _phonePending = false;
      }
      // A fall straight past both lines sends only the critical warning.
      final DiskSpaceLevel? level;
      if (_critical == null && free < criticalBelowBytes) {
        level = DiskSpaceLevel.critical;
      } else if (_low == null && free < warnBelowBytes) {
        level = DiskSpaceLevel.low;
      } else {
        level = null;
      }
      if (level == null && !_phonePending) return;
      final orchestrators = <SesoriAgent>[
        for (final profile in await _profiles.listProfiles())
          if (profile.archivedAt == null) ?await _agents.orchestratorOf(profileId: profile.id),
      ];
      final first = orchestrators.firstOrNull;
      // Left armed, so a later check warns once Sesori has an orchestrator.
      if (first == null) return;
      final gib = (free / _gibibyte).toStringAsFixed(1);
      if (level == null) {
        await _alertPhone(profileId: first.profileId, gib: gib);
        return;
      }
      Log.w("Only $gib GiB free on the disk holding ${_disk.homePath}");
      final warning = _SentWarning(level: level);
      _low = warning;
      if (level == DiskSpaceLevel.critical) {
        _critical = warning;
        _phonePending = true;
      }
      final phone = switch (level) {
        DiskSpaceLevel.low => null,
        DiskSpaceLevel.critical => await _alertPhone(profileId: first.profileId, gib: gib),
      };
      for (final orchestrator in orchestrators) {
        unawaited(_tell(orchestrator: orchestrator, warning: warning, gib: gib, phone: phone));
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not check the free disk space of ${_disk.homePath}", error, stackTrace);
    }
  }

  /// Sends the phone alert, leaving it pending when the send failed.
  Future<PushSendOutcome> _alertPhone({required String profileId, required String gib}) async {
    final outcome = await _notifications.notifyFromBridge(
      profileId: profileId,
      alertKey: _alertKey,
      title: "Disk almost full",
      body: "Only $gib GiB free on this computer's disk. Builds and agents fail once it is full.",
    );
    _phonePending = outcome is PushNotDelivered && outcome.reason == PushUndeliveredReason.pushError;
    return outcome;
  }

  /// Whether [warning] still stands: its line has not re-armed since, nor has
  /// a critical warning superseded it.
  bool _stands({required _SentWarning warning}) => switch (warning.level) {
    DiskSpaceLevel.low => identical(_low, warning),
    DiskSpaceLevel.critical => identical(_critical, warning),
  };

  Future<void> _tell({
    required SesoriAgent orchestrator,
    required _SentWarning warning,
    required String gib,
    required PushSendOutcome? phone,
  }) async {
    final phoneText = switch (phone) {
      null => "",
      PushSent() => " Sesori told the user's phone.",
      PushNotDelivered(reason: PushUndeliveredReason.pushError) =>
        " Sesori's phone alert failed to send; it tries again at the next check.",
      PushNotDelivered(:final reason) => " Sesori's phone alert reached no device (${reason.name}).",
    };
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      // Dropped when space recovered, or the fall went critical, meanwhile.
      build: () => !_stands(warning: warning)
          ? null
          : SessionNotice(
              summary: switch (warning.level) {
                DiskSpaceLevel.low => "Disk space low · $gib GiB free",
                DiskSpaceLevel.critical => "Disk almost full · $gib GiB free",
              },
              guidance: switch (warning.level) {
                DiskSpaceLevel.low =>
                  "The disk holding the user's home folder has only $gib GiB free, under Sesori's 5 GiB warning "
                      "line. Builds and agents fail once it is full. Free space: remove build outputs, caches and "
                      "worktrees no longer needed, and avoid starting large builds until there is room again.",
                DiskSpaceLevel.critical =>
                  "The disk holding the user's home folder has only $gib GiB free, under Sesori's 1 GiB critical "
                      "line.$phoneText Builds and agents are about to fail. Free space now: remove build outputs, "
                      "caches and worktrees no longer needed, and hold off new builds until there is room again.",
              },
              reference: null,
              detail: null,
            ),
      onSent: null,
    );
    Log.i("Low disk notice of orchestrator ${orchestrator.id}: ${outcome.name}");
  }
}

/// One warning sent for a fall below the [level] line.
final class _SentWarning({required final DiskSpaceLevel level});

/// How far free disk space has fallen.
enum DiskSpaceLevel() {
  /// Under [LowDiskSpaceService.warnBelowBytes].
  low,

  /// Under [LowDiskSpaceService.criticalBelowBytes].
  critical,
}
