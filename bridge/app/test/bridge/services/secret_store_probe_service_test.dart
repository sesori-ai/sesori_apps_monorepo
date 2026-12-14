import "dart:convert";

import "package:sesori_bridge/src/services/secret_store_probe_service.dart";
import "package:test/test.dart";

import "../../helpers/secret_test_support.dart";

void main() {
  late FakeOsSecretStorageApi release;
  late FakeOsSecretStorageApi unchecked;
  late SecretStoreProbeService service;

  setUp(() {
    release = FakeOsSecretStorageApi(available: true);
    unchecked = FakeOsSecretStorageApi(available: true);
    service = SecretStoreProbeService(releaseStore: release, uncheckedStore: unchecked);
  });

  test("an updated build reads the release build's value and deletes it", () async {
    expect(await service.run(step: SecretStoreProbeStep.write), isA<SecretStoreProbePassed>());
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbePassed>());
    expect(release.values, isEmpty);
  });

  test("an unavailable store fails write and read", () async {
    release.available = false;
    expect(await service.run(step: SecretStoreProbeStep.write), isA<SecretStoreProbeFailed>());
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbeFailed>());
    expect(release.values, isEmpty);
  });

  test("a missing or changed value fails read", () async {
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbeFailed>());
    release.values["probe"] = utf8.encode("other");
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbeFailed>());
  });

  for (final status in [-25308, -25293]) {
    test("refused passes when the keychain refuses with $status, without writing", () async {
      unchecked
        ..failing.add("probe")
        ..failingStatus = status;
      final result = await service.run(step: SecretStoreProbeStep.refused);
      expect(result, isA<SecretStoreProbePassed>().having((it) => it.detail, "detail", contains("$status")));
      expect(unchecked.values, isEmpty);
    });
  }

  test("refused fails when the other identifier reads the value, finds none, or fails otherwise", () async {
    unchecked.values["probe"] = utf8.encode("sesori-release-probe");
    expect(await service.run(step: SecretStoreProbeStep.refused), isA<SecretStoreProbeFailed>());
    unchecked.values.clear();
    expect(await service.run(step: SecretStoreProbeStep.refused), isA<SecretStoreProbeFailed>());
    unchecked
      ..failing.add("probe")
      ..failingStatus = -25300;
    expect(await service.run(step: SecretStoreProbeStep.refused), isA<SecretStoreProbeFailed>());
  });
}
