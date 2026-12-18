import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotificationKind;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../api/disk_space_api.dart";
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
  required final DiskSpaceApi _disk,
  required final String _path,
  required final SesoriProfileRepository _profiles,
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
  required final UserNotificationService _notifications,
}) {
  static const int _gibibyte = 1024 * 1024 * 1024;
  static const int warnBelowBytes = 5 * _gibibyte;
  static const int criticalBelowBytes = 1 * _gibibyte;
  static const int rearmMarginBytes = _gibibyte ~/ 2;

  bool _lowSent = false;
  bool _criticalSent = false;

  /// Reads the free space once and sends the warnings a fall below a line
  /// calls for. Never throws.
  Future<void> check() async {
    try {
      final free = await _disk.freeBytes(path: _path);
      if (_lowSent && free >= warnBelowBytes + rearmMarginBytes) _lowSent = false;
      if (_criticalSent && free >= criticalBelowBytes + rearmMarginBytes) _criticalSent = false;
      if (!_criticalSent && free < criticalBelowBytes) {
        // A fall straight past both lines sends only the critical warning.
        _criticalSent = true;
        _lowSent = true;
        await _warn(level: DiskSpaceLevel.critical, free: free);
      } else if (!_lowSent && free < warnBelowBytes) {
        _lowSent = true;
        await _warn(level: DiskSpaceLevel.low, free: free);
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not check the free disk space of $_path", error, stackTrace);
    }
  }

  Future<void> _warn({required DiskSpaceLevel level, required int free}) async {
    final gib = (free / _gibibyte).toStringAsFixed(1);
    Log.w("Only $gib GiB free on the disk holding $_path");
    final orchestrators = <SesoriAgent>[
      for (final profile in await _profiles.listProfiles())
        if (profile.archivedAt == null) ?await _agents.orchestratorOf(profileId: profile.id),
    ];
    for (final orchestrator in orchestrators) {
      unawaited(_tell(orchestrator: orchestrator, level: level, gib: gib));
    }
    final first = orchestrators.firstOrNull;
    if (level == DiskSpaceLevel.critical && first != null) {
      final result = await _notifications.notify(
        caller: SesoriToolCaller(sessionId: first.sessionId),
        kind: SesoriNotificationKind.urgent,
        title: "Disk almost full",
        body: "Only $gib GiB free on this computer's disk. Builds and agents fail once it is full.",
        reason: "Free disk space fell below 1 GiB.",
      );
      if (result is UserNotificationRefused) Log.w("Low disk notification was refused: ${result.reason}");
    }
  }

  Future<void> _tell({required SesoriAgent orchestrator, required DiskSpaceLevel level, required String gib}) async {
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () => SessionNotice(
        summary: switch (level) {
          DiskSpaceLevel.low => "Disk space low · $gib GiB free",
          DiskSpaceLevel.critical => "Disk almost full · $gib GiB free",
        },
        guidance: switch (level) {
          DiskSpaceLevel.low =>
            "The disk holding the user's home folder has only $gib GiB free, under Sesori's 5 GiB warning line. "
                "Builds and agents fail once it is full. Free space: remove build outputs, caches and worktrees no "
                "longer needed, and avoid starting large builds until there is room again.",
          DiskSpaceLevel.critical =>
            "The disk holding the user's home folder has only $gib GiB free, under Sesori's 1 GiB critical line, and "
                "Sesori told the user's phone. Builds and agents are about to fail. Free space now: remove build "
                "outputs, caches and worktrees no longer needed, and hold off new builds until there is room again.",
        },
        reference: null,
        detail: null,
      ),
      onSent: null,
    );
    Log.i("Low disk notice of orchestrator ${orchestrator.id}: ${outcome.name}");
  }
}

/// How far free disk space has fallen.
enum DiskSpaceLevel() {
  /// Under [LowDiskSpaceService.warnBelowBytes].
  low,

  /// Under [LowDiskSpaceService.criticalBelowBytes].
  critical,
}
