/// The lines `host_update_sim_test.dart` prints for its wrapping script.
///
/// A `HOST_UPDATE_STEP:` line cues a simulator screenshot, so it is only
/// produced once the test has checked that the simulator is signed in to the
/// requested dev account. Before that, the same message is a plain
/// `HOST_UPDATE_DIAG:` line that no script screenshots: a reused simulator
/// could still be showing another account.
String hostUpdateSimLine({required String message, required bool accountVerified}) =>
    accountVerified ? "HOST_UPDATE_STEP: $message" : "HOST_UPDATE_DIAG: $message";
