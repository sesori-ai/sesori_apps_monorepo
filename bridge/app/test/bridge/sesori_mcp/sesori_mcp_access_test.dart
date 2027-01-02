import "dart:math";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/bridge_settings.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_mcp_grant.dart";
import "package:sesori_bridge/src/repositories/models/sesori_tool_group_ids.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_mcp_grant_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/server/host/bridge_sesori_mcp_access_impl.dart";
import "package:sesori_bridge/src/services/sesori_mcp_access_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller, SesoriToolGroupId;
import "package:test/test.dart";

import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/skill_bundle_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  final url = Uri.parse("http://127.0.0.1:4100/mcp");
  const tasksOnly = {SesoriToolGroupIds.tasks};

  group("SesoriMcpGrantRepository", () {
    test("mints distinct unguessable tokens, unbound until bound", () {
      final grants = SesoriMcpGrantRepository(random: Random.secure());

      final first = grants.mint(pluginId: "codex", groups: tasksOnly);
      final second = grants.mint(pluginId: "codex", groups: tasksOnly);

      expect(first, isNot(second));
      // 32 random bytes in unpadded base64url.
      expect(first, matches(RegExp(r"^[A-Za-z0-9_-]{43}$")));
      expect(
        grants.lookup(token: first),
        isA<SesoriMcpGrantUnbound>().having((grant) => grant.pluginId, "pluginId", "codex"),
      );

      grants.bind(token: first, backendSessionId: "thread-1");

      expect(
        grants.lookup(token: first),
        isA<SesoriMcpGrantBound>()
            .having((grant) => grant.pluginId, "pluginId", "codex")
            .having((grant) => grant.backendSessionId, "backendSessionId", "thread-1")
            .having((grant) => grant.groups, "groups", tasksOnly),
      );
      expect(grants.lookup(token: second), isA<SesoriMcpGrantUnbound>());
    });

    test("refuses a token it never minted, including one from before a restart", () {
      final beforeRestart = SesoriMcpGrantRepository(random: Random.secure());
      final token = beforeRestart.mint(pluginId: "codex", groups: tasksOnly);
      final afterRestart = SesoriMcpGrantRepository(random: Random.secure());

      expect(afterRestart.lookup(token: token), isNull);
      expect(afterRestart.lookup(token: "made-up"), isNull);
      expect(() => afterRestart.bind(token: token, backendSessionId: "thread-1"), throwsStateError);
    });
  });

  group("BridgeSesoriMcpAccessImpl", () {
    test("mints a launch with this bridge's URL and a fresh token", () {
      final grants = SesoriMcpGrantRepository(random: Random.secure());
      final access = BridgeSesoriMcpAccessImpl(
        pluginId: "codex",
        url: url,
        grants: grants,
        enabledToolGroups: () => tasksOnly,
        hasSesoriProfiles: () => false,
        skillBundles: temporarySkillBundles(),
      );

      final launch = access.mint() ?? fail("a group is on, so a launch is minted");

      final SesoriMcpLaunch(:serverName, url: launchUrl, :token) = launch;
      expect(serverName, sesoriMcpServerName);
      expect(launchUrl, url.toString());
      expect(
        grants.lookup(token: token),
        isA<SesoriMcpGrantUnbound>().having((grant) => grant.groups, "groups", tasksOnly),
      );
      expect(launch.toString(), isNot(contains(token)));
      expect(launch.carriesAgentTools, isFalse);

      access.bind(launch: launch, backendSessionId: "thread-1");

      expect(grants.lookup(token: token), isA<SesoriMcpGrantBound>());
    });

    test("reports a launch connected once its harness initializes and lists the tools, until the plugin resets it", () {
      final grants = SesoriMcpGrantRepository(random: Random.secure());
      final access = BridgeSesoriMcpAccessImpl(
        pluginId: "cursor",
        url: url,
        grants: grants,
        enabledToolGroups: () => tasksOnly,
        hasSesoriProfiles: () => false,
        skillBundles: temporarySkillBundles(),
      );
      final launch = access.mint() ?? fail("a group is on, so a launch is minted");
      expect(access.connected(launch: launch), isFalse);

      grants.markInitialized(token: launch.token);
      expect(access.connected(launch: launch), isFalse);
      grants.markToolsListed(token: launch.token);
      expect(access.connected(launch: launch), isTrue);

      access.resetConnection(launch: launch);
      expect(access.connected(launch: launch), isFalse);

      grants.markInitialized(token: "made-up");
      grants.markToolsListed(token: "made-up");
      expect(grants.isConnected(token: "made-up"), isFalse);
    });

    test("mints nothing while no tool group is on and no profile exists", () {
      var enabled = <SesoriToolGroupId>{};
      final access = BridgeSesoriMcpAccessImpl(
        pluginId: "codex",
        url: url,
        grants: SesoriMcpGrantRepository(random: Random.secure()),
        enabledToolGroups: () => enabled,
        hasSesoriProfiles: () => false,
        skillBundles: temporarySkillBundles(),
      );

      expect(access.mint(), isNull);
      enabled = tasksOnly;
      expect(access.mint(), isNotNull);
    });

    test("adds the pivot groups to the toggles once a profile exists, master switch off or not", () {
      final grants = SesoriMcpGrantRepository(random: Random.secure());
      var enabled = <SesoriToolGroupId>{};
      final access = BridgeSesoriMcpAccessImpl(
        pluginId: "codex",
        url: url,
        grants: grants,
        enabledToolGroups: () => enabled,
        hasSesoriProfiles: () => true,
        skillBundles: temporarySkillBundles(),
      );

      Set<SesoriToolGroupId> mintedGroups() {
        final launch = access.mint() ?? fail("a profile exists, so a launch is minted");
        return grants.lookup(token: launch.token)?.groups ?? fail("the token was just minted");
      }

      expect(mintedGroups(), SesoriToolGroupIds.pivot);
      expect(access.mint()?.carriesAgentTools, isTrue);
      enabled = tasksOnly;
      expect(mintedGroups(), {...tasksOnly, ...SesoriToolGroupIds.pivot});
    });
  });

  group("SesoriMcpAccessService", () {
    late AppDatabase db;
    late SesoriMcpGrantRepository grants;
    late SesoriAgentRepository agents;
    late SesoriMcpAccessService service;
    late _Settings settings;

    Future<void> insertSession({required String sessionId, required String backendSessionId}) => insertTestSession(
      db: db,
      sessionId: sessionId,
      backendSessionId: backendSessionId,
      pluginId: "fake",
      projectId: "/repo",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );

    String boundToken({required Set<SesoriToolGroupId> groups, required String backendSessionId}) {
      final token = grants.mint(pluginId: "fake", groups: groups);
      grants.bind(token: token, backendSessionId: backendSessionId);
      return token;
    }

    setUp(() async {
      db = createTestDatabase();
      addTearDown(db.close);
      final plugin = FakeBridgePlugin();
      grants = SesoriMcpGrantRepository(random: Random.secure());
      agents = await loadTestSesoriAgents(database: db);
      settings = _Settings();
      service = SesoriMcpAccessService(
        grants: grants,
        sessions: singlePluginSessionRepository(
          plugin: plugin,
          sessionDao: db.sessionDao,
          projectsDao: db.projectsDao,
          unseenCalculator: const SessionUnseenCalculator(),
        ),
        agents: agents,
        settings: settings,
      );
      await insertSession(sessionId: "s1", backendSessionId: "backend-s1");
    });

    test("resolves a bound token to the Sesori session holding its backend session", () async {
      final token = boundToken(groups: tasksOnly, backendSessionId: "backend-s1");

      DateTime? unreached() => grants.unreachedSince(pluginId: "fake", backendSessionId: "backend-s1");
      expect(unreached(), isNotNull);
      expect(await service.groupsFor(token: token), tasksOnly);
      expect(unreached(), null, reason: "any request shows that the harness reached Sesori");
      expect(
        await service.resolve(token: token),
        isA<SesoriToolCaller>().having((caller) => caller.sessionId, "sessionId", "s1"),
      );
    });

    test("resolves no caller while unbound, for an unknown backend session or another plugin", () async {
      final unbound = grants.mint(pluginId: "fake", groups: tasksOnly);
      final unknownSession = boundToken(groups: tasksOnly, backendSessionId: "backend-missing");
      final otherPlugin = grants.mint(pluginId: "codex", groups: tasksOnly);
      grants.bind(token: otherPlugin, backendSessionId: "backend-s1");

      expect(await service.resolve(token: unbound), isNull);
      expect(await service.resolve(token: unknownSession), isNull);
      expect(await service.resolve(token: otherPlugin), isNull);
      expect(await service.groupsFor(token: "made-up"), isNull);
      expect(await service.resolve(token: "made-up"), isNull);
    });

    test("grants the minted groups until the caller resolves to a session", () async {
      final minted = {...tasksOnly, ...SesoriToolGroupIds.pivot};
      settings.enableOnly(groups: {});

      expect(
        await service.groupsFor(
          token: grants.mint(pluginId: "fake", groups: minted),
        ),
        minted,
      );
      expect(
        await service.groupsFor(
          token: boundToken(groups: minted, backendSessionId: "backend-missing"),
        ),
        minted,
      );
    });

    test("with the master switch off, a pivot session keeps its groups and any other session has none", () async {
      final profiles = await loadTestSesoriProfiles(database: db);
      final profile = await profiles.createProfile(
        name: "Work",
        orchestratorPluginId: "fake",
        orchestratorAccountId: null,
      );
      await insertSession(sessionId: "orchestrator", backendSessionId: "backend-orchestrator");
      await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.orchestrator,
        name: "Sesori",
        label: null,
        sessionId: "orchestrator",
        pluginId: "fake",
      );
      settings.enableOnly(groups: {});

      final pivot = boundToken(groups: SesoriToolGroupIds.pivot, backendSessionId: "backend-orchestrator");
      final other = boundToken(groups: SesoriToolGroupIds.pivot, backendSessionId: "backend-s1");

      expect(await service.groupsFor(token: pivot), SesoriToolGroupIds.pivot);
      expect(await service.groupsFor(token: other), isEmpty);
    });

    test("a pivot session never gets tasks or pages; any other session keeps only the groups still on", () async {
      final profiles = await loadTestSesoriProfiles(database: db);
      final profile = await profiles.createProfile(
        name: "Work",
        orchestratorPluginId: "fake",
        orchestratorAccountId: null,
      );
      await insertSession(sessionId: "orchestrator", backendSessionId: "backend-orchestrator");
      await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.orchestrator,
        name: "Sesori",
        label: null,
        sessionId: "orchestrator",
        pluginId: "fake",
      );
      final minted = SesoriToolGroupIds.all.toSet();
      settings.enableOnly(groups: tasksOnly);

      expect(
        await service.groupsFor(
          token: boundToken(groups: minted, backendSessionId: "backend-orchestrator"),
        ),
        SesoriToolGroupIds.pivot,
      );
      expect(
        await service.groupsFor(
          token: boundToken(groups: minted, backendSessionId: "backend-s1"),
        ),
        tasksOnly,
      );
    });
  });
}

/// Bridge settings with only some tool groups on; none turns the `agent-tools`
/// master switch off.
class _Settings() implements BridgeSettingsRepository {
  @override
  BridgeSettings currentSettings = const BridgeSettings();

  void enableOnly({required Set<SesoriToolGroupId> groups}) {
    currentSettings = BridgeSettings(
      agentTools: groups.isNotEmpty,
      agentToolGroups: BridgeAgentToolGroupSettings(
        disabledIds: {
          for (final id in SesoriToolGroupIds.all)
            if (!groups.contains(id)) id.value,
        },
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
