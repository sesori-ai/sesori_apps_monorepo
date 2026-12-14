import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:test/test.dart";

void main() {
  test("the release probe's keychain must be an absolute path that isn't a login keychain", () {
    for (final path in [
      "build.keychain-db",
      "login.keychain-db",
      "/Users/someone/Library/Keychains/login.keychain-db",
      "/Users/someone/Library/Keychains/login.keychain",
    ]) {
      expect(() => ReleaseProbeKeychainApi(keychainPath: path), throwsFormatException, reason: path);
      expect(
        () => OsSecretStorageApi.macosKeychainFile(keychainPath: path, scope: "a", releaseCheck: false),
        throwsFormatException,
        reason: path,
      );
    }
    expect(ReleaseProbeKeychainApi(keychainPath: "/tmp/probe/build.keychain-db"), isA<ReleaseProbeKeychainApi>());
  });
}
