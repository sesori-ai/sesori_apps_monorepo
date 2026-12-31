import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v65 to v66 keeps the agents and adds servers that go with their profile", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(65);
    schema.rawDatabase
      ..execute(
        "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES ('profile-1', 'Work', 'codex', 100)",
      )
      ..execute(
        "INSERT INTO sesori_agents (id, profile_id, kind, name, session_id, plugin_id, created_at) "
        "VALUES ('agent-1', 'profile-1', 'agent', 'Ana', 'session-1', 'codex', 200)",
      );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 66, options: const ValidationOptions(validateDropped: true));

    final agent = await database.customSelect("SELECT id, profile_id FROM sesori_agents").getSingle();
    expect(agent.data, {"id": "agent-1", "profile_id": "profile-1"});
    await database.customStatement(
      "INSERT INTO added_mcp_servers (id, profile_id, name, kind, address, sign_in_kind, all_agents, state, created_at) "
      "VALUES ('mcp-1', 'profile-1', 'Posts', 'web', 'https://a.example', 'none', 0, 'ready', 300)",
    );
    await database.customStatement(
      "INSERT INTO added_mcp_server_agents (server_id, agent_id) VALUES ('mcp-1', 'agent-1')",
    );
    await database.customStatement("DELETE FROM sesori_profiles");
    for (final table in ["added_mcp_servers", "added_mcp_server_agents", "added_mcp_tool_settings"]) {
      expect(await database.customSelect("SELECT * FROM $table").get(), isEmpty);
    }
  });

  test("v66 to v67 keeps the servers, without a purpose", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(66);
    schema.rawDatabase
      ..execute(
        "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) "
        "VALUES ('profile-1', 'Default', 'codex', 100)",
      )
      ..execute(
        "INSERT INTO added_mcp_servers "
        "(id, profile_id, name, kind, address, sign_in_kind, all_agents, state, created_at) "
        "VALUES ('mcp-1', 'profile-1', 'Posts', 'web', 'https://a.example', 'none', 1, 'ready', 300)",
      );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 67, options: const ValidationOptions(validateDropped: true));

    final server = await database.customSelect("SELECT name, purpose FROM added_mcp_servers").getSingle();
    expect(server.data, {"name": "Posts", "purpose": null});
  });

  test("v69 to v70 keeps the servers, and a sign-in goes with its server", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(69);
    schema.rawDatabase
      ..execute(
        "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) "
        "VALUES ('profile-1', 'Default', 'codex', 100)",
      )
      ..execute(
        "INSERT INTO added_mcp_servers "
        "(id, profile_id, name, kind, address, sign_in_kind, key_header, key_id, all_agents, state, created_at) "
        "VALUES ('mcp-1', 'profile-1', 'Posts', 'web', 'https://a.example', 'keyHeader', 'x-key', 'key-1', 1, "
        "'ready', 300)",
      );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 70, options: const ValidationOptions(validateDropped: true));

    final server = await database.customSelect("SELECT name, key_id FROM added_mcp_servers").getSingle();
    expect(server.data, {"name": "Posts", "key_id": "key-1"});
    await database.customStatement(
      "INSERT INTO added_mcp_sign_ins (server_id, id, token_address, client_id, auth_method, resource, access_token_id) "
      "VALUES ('mcp-1', 'sign-in-1', 'https://b.example/token', 'client', 'none', 'https://a.example', 'key-2')",
    );
    await database.customStatement("DELETE FROM added_mcp_servers");
    expect(await database.customSelect("SELECT * FROM added_mcp_sign_ins").get(), isEmpty);
  });
}
