import "dart:convert";
import "dart:typed_data";

import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/secret_store_probe_repository.dart";
import "package:sesori_bridge/src/services/secret_store_probe_service.dart";
import "package:test/test.dart";

/// One probe item; [uncheckedStatus] makes the unchecked read fail with it.
class FakeReleaseProbeKeychainApi() implements ReleaseProbeKeychainApi {
  bool available = true;
  Uint8List? value;
  int? uncheckedStatus;
  int writes = 0;

  @override
  Future<OsSecretStorageCheck> check() async =>
      available ? const OsSecretStorageAvailable() : const OsSecretStorageUnavailable(reason: "fake", isLocked: false);

  @override
  Future<void> write({required Uint8List value}) async {
    writes++;
    this.value = value;
  }

  @override
  Future<Uint8List?> read() async => value;

  @override
  Future<void> delete() async => value = null;

  @override
  Future<Uint8List?> readUnchecked() async {
    if (uncheckedStatus case final status?) throw OsSecretStorageException(status: status);
    return value;
  }
}

void main() {
  late FakeReleaseProbeKeychainApi api;
  late SecretStoreProbeService service;

  setUp(() {
    api = FakeReleaseProbeKeychainApi();
    service = SecretStoreProbeService(repository: SecretStoreProbeRepository(api: api));
  });

  test("an updated build reads the release build's value and deletes it", () async {
    expect(await service.run(step: SecretStoreProbeStep.write), isA<SecretStoreProbePassed>());
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbePassed>());
    expect(api.value, isNull);
  });

  test("an unavailable store fails write and read", () async {
    api.available = false;
    expect(await service.run(step: SecretStoreProbeStep.write), isA<SecretStoreProbeFailed>());
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbeFailed>());
    expect(api.writes, 0);
  });

  test("a missing or changed value fails read", () async {
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbeFailed>());
    api.value = utf8.encode("other");
    expect(await service.run(step: SecretStoreProbeStep.read), isA<SecretStoreProbeFailed>());
  });

  for (final status in [-25308, -25293]) {
    test("refused passes when the keychain refuses with $status, without writing", () async {
      api.uncheckedStatus = status;
      final result = await service.run(step: SecretStoreProbeStep.refused);
      expect(result, isA<SecretStoreProbePassed>().having((it) => it.detail, "detail", contains("$status")));
      expect(api.writes, 0);
    });
  }

  test("refused fails when the other identifier reads the value, finds none, or fails otherwise", () async {
    api.value = utf8.encode("sesori-release-probe");
    expect(await service.run(step: SecretStoreProbeStep.refused), isA<SecretStoreProbeFailed>());
    api.value = null;
    expect(await service.run(step: SecretStoreProbeStep.refused), isA<SecretStoreProbeFailed>());
    api.uncheckedStatus = -25300;
    expect(await service.run(step: SecretStoreProbeStep.refused), isA<SecretStoreProbeFailed>());
  });
}
