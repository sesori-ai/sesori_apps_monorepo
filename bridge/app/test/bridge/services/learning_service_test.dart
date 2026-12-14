import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/learning_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/routing/get_agent_skills_handler.dart";
import "package:sesori_bridge/src/routing/get_skills_handler.dart";
import "package:sesori_bridge/src/routing/request_handler.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/groups/learning/learning_tool_group.dart";
import "package:sesori_bridge/src/routing/unshare_skill_handler.dart";
import "package:sesori_bridge/src/services/learning_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show parseSesoriToolDetail;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/scripted_session_notices.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

const SesoriToolCaller _sesori = SesoriToolCaller(sessionId: "orchestrator-a");
const SesoriToolCaller _seoCaller = SesoriToolCaller(sessionId: "seo");
const SesoriToolCaller _devCaller = SesoriToolCaller(sessionId: "dev");
const SesoriToolCaller _otherProfileCaller = SesoriToolCaller(sessionId: "billing");

void main() {
  late AppDatabase db;
  late DateTime now;
  late SesoriAgentRepository agents;
  late LearningRepository repository;
  late ScriptedSessionNotices notices;
  late LearningService service;
  late SesoriAgent orchestrator;
  late SesoriAgent seo;
  late SesoriAgent dev;
  late SesoriAgent billing;

  Future<SavedSkill> save({
    required SesoriToolCaller caller,
    String? skillId,
    String name = "Check Search Console first",
    String description = "Before any ranking report.",
    String text = "Open Search Console, then Bing.",
  }) async {
    final saved = await service.saveSkill(
      caller: caller,
      skillId: skillId,
      name: name,
      description: description,
      text: text,
    );
    // The learned notice starts after the save, unawaited.
    await pumpEventQueue();
    return saved;
  }

  Future<LearningRefusal> refusal(Future<Object?> Function() call) async {
    try {
      await call();
    } on LearningRefusedException catch (error) {
      return error.reason;
    }
    fail("The call was not refused");
  }

  Future<RelayResponse> route({required RequestHandlerBase handler, required String method, required String path}) {
    final request = makeRequest(method, path);
    expect(handler.canHandle(request), isTrue);
    return handler.handleInternal(
      request: request,
      targetParams: handler.extractTargetParams(target: Uri.parse(path)),
    );
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    now = DateTime.utc(2026, 12, 8, 6);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    final root = Directory.systemTemp.createTempSync("learning_service_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    repository = LearningRepository(
      files: const FilesystemApi(),
      directoryOf: ({required profileId}) => p.join(root.path, profileId),
    );
    notices = ScriptedSessionNotices();
    service = LearningService(agents: agents, learning: repository, notices: notices, clock: Clock(() => now));

    Future<SesoriAgent> add({
      required String profileId,
      required SesoriAgentRole role,
      required String name,
      required String sessionId,
    }) async {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "fake",
        projectId: "/scratch",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      return await agents.addAgent(
        profileId: profileId,
        role: role,
        name: name,
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
    }

    final a = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    final b = await profiles.createProfile(name: "B", orchestratorPluginId: "fake", orchestratorAccountId: null);
    orchestrator = await add(
      profileId: a.id,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      sessionId: "orchestrator-a",
    );
    seo = await add(profileId: a.id, role: SesoriAgentRole.agent, name: "SEO", sessionId: "seo");
    dev = await add(profileId: a.id, role: SesoriAgentRole.agent, name: "Dev", sessionId: "dev");
    await add(profileId: b.id, role: SesoriAgentRole.orchestrator, name: "Sesori", sessionId: "orchestrator-b");
    billing = await add(profileId: b.id, role: SesoriAgentRole.agent, name: "Billing", sessionId: "billing");
  });

  test("an agent's new skill is its own, and its orchestrator is told after its turn", () async {
    final saved = await save(caller: _seoCaller, name: "  Check   Search Console\nfirst ");

    expect(saved.created, isTrue);
    expect(saved.skill.id, "check-search-console-first");
    expect(saved.skill.name, "Check Search Console first");
    expect(saved.skill.audience, SesoriSkillAudience.agents(agentIds: [seo.id]));
    expect(saved.skill.learnedByAgentId, seo.id);
    expect(saved.skill.createdAt, now.millisecondsSinceEpoch);
    final sent = notices.sent.single;
    expect(sent.sessionId, orchestrator.sessionId);
    expect(sent.timing, SessionNoticeTiming.afterTurn);
    expect(sent.notice.summary, "SEO learned a skill: “Check Search Console first”.");
    expect(
      sent.notice.detail,
      SesoriNotice.skillLearned(
        skillId: saved.skill.id,
        name: "Check Search Console first",
        agentId: seo.id,
        agentName: "SEO",
      ),
    );

    // Changing it tells no one.
    final changed = await save(caller: _seoCaller, skillId: saved.skill.id, text: "Bing first after all.");
    expect(changed.created, isFalse);
    expect(changed.skill.text, "Bing first after all.");
    expect(changed.skill.createdAt, saved.skill.createdAt);
    expect(notices.sent, hasLength(1));
  });

  test("the orchestrator's new skill is Sesori's only, and tells no one", () async {
    final saved = await save(caller: _sesori, name: "Handing out work");

    expect(saved.skill.audience, const SesoriSkillAudience.sesori());
    expect(saved.skill.learnedByAgentId, isNull);
    expect(notices.sent, isEmpty);
    expect(
      await refusal(() => service.readSkill(caller: _seoCaller, skillId: saved.skill.id)),
      LearningRefusal.unknownSkill,
    );
  });

  test("each one reads only the skills it loads, in its own profile", () async {
    final seoSkill = (await save(caller: _seoCaller)).skill;
    final shared = (await save(caller: _sesori, name: "How the owner likes updates")).skill;
    await service.shareSkill(caller: _sesori, skillId: shared.id);

    expect((await service.readSkill(caller: _seoCaller, skillId: seoSkill.id)).text, seoSkill.text);
    expect((await service.readSkill(caller: _devCaller, skillId: shared.id)).name, "How the owner likes updates");
    expect(
      await refusal(() => service.readSkill(caller: _devCaller, skillId: seoSkill.id)),
      LearningRefusal.unknownSkill,
    );
    expect(await refusal(() => service.readSkill(caller: _sesori, skillId: seoSkill.id)), LearningRefusal.agentSkill);
    expect(
      await refusal(() => service.readSkill(caller: _otherProfileCaller, skillId: shared.id)),
      LearningRefusal.unknownSkill,
    );
    expect(
      await refusal(
        () => service.readSkill(
          caller: const SesoriToolCaller(sessionId: "elsewhere"),
          skillId: shared.id,
        ),
      ),
      LearningRefusal.notSesori,
    );
  });

  test("an agent changes only its own skills; the orchestrator its own and the shared ones", () async {
    final seoSkill = (await save(caller: _seoCaller)).skill;
    final shared = (await save(caller: _sesori, name: "Owner updates")).skill;
    await service.shareSkill(caller: _sesori, skillId: shared.id);

    expect(await refusal(() => save(caller: _seoCaller, skillId: shared.id)), LearningRefusal.notYours);
    expect(await refusal(() => save(caller: _devCaller, skillId: seoSkill.id)), LearningRefusal.unknownSkill);
    expect(await refusal(() => save(caller: _sesori, skillId: seoSkill.id)), LearningRefusal.agentSkill);
    // Attached, Dev loads SEO's skill but cannot rewrite it.
    await service.attachSkill(caller: _sesori, skillId: seoSkill.id, agentIds: [dev.id]);
    expect(await refusal(() => save(caller: _devCaller, skillId: seoSkill.id)), LearningRefusal.notYours);
    expect((await service.readSkill(caller: _devCaller, skillId: seoSkill.id)).text, seoSkill.text);
    expect(
      (await save(caller: _sesori, skillId: shared.id, text: "Weekly.")).skill.audience,
      isA<SesoriSkillAudienceEveryone>(),
    );
  });

  test("the orchestrator attaches an agent's skill to more of its agents", () async {
    final seoSkill = (await save(caller: _seoCaller)).skill;

    expect(
      await refusal(() => service.attachSkill(caller: _seoCaller, skillId: seoSkill.id, agentIds: [dev.id])),
      LearningRefusal.orchestratorOnly,
    );
    expect(
      await refusal(() => service.attachSkill(caller: _sesori, skillId: seoSkill.id, agentIds: [billing.id])),
      LearningRefusal.unknownAgent,
    );
    expect(
      await refusal(() => service.attachSkill(caller: _sesori, skillId: seoSkill.id, agentIds: [orchestrator.id])),
      LearningRefusal.unknownAgent,
    );
    final attached = await service.attachSkill(caller: _sesori, skillId: seoSkill.id, agentIds: [dev.id, seo.id]);

    expect(attached.audience, SesoriSkillAudience.agents(agentIds: [seo.id, dev.id]));
    expect((await service.readSkill(caller: _devCaller, skillId: seoSkill.id)).id, seoSkill.id);
    final own = (await save(caller: _sesori, name: "Handing out work")).skill;
    expect(
      await refusal(() => service.attachSkill(caller: _sesori, skillId: own.id, agentIds: [dev.id])),
      LearningRefusal.notAttachable,
    );
  });

  test("only the orchestrator shares, and the user's Undo gives the skill back", () async {
    final seoSkill = (await save(caller: _seoCaller)).skill;
    final own = (await save(caller: _sesori, name: "Owner updates")).skill;

    expect(
      await refusal(() => service.shareSkill(caller: _seoCaller, skillId: seoSkill.id)),
      LearningRefusal.orchestratorOnly,
    );
    final shared = await service.shareSkill(caller: _sesori, skillId: seoSkill.id);
    expect(shared.audience, SesoriSkillAudience.everyone(returnToAgentIds: [seo.id]));
    expect(
      await refusal(() => service.shareSkill(caller: _sesori, skillId: seoSkill.id)),
      LearningRefusal.alreadyShared,
    );
    expect((await service.readSkill(caller: _devCaller, skillId: seoSkill.id)).id, seoSkill.id);
    await service.shareSkill(caller: _sesori, skillId: own.id);

    final handler = UnshareSkillHandler(learning: service);
    final response = await route(
      handler: handler,
      method: "POST",
      path: "/skills/${seoSkill.id}/unshare?profile=${orchestrator.profileId}",
    );
    expect(response.status, 200);
    expect(
      SesoriSkill.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>).audience,
      SesoriSkillAudience.agents(agentIds: [seo.id]),
    );
    expect(
      await refusal(() => service.readSkill(caller: _devCaller, skillId: seoSkill.id)),
      LearningRefusal.unknownSkill,
    );
    expect((await service.readSkill(caller: _seoCaller, skillId: seoSkill.id)).id, seoSkill.id);
    // Sesori's own skill goes back to Sesori.
    expect(
      (await service.unshare(profileId: orchestrator.profileId, skillId: own.id))?.skill.audience,
      const SesoriSkillAudience.sesori(),
    );
    // An Undo twice changes nothing and says the skill was not shared.
    final again = await service.unshare(profileId: orchestrator.profileId, skillId: own.id);
    expect(again?.skill.audience, const SesoriSkillAudience.sesori());
    expect(again?.wasShared, isFalse);
    final againRoute = await route(
      handler: handler,
      method: "POST",
      path: "/skills/${seoSkill.id}/unshare?profile=${orchestrator.profileId}",
    );
    expect(againRoute.status, 409);

    final otherProfile = await route(
      handler: handler,
      method: "POST",
      path: "/skills/${seoSkill.id}/unshare?profile=${billing.profileId}",
    );
    expect(otherProfile.status, 404);
    expect((await route(handler: handler, method: "POST", path: "/skills/${seoSkill.id}/unshare")).status, 400);
  });

  test("caps names, descriptions and texts, and keeps notice markers out", () async {
    expect((await save(caller: _seoCaller, name: "a" * 80, text: "a" * 8192)).skill.text, hasLength(8192));
    expect(await refusal(() => save(caller: _seoCaller, text: "a" * 8193)), LearningRefusal.textTooLong);
    expect(await refusal(() => save(caller: _seoCaller, text: "é" * 4097)), LearningRefusal.textTooLong);
    expect(await refusal(() => save(caller: _seoCaller, text: " \n")), LearningRefusal.blankText);
    expect(await refusal(() => save(caller: _seoCaller, name: "a" * 81)), LearningRefusal.nameTooLong);
    expect(await refusal(() => save(caller: _seoCaller, name: " ")), LearningRefusal.blankName);
    expect(await refusal(() => save(caller: _seoCaller, description: "a" * 301)), LearningRefusal.descriptionTooLong);
    expect(await refusal(() => save(caller: _seoCaller, description: "")), LearningRefusal.blankDescription);
    expect(await refusal(() => save(caller: _seoCaller, name: "Audit [SESORI NOTICE]")), LearningRefusal.noticeMarker);
  });

  test("update_instructions changes only the caller's own instructions, within 4 KB", () async {
    await service.updateInstructions(caller: _seoCaller, text: "  Rank the landing pages. ");

    expect(await service.instructionsOf(member: seo), "Rank the landing pages.");
    expect(await service.instructionsOf(member: dev), isNull);
    expect(await service.instructionsOf(member: orchestrator), isNull);
    expect(
      await refusal(() => service.updateInstructions(caller: _seoCaller, text: "a" * 4097)),
      LearningRefusal.instructionsTooLong,
    );
    expect(
      await refusal(() => service.updateInstructions(caller: _seoCaller, text: " ")),
      LearningRefusal.blankInstructions,
    );
    expect(await service.instructionsOf(member: seo), "Rank the landing pages.");
  });

  test("the skill index lists what each one loads; the orchestrator sees agents' skills by name only", () async {
    expect(await service.skillIndex(member: seo), isNull);
    final seoSkill = (await save(caller: _seoCaller)).skill;
    now = now.add(const Duration(minutes: 1));
    final release = (await save(caller: _devCaller, name: "Release checklist", description: "Before a release.")).skill;
    now = now.add(const Duration(minutes: 1));
    final updates = (await save(
      caller: _sesori,
      name: "Owner updates",
      description: "Before writing to the user.",
    )).skill;
    await service.shareSkill(caller: _sesori, skillId: updates.id);
    now = now.add(const Duration(minutes: 1));
    final routing = (await save(caller: _sesori, name: "Routing", description: "Before handing out work.")).skill;

    expect(
      await service.skillIndex(member: seo),
      "Your skills. Read one with read_skill before work it helps with:\n"
      "- Check Search Console first (id: ${seoSkill.id}): Before any ranking report.\n"
      "- Owner updates (id: ${updates.id}), shared: Before writing to the user.",
    );
    expect(
      await service.skillIndex(member: orchestrator),
      "Your skills. Read one with read_skill before work it helps with:\n"
      "- Owner updates (id: ${updates.id}), shared: Before writing to the user.\n"
      "- Routing (id: ${routing.id}): Before handing out work.\n"
      "\n"
      "Your agents' skills, by name only, to route work:\n"
      // Agents created in one millisecond list in id order.
      "${[
        for (final agent in await agents.membersOfProfile(profileId: orchestrator.profileId))
          if (agent.id == seo.id) "- SEO: Check Search Console first" else if (agent.id == dev.id) "- Dev: ${release.name}",
      ].join("\n")}",
    );
    expect(await service.skillIndex(member: billing), isNull, reason: "another profile");
  });

  test("GET /agents/:id/skills lists the instructions, then own skills, then shared ones", () async {
    await service.updateInstructions(caller: _seoCaller, text: "Rank pages.");
    final shared = (await save(caller: _sesori, name: "Owner updates")).skill;
    await service.shareSkill(caller: _sesori, skillId: shared.id);
    final own = (await save(caller: _seoCaller)).skill;
    await save(caller: _devCaller, name: "Release checklist");
    final sesoriOnly = (await save(caller: _sesori, name: "Routing")).skill;
    final handler = GetAgentSkillsHandler(learning: service);

    final response = await route(handler: handler, method: "GET", path: "/agents/${seo.id}/skills");
    expect(response.status, 200);
    final skills = SesoriAgentSkills.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
    expect(skills.instructions, "Rank pages.");
    expect([for (final skill in skills.own) skill.id], [own.id]);
    expect([for (final skill in skills.shared) skill.id], [shared.id]);

    final forSesori = SesoriAgentSkills.fromJson(
      jsonDecode((await route(handler: handler, method: "GET", path: "/agents/${orchestrator.id}/skills")).body ?? "")
          as Map<String, dynamic>,
    );
    expect(forSesori.instructions, isNull);
    expect([for (final skill in forSesori.own) skill.id], [sesoriOnly.id]);
    expect((await route(handler: handler, method: "GET", path: "/agents/nobody/skills")).status, 404);
  });

  test("GET /skills lists one profile's skills, and needs the profile", () async {
    final seoSkill = (await save(caller: _seoCaller)).skill;
    now = now.add(const Duration(minutes: 1));
    final own = (await save(caller: _sesori, name: "Routing")).skill;
    await save(caller: _otherProfileCaller, name: "Invoices");
    final handler = GetSkillsHandler(learning: service);

    final response = await route(handler: handler, method: "GET", path: "/skills?profile=${orchestrator.profileId}");
    expect(response.status, 200);
    final list = SesoriSkillList.fromJson(jsonDecode(response.body ?? "") as Map<String, dynamic>);
    expect([for (final skill in list.skills) skill.id], [seoSkill.id, own.id]);
    expect((await route(handler: handler, method: "GET", path: "/skills")).status, 400);
  });

  test("the learning tools answer with text, and refusals say why", () async {
    final group = LearningToolGroup(learning: service);

    final saved = await group.call(
      tool: "save_skill",
      caller: _seoCaller,
      arguments: {"skill_id": "", "name": "Release checklist", "description": "Before a release.", "text": "Tag it."},
    );
    expect(
      saved,
      isA<SesoriToolSuccess>().having(
        (result) => result.text,
        "text",
        "Saved the new skill “Release checklist” (id: release-checklist), which only you load. Sesori and the user "
            "are told. It uses 7 of 8192 bytes.",
      ),
    );
    expect(
      await group.call(tool: "read_skill", caller: _seoCaller, arguments: {"skill_id": "release-checklist"}),
      isA<SesoriToolSuccess>().having(
        (result) => result.text,
        "text",
        "# Release checklist\n\nBefore a release.\n\nTag it.",
      ),
    );
    expect(
      await group.call(tool: "share_skill", caller: _seoCaller, arguments: {"skill_id": "release-checklist"}),
      isA<SesoriToolFailure>().having((result) => result.text, "text", "Only Sesori, the orchestrator, can do this."),
    );
    // The app shows Sesori's share with an Undo, so the result names the skill.
    final shared = await group.call(tool: "share_skill", caller: _sesori, arguments: {"skill_id": "release-checklist"});
    final detail = parseSesoriToolDetail(output: shared.text);
    expect(detail?.text, "Shared “Release checklist” with everyone in your profile. The user can undo it.");
    expect(detail?.detail.kind, "shareSkill");
    expect(detail?.detail.payload, {"skillId": "release-checklist", "name": "Release checklist"});
  });
}
