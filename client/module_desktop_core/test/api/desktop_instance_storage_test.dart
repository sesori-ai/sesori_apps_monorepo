import "dart:io";

import "package:path/path.dart" as path;
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

void main() {
  late Directory root;
  late DesktopInstanceStorage storage;

  setUp(() {
    root = Directory.systemTemp.createTempSync("sesori_desktop_state_");
    storage = DesktopInstanceStorage(
      applicationSupportDirectory: _FixedApplicationSupportDirectory(directory: root),
    );
  });

  tearDown(() {
    if (root.existsSync()) {
      root.deleteSync(recursive: true);
    }
  });

  test("missing state is distinct from an explicit desired Off", () async {
    expect(await storage.readBridgeDesiredState(), isNull);
    await storage.writeBridgeDesiredState(state: BridgeProcessDesiredState.off);
    expect(await storage.readBridgeDesiredState(), BridgeProcessDesiredState.off);
  });

  test("persists desired On under desktop-owned application data", () async {
    await storage.writeBridgeDesiredState(state: BridgeProcessDesiredState.on);

    expect(await storage.readBridgeDesiredState(), BridgeProcessDesiredState.on);
    expect(
      File(path.join(root.path, "desktop-instance", "bridge-desired-state")).readAsStringSync(),
      "on",
    );
  });

  test("invalid persisted state safely defaults to Off", () async {
    final File file = File(path.join(root.path, "desktop-instance", "bridge-desired-state"));
    file.createSync(recursive: true);
    file.writeAsStringSync("not-a-state");

    expect(await storage.readBridgeDesiredState(), BridgeProcessDesiredState.off);
  });

  test("missing sidebar layout uses defaults", () async {
    expect(await storage.readSidebarLayout(), const DesktopSidebarLayout());
  });

  test("sidebar layout round-trips as a typed JSON file", () async {
    const layout = DesktopSidebarLayout(width: 315, collapsed: true);
    await storage.writeSidebarLayout(layout: layout);
    expect(await storage.readSidebarLayout(), layout);
    // A key this build does not know is left alone.
    expect(
      DesktopSidebarLayout.fromJson(const {"width": 315, "unknown": true}),
      const DesktopSidebarLayout(width: 315),
    );
    expect(File(path.join(root.path, "desktop-instance", "sidebar-layout")).existsSync(), isTrue);
  });

  test("malformed sidebar JSON surfaces to the cubit's fallback", () async {
    final file = File(path.join(root.path, "desktop-instance", "sidebar-layout"));
    file.createSync(recursive: true);
    file.writeAsStringSync("not-json");
    await expectLater(storage.readSidebarLayout(), throwsFormatException);
  });

  test("side panel layout round-trips and an unknown tab opens Questions", () async {
    expect(await storage.readSidePanelLayout(), const DesktopSidePanelLayout());
    const layout = DesktopSidePanelLayout(width: 410, hidden: true, tab: DesktopSidePanelTab.agents);
    await storage.writeSidePanelLayout(layout: layout);
    expect(await storage.readSidePanelLayout(), layout);
    expect(File(path.join(root.path, "desktop-instance", "side-panel-layout")).existsSync(), isTrue);
    expect(
      DesktopSidePanelLayout.fromJson(const {"width": 410, "tab": "later"}),
      const DesktopSidePanelLayout(width: 410),
    );
  });

  test("missing window bounds have no restored value", () async {
    expect(await storage.readWindowBounds(), isNull);
  });

  test("persists typed window bounds under desktop-owned application data", () async {
    const bounds = WindowBounds(left: -120, top: 42, width: 1080, height: 760);

    await storage.writeWindowBounds(bounds: bounds);

    expect(await storage.readWindowBounds(), bounds);
    expect(
      File(path.join(root.path, "desktop-instance", "window-bounds")).readAsStringSync(),
      "-120.0\n42.0\n1080.0\n760.0",
    );
  });

  test("malformed window bounds are ignored", () async {
    final File file = File(path.join(root.path, "desktop-instance", "window-bounds"));
    file.createSync(recursive: true);
    file.writeAsStringSync("12\ninvalid\n720");

    expect(await storage.readWindowBounds(), isNull);
  });

  test("attention notifications default to enabled", () async {
    expect(await storage.readAttentionPreference(), DesktopAttentionPreference.enabled);
  });

  test("persists the desktop attention-notification preference", () async {
    await storage.writeAttentionPreference(preference: DesktopAttentionPreference.disabled);

    expect(await storage.readAttentionPreference(), DesktopAttentionPreference.disabled);
    expect(
      File(path.join(root.path, "desktop-instance", "attention-notifications")).readAsStringSync(),
      "disabled",
    );
  });

  test("invalid attention preferences safely default to enabled", () async {
    final File file = File(path.join(root.path, "desktop-instance", "attention-notifications"));
    file.createSync(recursive: true);
    file.writeAsStringSync("not-a-preference");

    expect(await storage.readAttentionPreference(), DesktopAttentionPreference.enabled);
  });

  test("automatic updates default to enabled and persist when turned off", () async {
    expect(await storage.readAutomaticUpdates(), DesktopAutomaticUpdates.enabled);

    await storage.writeAutomaticUpdates(preference: DesktopAutomaticUpdates.disabled);

    expect(await storage.readAutomaticUpdates(), DesktopAutomaticUpdates.disabled);
    expect(File(path.join(root.path, "desktop-instance", "automatic-updates")).readAsStringSync(), "disabled");
  });

  test("the text size defaults to standard and round-trips by name", () async {
    expect(await storage.readTextSize(), DesktopTextSize.standard);

    await storage.writeTextSize(size: DesktopTextSize.larger);

    expect(await storage.readTextSize(), DesktopTextSize.larger);
    expect(File(path.join(root.path, "desktop-instance", "text-size")).readAsStringSync(), "larger");
  });

  test("an unknown or unreadable text size falls back to standard", () async {
    final file = File(path.join(root.path, "desktop-instance", "text-size"));
    file.createSync(recursive: true);
    file.writeAsStringSync("enormous");
    expect(await storage.readTextSize(), DesktopTextSize.standard);

    final unreadable = DesktopInstanceStorage(applicationSupportDirectory: _FailingApplicationSupportDirectory());
    expect(await unreadable.readTextSize(), DesktopTextSize.standard);
  });
}

class _FailingApplicationSupportDirectory() implements DesktopApplicationSupportDirectory {
  @override
  Future<Directory> resolve() async => throw const FileSystemException("unavailable");
}

class _FixedApplicationSupportDirectory({required final Directory directory})
    implements DesktopApplicationSupportDirectory {
  @override
  Future<Directory> resolve() async => directory;
}
