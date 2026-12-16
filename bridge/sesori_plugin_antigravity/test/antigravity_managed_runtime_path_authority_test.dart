import "package:antigravity_plugin/src/services/antigravity_managed_runtime_path_authority.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  const authority = AntigravityManagedRuntimePathAuthority();

  test("never lets PATH block a managed install", () async {
    expect(
      await authority.isPathAbsent(environment: const {"PATH": "/usr/bin"}, abortSignal: StartAbortSignal.never),
      isTrue,
    );
  });

  test("honours an aborted start", () async {
    await expectLater(
      authority.isPathAbsent(environment: const {}, abortSignal: (StartAbortController()..abort()).signal),
      throwsA(isA<PluginStartAbortedException>()),
    );
  });
}
