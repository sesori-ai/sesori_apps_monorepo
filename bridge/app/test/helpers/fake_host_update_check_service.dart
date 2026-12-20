import "dart:async";

import "package:sesori_bridge/src/services/host_update_service.dart";
import "package:sesori_shared/sesori_shared.dart";

/// A [HostUpdateCheckService] whose resting status and check answer tests set.
class FakeHostUpdateCheckService() implements HostUpdateCheckService {
  HostUpdateStatus resting = const HostUpdateStatus.idle();
  Future<HostUpdateStatus> Function() onCheck = () async => const HostUpdateStatus.upToDate();
  int checkCount = 0;
  final StreamController<void> _hostChanges = StreamController<void>.broadcast();

  void emitHostChange() => _hostChanges.add(null);

  @override
  Future<HostUpdateStatus> restingStatus() async => resting;

  @override
  Future<HostUpdateStatus> check() {
    checkCount++;
    return onCheck();
  }

  bool restartAccepted = false;

  @override
  Future<bool> restart() async => restartAccepted;

  @override
  Stream<void> get hostChanged => _hostChanges.stream;

  @override
  Future<void> dispose() => _hostChanges.close();
}

/// A [HostUpdateService] for tests that don't exercise updates.
HostUpdateService idleHostUpdateService() => HostUpdateService(checkService: FakeHostUpdateCheckService());
