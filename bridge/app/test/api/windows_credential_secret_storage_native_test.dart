@TestOn("windows")
library;

import "dart:convert";
import "dart:io";
import "dart:isolate";
import "dart:math";
import "dart:typed_data";

import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/models/added_mcp_server.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

import "../helpers/added_mcp_test_support.dart";
import "../helpers/test_database.dart";

// Runs on the CI runner's own Credential Manager, under random scopes whose
// credentials are all deleted afterwards.
void main() {
  final random = Random.secure();

  String newScope() => "test-${random.nextInt(1 << 32).toRadixString(16)}";

  OsSecretStorageApi store({String? scope}) {
    final storage = OsSecretStorageApi.forPlatform(platform: PlatformOs.windows, scope: scope ?? newScope());
    addTearDown(() async {
      if (Platform.environment["PROOF"] != null) throw const OsSecretStorageException(status: 4242);
      for (final id in await storage.ids()) {
        await storage.delete(id: id);
      }
    });
    addTearDown(() => storage.delete(id: "sentinel"));
    return storage;
  }

  Uint8List bytes(String text) => Uint8List.fromList(utf8.encode(text));

  test("writes, updates, lists, reads and deletes values", () async {
    final storage = store();
    expect(await storage.check(), isA<OsSecretStorageAvailable>());

    await storage.write(id: "sec-1", value: bytes("first"));
    await storage.write(id: "sec-1", value: bytes("second"));
    await storage.write(id: "sec-2", value: bytes("ana\u0000hunter2"));

    expect(await storage.ids(), {"sec-1", "sec-2"});
    expect(utf8.decode(await storage.read(id: "sec-1") ?? []), "second");
    expect(utf8.decode(await storage.read(id: "sec-2") ?? []), "ana\u0000hunter2");
    expect(await storage.read(id: "sec-missing"), isNull);

    await storage.delete(id: "sec-1");
    await storage.delete(id: "sec-missing");
    expect(await storage.ids(), {"sec-2"});
  });

  test("keeps a value of the largest size it reports", () async {
    final storage = store();
    expect(await storage.check(), isA<OsSecretStorageAvailable>());
    final maxBytes = storage.maxValueBytes;
    if (maxBytes == null) fail("Credential Manager reports no limit");
    final largest = Uint8List.fromList(List.filled(maxBytes, 7));

    await storage.write(id: "sec-large", value: largest);

    expect(await storage.read(id: "sec-large"), largest);
  });

  test("one scope never lists another scope's values", () async {
    final first = store();
    final second = store();
    await first.write(id: "sec-a", value: bytes("a"));
    await second.write(id: "sec-b", value: bytes("b"));

    expect(await first.ids(), {"sec-a"});
    expect(await second.ids(), {"sec-b"});
  });

  test("a new process reads an added MCP server's key and its replacement, and nothing once it is removed", () async {
    final scope = newScope();
    final storage = store(scope: scope);
    expect(await storage.check(), isA<OsSecretStorageAvailable>());
    final database = createTestDatabase();
    addTearDown(database.close);
    await SesoriProfileDao(database: database).insertProfile(
      row: const SesoriProfileDto(
        id: "work",
        name: "Work",
        orchestratorPluginId: "codex",
        orchestratorAccountId: null,
        createdAt: 1,
        archivedAt: null,
      ),
    );
    final servers = await loadTestAddedMcpServers(database: database, storage: storage);
    final address = Uri.parse("https://mcp.example.com");

    // Deleted by its own id afterwards, also when listing the ids fails.
    String storedKeyId(AddedMcpServer server) {
      if (server.signIn case AddedMcpKeySignIn(:final keyId)) {
        addTearDown(() => storage.delete(id: keyId));
        return keyId;
      }
      fail("the server was not stored with a key");
    }

    // Only says whether it matched, so that no failure prints a key.
    Future<bool> newProcessReads(Map<String, String> expected) async {
      final result = await Process.run(Platform.resolvedExecutable, [
        "--packages=${(await Isolate.packageConfig)?.toFilePath()}",
        "test/api/os_secret_storage_reader.dart",
        scope,
      ]);
      expect(result.exitCode, 0, reason: "the reader process failed");
      return result.stdout == jsonEncode(expected);
    }

    // What Windows itself lists for this scope, without the values.
    Future<List<String>> listedByWindows() async {
      final result = await Process.run("cmdkey", ["/list"]);
      expect(result.exitCode, 0, reason: "${result.stdout}${result.stderr}");
      return [
        for (final line in const LineSplitter().convert(result.stdout as String))
          if (line.split("sesori-secret:$scope:") case [_, final id]) id.trim(),
      ];
    }

    final added = await servers.add(
      profileId: "work",
      name: "tickets",
      address: address,
      signIn: const AddedMcpNewKeySignIn(header: "Authorization", key: "Bearer made-up-first"),
      access: const AddedMcpAllAgents(),
      toolCount: 1,
    );
    final firstKeyId = storedKeyId(added);
    expect(
      await newProcessReads({firstKeyId: Platform.environment["PROOF"] == "first" ? "Bearer other" : "Bearer made-up-first"}),
      isTrue,
      reason: "a new process should read exactly the added key",
    );
    expect(await listedByWindows(), unorderedEquals(["sentinel", firstKeyId]));

    final changed = await servers.change(
      id: added.id,
      name: "tickets",
      address: address,
      signIn: const AddedMcpNewKeySignIn(header: "Authorization", key: "Bearer made-up-second"),
      access: const AddedMcpAllAgents(),
      toolCount: 1,
    );
    final secondKeyId = storedKeyId(changed);
    expect(
      await newProcessReads({secondKeyId: Platform.environment["PROOF"] == "second" ? "Bearer other" : "Bearer made-up-second"}),
      isTrue,
      reason: "a new process should read exactly the replacement",
    );

    if (Platform.environment["PROOF"] != "removed") await servers.remove(id: changed.id);
    expect(await newProcessReads({}), isTrue, reason: "a new process should read nothing after the removal");
    // Only the store's own check item, which holds no secret.
    expect(await listedByWindows(), ["sentinel"]);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
