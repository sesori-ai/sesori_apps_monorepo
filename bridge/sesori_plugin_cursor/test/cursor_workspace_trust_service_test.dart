import "dart:async";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:cursor_plugin/cursor_plugin.dart";
import "package:path/path.dart" as p;
import "package:test/test.dart";

void main() {
  late Directory temp;
  late String project;
  late List<AcpLaunchSpec> spawned;
  late Object? spawnError;
  late List<FakeAcpProcess> processes;

  /// A fake `cursor-agent` that answers `initialize`, as Cursor does once it
  /// has written its trust marker.
  Future<AcpProcessHandle> factory(AcpLaunchSpec spec) async {
    spawned.add(spec);
    final error = spawnError;
    if (error != null) throw error;
    final process = FakeAcpProcess();
    processes.add(process);
    unawaited(() async {
      while (process.written.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      process.emit({
        "jsonrpc": "2.0",
        "id": process.written.first["id"],
        "result": {"protocolVersion": 1, "agentCapabilities": <String, dynamic>{}, "authMethods": <Object?>[]},
      });
    }());
    return process;
  }

  CursorWorkspaceTrustService service({required String? home, String binary = "/opt/cursor/cursor-agent"}) =>
      CursorWorkspaceTrustService(
        repository: CursorWorkspaceTrustRepository(
          api: CursorAcpApi(
            launchSpec: CursorBinary.launchSpec(binary: binary, cwd: "/launch", apiEndpoint: null),
            processFactory: factory,
            pluginId: CursorPlugin.pluginId,
          ),
        ),
        homeDirectory: home,
        pluginId: CursorPlugin.pluginId,
      );

  setUp(() async {
    temp = await Directory.systemTemp.createTemp("cursor-trust-");
    project = (await Directory(p.join(temp.path, "project")).create()).path;
    spawned = [];
    spawnError = null;
    processes = [];
  });

  tearDown(() async {
    for (final process in processes) {
      await process.close();
    }
    await temp.delete(recursive: true);
  });

  test("trusts the resolved project folder once per run", () async {
    final trust = service(home: temp.path);
    final resolved = await Directory(project).resolveSymbolicLinks();

    await trust.trust(directory: project);
    await trust.trust(directory: project);

    expect(spawned, hasLength(1));
    expect(spawned.single.cwd, resolved);
    expect(spawned.single.args, ["acp", "--trust"]);
  });

  test("never starts a bare binary name in the project folder", () async {
    // On Windows cmd.exe would find a repo's own cursor-agent.cmd first.
    await service(home: temp.path, binary: "cursor-agent").trust(directory: project);

    expect(spawned, isEmpty);
  });

  test("passes a folder name with shell characters only as the working directory", () async {
    // cmd.exe would run `payload.cmd` if this name reached it as an argument.
    final risky = (await Directory(p.join(temp.path, "repo&payload.cmd&")).create()).path;
    final resolved = await Directory(risky).resolveSymbolicLinks();

    await service(home: null).trust(directory: risky);

    expect(spawned.single.cwd, resolved);
    expect(spawned.single.args, ["acp", "--trust"]);
  });

  test("never trusts the root, the home folder or a folder above it", () async {
    // The home folder as given may differ from its resolved path (macOS
    // temp folders sit behind the /var symlink); both name the same folder.
    final trust = service(home: project);

    await trust.trust(directory: p.rootPrefix(temp.path));
    await trust.trust(directory: await Directory(project).resolveSymbolicLinks());
    await trust.trust(directory: temp.path);

    expect(spawned, isEmpty);
  });

  test("tries again after a failed attempt without throwing", () async {
    final trust = service(home: null);
    spawnError = const ProcessException("cursor-agent", ["acp"]);

    await trust.trust(directory: project);
    spawnError = null;
    await trust.trust(directory: project);

    expect(spawned, hasLength(2));
  });
}
