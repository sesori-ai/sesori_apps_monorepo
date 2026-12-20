import "package:flutter_test/flutter_test.dart";

import "../../integration_test/host_update_sim_output.dart";

void main() {
  test("before the dev account is verified, a line is a diagnostic, never a screenshot cue", () {
    final line = hostUpdateSimLine(message: "timed out waiting for home", accountVerified: false);

    expect(line, "HOST_UPDATE_DIAG: timed out waiting for home");
    expect(line, isNot(contains("HOST_UPDATE_STEP")));
  });

  test("after the dev account is verified, a line cues a screenshot", () {
    expect(hostUpdateSimLine(message: "row", accountVerified: true), "HOST_UPDATE_STEP: row");
  });
}
