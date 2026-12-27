import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  for (final (version, steps) in [
    ("15.6", FullDiskAccessSteps.turnOnInList),
    ("26.4", FullDiskAccessSteps.turnOnInList),
    ("27.0", FullDiskAccessSteps.turnOnInList),
    ("27.0.1", FullDiskAccessSteps.turnOnInList),
    ("27.1", FullDiskAccessSteps.turnOnInList),
    ("27.2.1", FullDiskAccessSteps.turnOnInList),
    ("27.3", FullDiskAccessSteps.addByHand),
    ("27.3.1", FullDiskAccessSteps.addByHand),
    ("27.10", FullDiskAccessSteps.addByHand),
    ("28.0", FullDiskAccessSteps.addByHand),
  ]) {
    test("macOS $version is ${steps.name}", () {
      expect(
        FullDiskAccessSteps.forMacOSVersion(operatingSystemVersion: "Version $version (Build 26C91)"),
        steps,
      );
    });
  }

  for (final version in ["", "garbage", "Build 28A91"]) {
    test('unreadable "$version" is turnOnInList', () {
      expect(
        FullDiskAccessSteps.forMacOSVersion(operatingSystemVersion: version),
        FullDiskAccessSteps.turnOnInList,
      );
    });
  }
}
