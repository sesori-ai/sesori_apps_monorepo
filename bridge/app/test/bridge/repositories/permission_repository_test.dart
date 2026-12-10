import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/permission_repository.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show PermissionReply;
import "package:test/test.dart";

import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

// #879: a reply names the session the request was listed under; the harness
// needs the session that asked it.
void main() {
  late AppDatabase db;
  late _PermissionPlugin plugin;
  late PermissionRepository repository;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    await recordSessionBinding(
      database: db,
      sessionId: "root",
      backendSessionId: "root-native",
      pluginId: "fake",
      projectId: "/fixture",
      parentSessionId: null,
    );
    plugin = _PermissionPlugin();
    repository = singlePluginPermissionRepository(plugin: plugin, sessionDao: db.sessionDao);
  });

  Future<void> bindChild() => recordSessionBinding(
    database: db,
    sessionId: "child",
    backendSessionId: "child-native",
    pluginId: "fake",
    projectId: "/fixture",
    parentSessionId: "root",
  );

  PluginPendingPermission permission({required String sessionID}) => PluginPendingPermission(
    id: "request",
    sessionID: sessionID,
    displaySessionId: "root-native",
    tool: "bash",
    description: "make build",
    allowAlways: false,
  );

  Future<void> reply({required String sessionId}) =>
      repository.replyToPermission(requestId: "request", sessionId: sessionId, reply: PermissionReply.once);

  test("an unbound child's request listed under its root is answered on the child", () async {
    plugin.pendingPermissionsResult = [permission(sessionID: "unbound-native")];

    final listed = (await repository.getPendingPermissions(sessionId: "root")).single;
    expect(listed.sessionID, "root");
    await reply(sessionId: listed.sessionID);

    expect(plugin.lastReplyToPermissionSessionId, "unbound-native");
  });

  test("a child bound after its request was listed under the root is answered on the child", () async {
    plugin.pendingPermissionsResult = [permission(sessionID: "child-native")];
    await bindChild();

    await reply(sessionId: "root");

    expect(plugin.lastReplyToPermissionSessionId, "child-native");
  });

  test("a bound child's request missing from its pending list is answered on the named session", () async {
    await bindChild();

    await reply(sessionId: "child");

    expect(plugin.lastReplyToPermissionSessionId, "child-native");
  });

  test("an archived child's request is not answered through its root", () async {
    plugin.pendingPermissionsResult = [permission(sessionID: "child-native")];
    await bindChild();
    await db.sessionDao.setArchived(sessionId: "child", archivedAt: 2, updatedAt: 2, projectionUpdatedAt: 2);

    await expectLater(reply(sessionId: "root"), throwsA(isA<PluginOperationException>()));
    expect(plugin.lastReplyToPermissionSessionId, isNull);
  });

  test("a failed pending read falls back to the named session on a plugin that is not bridge-derived", () async {
    plugin.failPendingRead = true;

    await reply(sessionId: "root");

    expect(plugin.lastReplyToPermissionSessionId, "root-native");
  });
}

class _PermissionPlugin() extends FakeBridgePlugin {
  bool failPendingRead = false;

  @override
  Future<List<PluginPendingPermission>> getPendingPermissions({required String sessionId}) async {
    if (failPendingRead) throw StateError("backend unreachable");
    return await super.getPendingPermissions(sessionId: sessionId);
  }
}
