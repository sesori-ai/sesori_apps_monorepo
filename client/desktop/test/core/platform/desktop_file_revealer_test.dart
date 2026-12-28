import "dart:io";

import "package:dbus/dbus.dart";
import "package:flutter/foundation.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:path/path.dart" as path;
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/platform/desktop_file_revealer.dart";

class const _Locality({@override required final String? localBridgeId}) implements ActiveBridgeLocality {
  @override
  Stream<String?> get localBridgeIdStream => Stream.value(localBridgeId);

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == localBridgeId;
}

/// A file manager on the session bus that records what it was asked to show.
class _FileManager() extends DBusObject {
  this : super(DBusObjectPath("/org/freedesktop/FileManager1"));

  final List<String> shown = [];

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    if (methodCall.interface != "org.freedesktop.FileManager1" || methodCall.name != "ShowItems") {
      return DBusMethodErrorResponse.unknownMethod();
    }
    shown.addAll(methodCall.values.first.asStringArray());
    return DBusMethodSuccessResponse();
  }
}

void main() {
  late MockConnectionService connection;
  late Directory directory;
  late List<({String executable, List<String> arguments})> ran;
  late int exitCode;

  setUp(() async {
    connection = MockConnectionService();
    when(() => connection.activeConfig).thenReturn(
      const ServerConnectionConfig(relayUrl: "relay", authToken: null, bridgeId: "br_here"),
    );
    directory = await Directory.systemTemp.createTemp("reveal");
    ran = [];
    exitCode = 0;
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await directory.delete(recursive: true);
  });

  DesktopFileRevealer revealer({
    String? localBridgeId = "br_here",
    DBusClient Function()? connectToSessionBus,
  }) => DesktopFileRevealer.forTesting(
    connectionService: connection,
    locality: _Locality(localBridgeId: localBridgeId),
    runProcess: ({required executable, required arguments}) async {
      ran.add((executable: executable, arguments: arguments));
      return exitCode;
    },
    connectToSessionBus: connectToSessionBus ?? () => throw StateError("must not reach the bus"),
  );

  Future<String> file({required String name}) async {
    final file = File(path.join(directory.path, name));
    await file.writeAsString("x");
    return file.path;
  }

  test("offers files only of a bridge on this computer", () {
    expect(revealer().canReveal, isTrue);
    expect(revealer(localBridgeId: "br_elsewhere").canReveal, isFalse);
    when(() => connection.activeConfig).thenReturn(null);
    expect(revealer().canReveal, isFalse);
  });

  test("Finder gets a hostile name as one argument, after -R", () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final target = await file(name: r"a b; $(touch x) 'q'.pdf");

    expect(await revealer().reveal(path: target), FileRevealOutcome.shown);
    expect(ran.single.executable, "/usr/bin/open");
    expect(ran.single.arguments, ["-R", target]);

    exitCode = 1;
    expect(await revealer().reveal(path: target), FileRevealOutcome.failed);
  });

  test("a file that is gone runs nothing", () async {
    for (final platform in [TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        await revealer().reveal(path: path.join(directory.path, "gone.pdf")),
        FileRevealOutcome.missing,
      );
    }
    expect(ran, isEmpty);
  });

  test("File Explorer selects the file, whatever its exit code", () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    exitCode = 1;
    final target = await file(name: "my cv, new.pdf");

    expect(await revealer().reveal(path: target), FileRevealOutcome.shown);
    expect(ran.single.executable, endsWith(r"\explorer.exe"));
    expect(ran.single.arguments, ["/select,", path.windows.normalize(target)]);
  });

  test("File Explorer never gets a path it would split at a comma", () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final target = await file(name: "a,b.pdf");

    expect(await revealer().reveal(path: target), FileRevealOutcome.failed);
    expect(ran, isEmpty);
  });

  group("on Linux", () {
    late DBusServer server;
    late DBusAddress address;

    setUp(() async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      server = DBusServer();
      address = await server.listenAddress(DBusAddress.unix(dir: directory));
    });

    tearDown(() => server.close());

    test("the file manager is asked over the session bus", () async {
      final manager = _FileManager();
      final owner = DBusClient(address);
      addTearDown(owner.close);
      await owner.requestName("org.freedesktop.FileManager1");
      await owner.registerObject(manager);
      final target = await file(name: "my cv #1.pdf");

      expect(
        await revealer(connectToSessionBus: () => DBusClient(address)).reveal(path: target),
        FileRevealOutcome.shown,
      );
      expect(manager.shown, [Uri.file(target).toString()]);
      expect(ran, isEmpty);
    });

    test("a desktop without a file manager on the bus fails", () async {
      final target = await file(name: "cv.pdf");

      expect(
        await revealer(connectToSessionBus: () => DBusClient(address)).reveal(path: target),
        FileRevealOutcome.failed,
      );
    });
  }, skip: Platform.isLinux ? false : "package:dbus connects only on Linux");
}
