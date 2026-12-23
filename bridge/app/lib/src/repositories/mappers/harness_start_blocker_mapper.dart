import "package:sesori_shared/sesori_shared.dart" show SesoriHarnessUnavailableReason;

import "../models/harness_start_blocker.dart";

extension HarnessStartBlockerMapper on HarnessStartBlocker {
  SesoriHarnessUnavailableReason toUnavailableReason() => switch (this) {
    HarnessStartBlocker.installing => SesoriHarnessUnavailableReason.installing,
    HarnessStartBlocker.notInstalled => SesoriHarnessUnavailableReason.notInstalled,
    HarnessStartBlocker.outdated => SesoriHarnessUnavailableReason.outdated,
    HarnessStartBlocker.signInRequired => SesoriHarnessUnavailableReason.signInRequired,
    HarnessStartBlocker.unusable => SesoriHarnessUnavailableReason.unusable,
    HarnessStartBlocker.failed => SesoriHarnessUnavailableReason.failed,
    HarnessStartBlocker.stopping => SesoriHarnessUnavailableReason.stopping,
    HarnessStartBlocker.turnedOff => SesoriHarnessUnavailableReason.turnedOff,
    HarnessStartBlocker.checking => SesoriHarnessUnavailableReason.checking,
    HarnessStartBlocker.setupUnknown => SesoriHarnessUnavailableReason.setupUnknown,
  };
}
