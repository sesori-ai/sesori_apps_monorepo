import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;

/// Prints everything the Windows secret store keeps for the scope in
/// [arguments] as JSON, value by id, for a test that needs a process which
/// stored none of it.
Future<void> main(List<String> arguments) async {
  final storage = OsSecretStorageApi.forPlatform(platform: PlatformOs.windows, scope: arguments.single);
  final proof = Platform.environment["PROOF"];
  if (proof == "garbage" || proof == "crash") {
    final id = (await storage.ids()).first;
    final value = utf8.decode(await storage.read(id: id) ?? []);
    if (proof == "crash") throw FormatException("proof", value);
    stdout.write("{no json $value");
    return;
  }
  stdout.write(
    jsonEncode({
      for (final id in await storage.ids()) id: utf8.decode(await storage.read(id: id) ?? []),
    }),
  );
}
