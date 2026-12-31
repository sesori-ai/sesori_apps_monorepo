import "dart:async";

import "package:claude_plugin/claude_plugin.dart" show ClaudePluginDescriptor;
import "package:clock/clock.dart";
import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/agent_outage_listener.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_send_outcome.dart";
import "package:sesori_bridge/src/repositories/agent_outage_repository.dart";
import "package:sesori_bridge/src/repositories/models/agent_outage.dart";
import "package:sesori_bridge/src/repositories/models/harness_start_blocker.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/agent_outage_service.dart";
import "package:sesori_bridge/src/services/agent_outage_text_builder.dart";
import "package:sesori_bridge/src/services/harness_account_service.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_view_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show BridgeSseSessionError, BridgeSseSessionIdle, BridgeSseSessionSignInFailed;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/kept_notice_test_support.dart";
import "../helpers/scripted_session_notices.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/test_database.dart";

/// A Tuesday evening on this computer's clock.
final _now = DateTime(2026, 12, 29, 18);
final _today = DateTime(2026, 12, 29, 20, 20);

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late SesoriAgent seo;
  late SesoriAgent docs;
  late _Sessions sessions;
  late _Views views;
  late ScriptedSessionNotices notices;
  late _Push push;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await loadTestSesoriProfiles(database: db);
    // Agents are listed by when they were created.
    var created = _now;
    agents = await withClock(
      Clock(() => created = created.add(const Duration(seconds: 1))),
      () => loadTestSesoriAgents(database: db),
    );
    final profile = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    Future<void> addSession({required String id, required String pluginId}) => insertTestSession(
      db: db,
      sessionId: id,
      backendSessionId: "backend-$id",
      pluginId: pluginId,
      projectId: "/scratch",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    Future<SesoriAgent> add({required String name, required SesoriAgentRole role}) async {
      await addSession(id: name, pluginId: "fake");
      return await agents.addAgent(
        profileId: profile.id,
        role: role,
        name: name,
        label: null,
        sessionId: name,
        pluginId: "fake",
      );
    }

    await add(name: "Sesori", role: SesoriAgentRole.orchestrator);
    seo = await add(name: "SEO", role: SesoriAgentRole.agent);
    docs = await add(name: "Docs", role: SesoriAgentRole.agent);
    // Where a harness move takes SEO.
    await addSession(id: "SEO 2", pluginId: "other");
    sessions = _Sessions();
    views = _Views();
    push = _Push();
  });

  _Bridge startBridge() =>
      _Bridge(db: db, agents: agents, sessions: sessions, views: views, notices: notices, push: push)..listener.start();

  void run(void Function(FakeAsync async, _Bridge bridge) body) => fakeAsync((async) {
    // In the fake zone, where its lane's futures complete.
    notices = ScriptedSessionNotices();
    body(async, startBridge());
  }, initialTime: _now);

  /// The first line of each notice, without its full stop.
  List<String> told() => [
    for (final sent in notices.sent) sent.notice.summary.split("\n\n").first.replaceFirst(RegExp(r"\.$"), ""),
  ];

  T resultOf<T>({required FakeAsync async, required Future<T> future}) {
    late T result;
    unawaited(future.then((value) => result = value));
    async.flushMicrotasks();
    return result;
  }

  for (final (name, resetAt, words) in [
    ("today", _today, "is out of usage until 20:20"),
    ("on another day", DateTime(2027, 1, 2, 2), "is out of usage until Sat 02:00"),
    ("a week from now", DateTime(2027, 1, 5, 2), "is out of usage until Tue 5 Jan 02:00"),
    ("at an unknown time", null, "is out of usage, reset time unknown"),
  ]) {
    test("tells once that the allowance is used up, with a reset $name", () {
      run((async, bridge) {
        bridge.turn(usedUpUntil: () => resetAt);
        async.elapse(const Duration(seconds: 59));
        expect(told(), isEmpty);
        async.elapse(const Duration(seconds: 1));
        expect(notices.sent.single.sessionId, "Sesori");
        expect(told(), ["SEO $words"]);
        final next = resetAt == null
            ? "Once there is usage again, Sesori has to message SEO."
            : "SEO goes on by itself after the reset.";
        expect(notices.sent.single.notice.summary, "SEO $words.\n\n$next");
        expect(notices.sent.single.notice.detail, resetAt == null ? const SesoriNotice.failure() : null);
        expect(
          notices.sent.single.notice.guidance,
          "The Fake Code allowance of the computer's own login is used up. Affected: SEO (agent_id: ${seo.id}). "
          "${resetAt == null ? "Fake Code gave no reset time, so nothing continues by itself: message SEO once the allowance is back." : "SEO continues by itself after the reset, so don't message SEO about it."} "
          "To go on sooner, move SEO to another account or harness with set_agent_model. On another harness SEO goes on "
          "by itself; after a new account, message SEO to go on.",
        );

        bridge.turn(usedUpUntil: () => resetAt);
        async.elapse(const Duration(minutes: 5));
        expect(told(), hasLength(1));
      });
    });
  }

  test("a reset at night names the day before midnight and only the time after it", () {
    final resetAt = DateTime(2026, 12, 26, 2).toUtc();
    String words({required DateTime now}) =>
        const AgentOutageTextBuilder().outOfUsage(limitedModel: null, resetAt: resetAt, now: now);
    expect(words(now: DateTime(2026, 12, 25, 23, 50)), "out of usage until Sat 02:00");
    expect(words(now: DateTime(2026, 12, 26, 0, 10)), "out of usage until 02:00");
  });

  test("a new failure after the told reset is a new outage", () {
    run((async, bridge) {
      bridge.turn(usedUpUntil: () => _today);
      async.elapse(const Duration(hours: 3));
      bridge.turn(usedUpUntil: () => DateTime(2027, 1, 2, 2));
      async.elapse(AgentOutageService.settleAfter);
      expect(told(), ["SEO is out of usage until 20:20", "SEO is out of usage until Sat 02:00"]);
    });
  });

  for (final errorAfterIdle in [false, true]) {
    test("tells a failed turn once and the next good one shortly, error after idle: $errorAfterIdle", () {
      run((async, bridge) {
        bridge.turn(fails: true, errorAfterIdle: errorAfterIdle);
        async.elapse(AgentOutageService.settleAfter);
        expect(told(), ["SEO's last turn failed"]);
        expect(
          notices.sent.single.notice.guidance,
          "The last turn of SEO (agent_id: ${seo.id}) on Fake Code, with the computer's own login, ended in an error. "
          "That turn is not retried by itself: message SEO to try again. If it fails again, tell the user.",
        );
        for (var again = 0; again < 2; again++) {
          bridge.turn(fails: true, errorAfterIdle: errorAfterIdle);
          async.elapse(const Duration(hours: 1));
        }
        expect(told(), hasLength(1), reason: "three failed turns in a row are one outage");

        bridge.turn();
        async.elapse(AgentOutageService.settleAfter);
        expect(told().last, "SEO works again");
        expect(notices.sent.last.notice.guidance, "SEO (agent_id: ${seo.id}) finished a turn normally again.");
        bridge.turn();
        async.elapse(const Duration(hours: 1));
        expect(told(), hasLength(2));

        bridge.turn(fails: true, errorAfterIdle: errorAfterIdle);
        async.elapse(AgentOutageService.settleAfter);
        expect(told(), ["SEO's last turn failed", "SEO works again", "SEO's last turn failed"]);
      });
    });
  }

  test("tells nothing of an error the agent recovers from within a minute", () {
    run((async, bridge) {
      bridge.turn(fails: true);
      async.elapse(const Duration(seconds: 50));
      bridge.turn();
      async.elapse(const Duration(hours: 1));

      // The harness retries inside the turn, which goes on for long.
      bridge
        ..busy()
        ..fail();
      async.elapse(const Duration(minutes: 5));
      bridge
        ..reply()
        ..idle();
      async.elapse(const Duration(hours: 1));
      expect(notices.outcomes, isEmpty);
    });
  });

  test("tells nothing of a turn the user stopped or that failed for a missing sign-in", () {
    run((async, bridge) {
      bridge
        ..busy()
        ..stop()
        ..fail()
        ..idle();
      async.elapse(const Duration(hours: 1));

      bridge
        ..turn(fails: true)
        ..stop();
      async.elapse(const Duration(hours: 1));

      bridge
        ..busy()
        ..fail()
        ..event(
          event: const NormalizedOtherEvent(event: BridgeSseSessionSignInFailed(sessionID: "SEO", failsHarness: true)),
        )
        ..idle();
      async.elapse(const Duration(hours: 1));
      expect(notices.outcomes, isEmpty);

      bridge.turn(fails: true);
      async.elapse(AgentOutageService.settleAfter);
      expect(told(), ["SEO's last turn failed"], reason: "only those turns were left out");
    });
  });

  test("gives Sesori no notice of a paused, a retired or its own session", () async {
    await agents.setPause(
      agentId: seo.id,
      pause: SesoriAgentPause(pausedAt: _now, reason: "Waits.", pausedBy: SesoriAgentPauser.sesori),
    );
    await agents.retire(agentId: docs.id);
    run((async, bridge) {
      for (final sessionId in ["SEO", "Docs", "Sesori", "unknown"]) {
        bridge
          ..turn(sessionId: sessionId, usedUpUntil: () => _today)
          ..turn(sessionId: sessionId, fails: true);
      }
      async.elapse(const Duration(hours: 1));
      expect(notices.outcomes, isEmpty);
    });
  });

  test("Sesori's own used-up allowance goes to the phone once, and nothing else does", () {
    run((async, bridge) {
      void turn({bool fails = false, DateTime? Function()? usedUpUntil}) {
        bridge.turn(sessionId: "Sesori", fails: fails, usedUpUntil: usedUpUntil);
        async.elapse(AgentOutageService.settleAfter);
      }

      turn(fails: true);
      expect(push.sent, isEmpty);
      push.outcome = const PushNotDelivered(reason: PushUndeliveredReason.pushError);
      turn(usedUpUntil: () => _today);
      push.outcome = const PushSent(devices: 1);
      turn(usedUpUntil: () => _today);
      turn(usedUpUntil: () => _today);
      const text = ("out of usage until 20:20", "Sesori continues by itself after the reset.");
      expect(push.sent, [text, text], reason: "the first one failed to send");

      turn();
      expect(push.sent, hasLength(2));
      turn(usedUpUntil: () => null);
      expect(push.sent.last, ("out of usage, reset time unknown", "Message Sesori once the allowance is back."));
      bridge.turn(usedUpUntil: () => _today);
      async.elapse(AgentOutageService.settleAfter);
      expect(push.sent, hasLength(3), reason: "none for an agent");
      expect(told(), hasLength(1));
    });
  });

  test("a restart tells neither the outage again nor forgets that it was told", () {
    run((async, bridge) {
      bridge.turn(usedUpUntil: () => null);
      async.elapse(AgentOutageService.settleAfter);
      unawaited(bridge.listener.dispose());

      final restarted = startBridge()..turn(usedUpUntil: () => null);
      async.elapse(const Duration(hours: 1));
      expect(told(), hasLength(1));
      restarted.turn();
      async.elapse(AgentOutageService.settleAfter);
      expect(told(), ["SEO is out of usage, reset time unknown", "SEO works again"]);
    });
  });

  test("agents out on one login each get their own notice, and each its own when it works again", () {
    sessions.accounts.addAll({"SEO": "account-1", "Docs": "account-1"});
    run((async, bridge) {
      bridge
        ..turn(usedUpUntil: () => _today)
        ..turn(sessionId: "Docs", usedUpUntil: () => _today);
      async.elapse(const Duration(hours: 1));
      expect(told(), ["SEO is out of usage until 20:20", "Docs is out of usage until 20:20"]);
      expect(notices.sent.last.notice.guidance, contains("allowance of the account “Work” is used up"));
      bridge
        ..turn()
        ..turn(sessionId: "Docs");
      async.elapse(AgentOutageService.settleAfter);
      expect(told().skip(2), ["SEO works again", "Docs works again"]);
    });
  });

  test("a used-up allowance on a turn the user then stops is never kept or told", () {
    run((async, bridge) {
      bridge
        ..busy()
        ..usedUp(resetAt: null);
      async.elapse(const Duration(seconds: 5));
      bridge
        ..stop()
        ..idle();
      bridge.turn(sessionId: "Docs", usedUpUntil: () => null);
      async.elapse(const Duration(hours: 1));
      expect(told(), ["Docs is out of usage, reset time unknown"]);
      unawaited(bridge.listener.dispose());
      expect(
        resultOf(
          async: async,
          future: startBridge().service.messageWaits(agent: seo),
        ),
        null,
      );
    });
  });

  for (final isGood in [true, false]) {
    test("a stopped turn leaves the result of the one before it to be told, good: $isGood", () {
      run((async, bridge) {
        if (isGood) {
          bridge.turn(usedUpUntil: () => null);
          async.elapse(AgentOutageService.settleAfter);
        }
        bridge.turn(fails: !isGood);
        async.elapse(const Duration(seconds: 15));
        bridge
          ..busy()
          ..usedUp(resetAt: null);
        async.elapse(const Duration(seconds: 5));
        bridge
          ..stop()
          ..idle()
          ..stop();
        async.elapse(const Duration(hours: 1));
        expect(
          told(),
          isGood ? ["SEO is out of usage, reset time unknown", "SEO works again"] : ["SEO's last turn failed"],
        );
        unawaited(bridge.listener.dispose());
        expect(
          resultOf(
            async: async,
            future: startBridge().service.statusOf(agent: seo),
          ).outage,
          isGood ? null : "last turn failed",
        );
      });
    });
  }

  test("a minute that ends behind a slow phone push does not judge a newer turn", () {
    run((async, bridge) {
      bridge.turn(fails: true);
      async.elapse(AgentOutageService.settleAfter);

      final sent = push.heldUntil = Completer<void>();
      bridge
        ..turn(sessionId: "Sesori", usedUpUntil: () => null)
        ..turn(fails: true);
      async.elapse(AgentOutageService.settleAfter);
      bridge.turn();
      sent.complete();
      async.flushMicrotasks();
      expect(told(), ["SEO's last turn failed"], reason: "the good turn's own minute is still to come");
      // The harness reports the failure only after the turn's end.
      bridge.fail();
      async.elapse(const Duration(hours: 1));
      expect(told(), ["SEO's last turn failed"]);
    });
  });

  test("another agent's minute does not tell that an agent works again", () {
    run((async, bridge) {
      bridge
        ..turn(fails: true)
        ..turn(sessionId: "Docs", fails: true);
      async.elapse(AgentOutageService.settleAfter);
      bridge.turn(sessionId: "Docs");
      async.elapse(const Duration(seconds: 59));
      bridge.turn();
      async.elapse(const Duration(seconds: 1));
      // The harness reports the failure only after the turn's end.
      bridge.fail();
      async.elapse(const Duration(hours: 1));
      expect(told(), ["SEO's last turn failed", "Docs's last turn failed", "Docs works again"]);
    });
  });

  test("a move to another account and back does not bring the outage back", () {
    run((async, bridge) {
      bridge.turn(usedUpUntil: () => null);
      async.elapse(AgentOutageService.settleAfter);
      for (final account in ["account-1", null]) {
        sessions.accounts["SEO"] = account;
        unawaited(bridge.service.forget(sessionId: "SEO"));
        async.flushMicrotasks();
      }
      expect(
        resultOf(
          async: async,
          future: bridge.service.messageWaits(agent: seo),
        ),
        null,
      );
      bridge.turn();
      async.elapse(AgentOutageService.settleAfter);
      expect(told(), hasLength(1), reason: "no works again for the outage before the move");
      bridge.turn(usedUpUntil: () => null);
      async.elapse(AgentOutageService.settleAfter);
      expect(told(), hasLength(2), reason: "the next outage is told");
    });
  });

  test("tells nobody of an allowance that is back within the minute", () {
    run((async, bridge) {
      for (final sessionId in ["SEO", "Sesori"]) {
        bridge.turn(sessionId: sessionId, usedUpUntil: () => _now.add(const Duration(seconds: 35)));
      }
      async.elapse(const Duration(hours: 1));
      expect([...told(), ...push.sent], isEmpty);
    });
  });

  for (final (name, move) in [
    (
      "account",
      ({required FakeAsync async}) {
        sessions.accounts["SEO"] = "account-1";
        return seo;
      },
    ),
    (
      "harness",
      ({required FakeAsync async}) {
        unawaited(
          agents
              .moveSession(agent: seo, sessionId: "SEO 2", pluginId: "other", movedImagePath: ({required path}) => path)
              .then((_) => agents.publishSessionMove(agent: seo, sessionId: "SEO 2")),
        );
        async.flushMicrotasks();
        return resultOf(
              async: async,
              future: agents.agentById(agentId: seo.id),
            ) ??
            fail("SEO left the roster");
      },
    ),
  ]) {
    test("a move to another $name ends the outage without a word, and a new one there is told", () {
      run((async, bridge) {
        bridge.turn(usedUpUntil: () => _today);
        async.elapse(AgentOutageService.settleAfter);
        final moved = move(async: async);
        unawaited(bridge.service.forget(sessionId: moved.sessionId));
        async.flushMicrotasks();
        expect(
          resultOf(
            async: async,
            future: bridge.service.messageWaits(agent: moved),
          ),
          null,
        );
        expect(
          resultOf(
            async: async,
            future: bridge.service.statusOf(agent: moved),
          ).outage,
          null,
        );

        // Another agent stays on the old login.
        bridge.turn(sessionId: moved.sessionId);
        async.elapse(AgentOutageService.settleAfter);
        bridge.turn(sessionId: "Docs", usedUpUntil: () => _today);
        async.elapse(AgentOutageService.settleAfter);
        bridge.turn(sessionId: "Docs");
        async.elapse(AgentOutageService.settleAfter);
        expect(told(), ["SEO is out of usage until 20:20", "Docs is out of usage until 20:20", "Docs works again"]);

        bridge.turn(sessionId: moved.sessionId, usedUpUntil: () => _today);
        async.elapse(AgentOutageService.settleAfter);
        expect(told().last, "SEO is out of usage until 20:20");
        expect(told(), hasLength(4));
      });
    });

    test("a failure just before a move to another $name is not told", () {
      run((async, bridge) {
        bridge.turn(fails: true);
        async.elapse(const Duration(seconds: 30));
        final moved = move(async: async);
        unawaited(bridge.service.forget(sessionId: moved.sessionId));
        async.elapse(const Duration(hours: 1));
        expect(told(), isEmpty);
      });
    });
  }

  group("a limit on one model", () {
    test("is told with the model's name as the harness gives it", () {
      run((async, bridge) {
        // No other account or harness: another model is still a way out.
        bridge.accounts.added = [];
        bridge.plugins.startable = [];
        bridge.turn(usedUpUntil: () => _today, limitedModel: "Fable");
        bridge.turn(sessionId: "Docs");
        async.elapse(AgentOutageService.settleAfter);
        expect(told(), ["SEO is out of Fable usage until 20:20"], reason: "Docs, on the same login, works on");
        expect(
          notices.sent.single.notice.guidance,
          "The Fable allowance of the computer's own login is used up; other models still work. Affected: SEO "
          "(agent_id: ${seo.id}). SEO continues by itself after the reset, so don't message SEO about it. To go on "
          "sooner, move SEO to another model with set_agent_model, then message SEO to go on.",
        );
        String? outage({required SesoriAgent agent}) => resultOf(
          async: async,
          future: bridge.service.statusOf(agent: agent),
        ).outage;
        expect((outage(agent: seo), outage(agent: docs)), ("out of Fable usage until 20:20", null));
        expect(
          resultOf(
            async: async,
            future: bridge.service.messageWaits(agent: seo),
          ),
          startsWith(
            "SEO is out of Fable usage until 20:20. Your message waits and goes out by itself after the reset",
          ),
        );
      });
    });

    test("is told on the phone with the model when Sesori hits it", () {
      run((async, bridge) {
        bridge.turn(sessionId: "Sesori", usedUpUntil: () => null, limitedModel: "Opus");
        async.elapse(AgentOutageService.settleAfter);
        expect(push.sent, [
          ("out of Opus usage, reset time unknown", "Message Sesori once the allowance is back."),
        ]);
      });
    });

    test("counts only while the agent is on that model, and ends with the next good turn", () {
      run((async, bridge) {
        (String?, String?) shown() => (
          resultOf(
            async: async,
            future: bridge.service.statusOf(agent: seo),
          ).outage,
          resultOf(
            async: async,
            future: bridge.service.messageWaits(agent: seo),
          ),
        );
        sessions.models["SEO"] = "claude-opus-4-8";
        bridge.turn(usedUpUntil: () => _today, limitedModel: "Opus");
        async.elapse(AgentOutageService.settleAfter);
        expect(shown().$1, "out of Opus usage until 20:20");
        for (final other in ["sonnet", "claude-haiku-4-5"]) {
          sessions.models["SEO"] = other;
          expect(shown(), (null, null), reason: "the harness, not the name, says what the limit covers: $other");
        }
        sessions.models["SEO"] = "opus";
        expect(shown().$1, "out of Opus usage until 20:20", reason: "Opus is still used up");

        sessions.models["SEO"] = "sonnet";
        bridge.turn();
        async.elapse(AgentOutageService.settleAfter);
        expect(told(), ["SEO is out of Opus usage until 20:20"], reason: "Sonnet never stopped working");
        sessions.models["SEO"] = "opus";
        expect(shown(), (null, null));

        bridge.turn(usedUpUntil: () => _today);
        async.elapse(AgentOutageService.settleAfter);
        sessions.models["SEO"] = "sonnet";
        expect(shown().$1, "out of usage until 20:20", reason: "the whole login is out on any model");
      });
    });

    test("is not told of an agent picked another model while its turn still ran", () {
      run((async, bridge) {
        sessions.models["SEO"] = "opus";
        bridge.busy();
        sessions.models["SEO"] = "sonnet";
        bridge
          ..usedUp(resetAt: _today, limitedModel: "Opus")
          ..fail()
          ..idle();
        async.elapse(const Duration(hours: 1));
        expect(told(), isEmpty);
        sessions.models["SEO"] = "opus";
        expect(
          resultOf(
            async: async,
            future: bridge.service.statusOf(agent: seo),
          ).outage,
          null,
        );
      });
    });

    for (final errorAfterIdle in [false, true]) {
      test("is told of an agent on a model of no known family, error after idle: $errorAfterIdle", () {
        run((async, bridge) {
          sessions.models["SEO"] = "custom-large";
          bridge.busy();
          if (errorAfterIdle) bridge.idle();
          bridge
            ..usedUp(resetAt: null, limitedModel: "Opus")
            ..fail();
          if (!errorAfterIdle) bridge.idle();
          async.elapse(const Duration(hours: 1));
          expect(told(), ["SEO is out of Opus usage, reset time unknown"]);
          expect(
            resultOf(
              async: async,
              future: bridge.service.statusOf(agent: seo),
            ).outage,
            "out of Opus usage, reset time unknown",
          );
          expect(
            resultOf(
              async: async,
              future: bridge.service.messageWaits(agent: seo),
            ),
            startsWith("SEO is out of Opus usage, reset time unknown."),
          );
        });
      });
    }

    test("is told on the phone when Sesori's own model is of no known family", () {
      run((async, bridge) {
        sessions.models["Sesori"] = "custom-large";
        bridge.turn(sessionId: "Sesori", usedUpUntil: () => _today, limitedModel: "Opus");
        async.elapse(AgentOutageService.settleAfter);
        expect(push.sent, [("out of Opus usage until 20:20", "Sesori continues by itself after the reset.")]);
      });
    });

    test("does not hide that the whole login is out later", () {
      run((async, bridge) {
        bridge.turn(usedUpUntil: () => _today, limitedModel: "Opus");
        async.elapse(AgentOutageService.settleAfter);
        bridge.turn(usedUpUntil: () => _today);
        async.elapse(AgentOutageService.settleAfter);
        expect(told(), ["SEO is out of Opus usage until 20:20", "SEO is out of usage until 20:20"]);
      });
    });
  });

  test("lists what keeps an agent or Sesori from working, and says when that changed", () {
    run((async, bridge) {
      final sesori =
          resultOf(
            async: async,
            future: agents.orchestratorOf(profileId: seo.profileId),
          ) ??
          fail("no Sesori");
      final service = bridge.service;
      var changes = 0;
      final subscription = bridge.listener.changes.listen((_) => changes++);
      AgentOutage? shown({required SesoriAgent agent}) => resultOf(
        async: async,
        future: service.outageOf(agent: agent),
      );
      final usedUp = AgentOutage.usedUp(resetAt: _today.toUtc(), limitedModel: null);

      bridge
        ..turn(usedUpUntil: () => _today)
        ..turn(sessionId: "Sesori", usedUpUntil: () => _today)
        ..turn(sessionId: "Docs", fails: true);
      async.elapse(AgentOutageService.settleAfter);
      expect(changes, 3);
      expect(shown(agent: seo), usedUp);
      expect(shown(agent: sesori), usedUp);
      expect(shown(agent: docs), const AgentOutage.failed());

      async.elapse(_today.difference(clock.now()) - const Duration(milliseconds: 1));
      expect(changes, 3);
      async.elapse(const Duration(milliseconds: 1));
      expect(changes, 4, reason: "both have the same reset");
      expect((shown(agent: seo), shown(agent: sesori)), (null, null));

      bridge.turn(sessionId: "Docs");
      async.elapse(AgentOutageService.settleAfter);
      expect(changes, 5);
      expect(shown(agent: docs), null);
      unawaited(service.forget(sessionId: "SEO"));
      async.flushMicrotasks();
      expect(changes, 6);

      // Nothing is left to fire once the bridge stops.
      bridge.turn(usedUpUntil: () => _today.add(const Duration(days: 1)));
      async.elapse(AgentOutageService.settleAfter);
      expect(shown(agent: seo), isNotNull);
      expect(async.pendingTimers, hasLength(1));
      unawaited(subscription.cancel());
      unawaited(bridge.listener.dispose());
      unawaited(service.dispose());
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty);
    });
  });

  for (final restarts in [false, true]) {
    test("an open list drops a reset named only later once it passes, after a restart: $restarts", () {
      run((async, bridge) {
        var running = bridge;
        // What a client shows that reads the list only when told to.
        AgentOutage? shown;
        StreamSubscription<void> open() {
          Future<void> read() async => shown = await running.service.outageOf(agent: seo);
          unawaited(read());
          return running.listener.changes.listen((_) => unawaited(read()));
        }

        var list = open();
        bridge.turn(usedUpUntil: () => null);
        async.elapse(AgentOutageService.settleAfter);
        expect(shown, const AgentOutage.usedUp(resetAt: null, limitedModel: null));

        bridge.turn(usedUpUntil: () => _today);
        async.elapse(AgentOutageService.settleAfter);
        expect(shown, AgentOutage.usedUp(resetAt: _today.toUtc(), limitedModel: null));

        if (restarts) {
          unawaited(list.cancel());
          unawaited(bridge.listener.dispose());
          async.flushMicrotasks();
          expect(async.pendingTimers, isEmpty);
          running = startBridge();
          list = open();
        }
        async.elapse(_today.difference(clock.now()) - const Duration(milliseconds: 1));
        expect(shown, isNotNull);
        async.elapse(const Duration(milliseconds: 1));
        expect(shown, null);
        expect(told(), ["SEO is out of usage, reset time unknown"]);
      });
    });
  }

  test("offers a move only to where the agent can go", () {
    run((async, bridge) {
      var day = _today;
      const itself = "On another harness SEO goes on by itself";
      const none = <HarnessAccountSummary>[];
      final cases = [
        (null, none, <String>[], null),
        (null, _workAccount, <String>[], "account with set_agent_model, then message SEO to go on."),
        (null, none, ["other"], "harness with set_agent_model. $itself."),
        (
          null,
          _workAccount,
          ["other"],
          "account or harness with set_agent_model. $itself; after a new account, message SEO to go on.",
        ),
        ("Opus", none, <String>[], "model with set_agent_model, then message SEO to go on."),
        ("Opus", _workAccount, <String>[], "model or account with set_agent_model, then message SEO to go on."),
        (
          "Opus",
          none,
          ["other"],
          "model or harness with set_agent_model. $itself; after a new model, message SEO to go on.",
        ),
        (
          "Opus",
          _workAccount,
          ["other"],
          "model, account or harness with set_agent_model. $itself; after a new model or account, message SEO to go on.",
        ),
      ];
      for (final (limitedModel, accounts, harnesses, offered) in cases) {
        bridge.accounts.added = accounts;
        bridge.plugins.startable = harnesses;
        bridge.turn(usedUpUntil: () => day, limitedModel: limitedModel);
        async.elapse(AgentOutageService.settleAfter);
        expect(
          notices.sent.last.notice.guidance,
          endsWith(
            "so don't message SEO about it.${offered == null ? "" : " To go on sooner, move SEO to another $offered"}",
          ),
        );
        async.elapse(const Duration(hours: 24));
        day = day.add(const Duration(days: 1));
      }
      expect(notices.sent, hasLength(cases.length));
    });
  });

  test("a failed row alone fails the turn, and one the user stopped does not", () {
    run((async, bridge) {
      for (final kind in [MessageErrorKind.stopped, MessageErrorKind.failure]) {
        bridge
          ..busy()
          ..reply()
          ..event(
            event: NormalizedMessageEvent(
              message: Message.error(
                id: "row",
                sessionID: "SEO",
                agent: null,
                modelID: null,
                providerID: null,
                kind: kind,
                errorName: "PiError",
                errorMessage: "The secret text.",
                time: null,
              ),
            ),
          )
          ..idle();
        async.elapse(AgentOutageService.settleAfter);
        expect(told(), hasLength(kind == MessageErrorKind.failure ? 1 : 0));
      }
      expect(notices.sent.single.notice.guidance, isNot(contains("secret")));
    });
  });

  test("a notice Sesori's harness could not take goes out after a restart, once", () {
    run((async, bridge) {
      notices.mode = ScriptedNoticeMode.drop;
      bridge
        ..turn(fails: true)
        ..turn(sessionId: "Docs", usedUpUntil: () => _today);
      async.elapse(AgentOutageService.settleAfter);
      unawaited(bridge.listener.dispose());
      expect(told(), isEmpty);

      notices.mode = ScriptedNoticeMode.send;
      final restarted = startBridge();
      for (var ready = 0; ready < 2; ready++) {
        unawaited(restarted.kept.resumePending());
        async.flushMicrotasks();
        expect(told(), ["SEO's last turn failed", "Docs is out of usage until 20:20"]);
      }
    });
  });

  test("what waits for a used-up allowance knows it from the failure on, and after a restart", () {
    run((async, bridge) {
      DateTime? until({required _Bridge of, String sessionId = "SEO"}) => resultOf(
        async: async,
        future: of.outages.usedUp(sessionId: sessionId),
      )?.resetAt?.toLocal();

      bridge.turn(usedUpUntil: () => _today);
      expect(until(of: bridge), _today, reason: "a minute before Sesori is told");
      async.elapse(AgentOutageService.settleAfter);
      unawaited(bridge.listener.dispose());
      final restarted = startBridge();
      expect(until(of: restarted), _today);
      restarted.turn();
      async.elapse(AgentOutageService.settleAfter);
      expect(until(of: restarted), null, reason: "it works again");

      // Sesori's own counts even when the push that tells of it failed.
      push.outcome = const PushNotDelivered(reason: PushUndeliveredReason.pushError);
      restarted.turn(sessionId: "Sesori", usedUpUntil: () => _today);
      async.elapse(AgentOutageService.settleAfter);
      expect(until(of: restarted, sessionId: "Sesori"), _today);
      restarted.turn(sessionId: "Sesori");
      async.elapse(AgentOutageService.settleAfter);
      expect(until(of: restarted, sessionId: "Sesori"), null);
    });
  });

  test("a reset that is known only later is stored without telling the outage again", () {
    run((async, bridge) {
      for (final resetAt in [null, _today]) {
        bridge.turn(usedUpUntil: () => resetAt);
        async.elapse(AgentOutageService.settleAfter);
      }
      expect(told(), ["SEO is out of usage, reset time unknown"]);
      unawaited(bridge.listener.dispose());
      expect(
        resultOf(
          async: async,
          future: startBridge().service.statusOf(agent: seo),
        ).outage,
        "out of usage until 20:20",
      );
    });
  });

  test("a plain error, a stopped turn and a move hold nothing", () {
    run((async, bridge) {
      AgentOutageUsedUp? usedUp() => resultOf(
        async: async,
        future: bridge.outages.usedUp(sessionId: "SEO"),
      );

      bridge.turn(usedUpUntil: () => null);
      bridge.stop();
      expect(usedUp(), null);
      bridge.turn(usedUpUntil: () => null);
      bridge.turn(fails: true);
      async.elapse(AgentOutageService.settleAfter);
      expect(told(), ["SEO's last turn failed"]);
      expect(usedUp(), null);
      bridge.turn(usedUpUntil: () => null);
      expect(usedUp(), isNotNull);
      unawaited(bridge.service.forget(sessionId: "SEO"));
      async.flushMicrotasks();
      expect(usedUp(), null);
    });
  });

  test("a harness that can't continue by itself is told with its reset, and to be messaged after it", () {
    sessions.availability = AutoContinuationAvailability.unavailable;
    run((async, bridge) {
      bridge.turn(usedUpUntil: () => _today);
      async.elapse(AgentOutageService.settleAfter);
      expect(told(), ["SEO is out of usage until 20:20"]);
      expect(
        notices.sent.single.notice.guidance,
        contains("SEO does not continue by itself, so message SEO after the reset to go on."),
      );
      expect(
        resultOf(
          async: async,
          future: bridge.service.messageWaits(agent: seo),
        ),
        endsWith("Your message waits and goes out by itself after the reset, so don't send it again."),
      );
    });
  });

  test("says what an agent's state is and what becomes of a message to it", () {
    run((async, bridge) {
      String? outage() => resultOf(
        async: async,
        future: bridge.service.statusOf(agent: seo),
      ).outage;
      String? message() => resultOf(
        async: async,
        future: bridge.service.messageWaits(agent: seo),
      );
      expect((outage(), message()), (null, null));
      bridge.turn(usedUpUntil: () => _today);
      async.elapse(AgentOutageService.settleAfter);
      expect(outage(), "out of usage until 20:20");
      expect(
        message(),
        "SEO is out of usage until 20:20. Your message waits and goes out by itself after the reset, so don't send it "
        "again.",
      );
      async.elapse(const Duration(hours: 3));
      expect((outage(), message()), (null, null), reason: "the reset has passed");

      bridge.turn(usedUpUntil: () => null);
      async.elapse(AgentOutageService.settleAfter);
      expect(
        message(),
        "SEO is out of usage, reset time unknown. Your message waits and goes out by itself once SEO works again; "
        "until then, one waiting notice is tried every 30 minutes. Don't send it again.",
      );

      bridge.turn();
      async.elapse(AgentOutageService.settleAfter);
      bridge.turn(fails: true);
      async.elapse(AgentOutageService.settleAfter);
      expect((outage(), message()), ("last turn failed", null));
    });
  });
}

/// The listener and its service as one bridge run has them, fed by hand.
class _Bridge({
  required final AppDatabase _db,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final SessionViewService _views,
  required final ScriptedSessionNotices _notices,
  required final PushDispatcher _push,
}) {
  final StreamController<NormalizedSourcedBridgeEvent> _events = StreamController.broadcast(sync: true);
  final StreamController<String> _stops = StreamController.broadcast(sync: true);
  final _Accounts accounts = _Accounts();
  final _Plugins plugins = _Plugins();
  late final KeptNoticeService kept = testKeptNotices(notices: _notices, database: _db);
  late final AgentOutageRepository outages = AgentOutageRepository(
    dao: SesoriToolRecordDao(database: _db),
    clock: clock,
  );
  late final AgentOutageService service = AgentOutageService(
    agents: _agents,
    outages: outages,
    sessions: _sessions,
    views: _views,
    accounts: accounts,
    plugins: plugins,
    notices: kept,
    push: _push,
    texts: const AgentOutageTextBuilder(),
  );
  late final AgentOutageListener listener = AgentOutageListener(
    events: _events.stream,
    stoppedSessions: _stops.stream,
    service: service,
  );

  void event({required NormalizedBridgePayload event}) => _events.add((
    pluginId: "fake",
    generation: null,
    event: event,
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  void busy({String sessionId = "SEO"}) => event(
    event: NormalizedStatusEvent(sessionId: sessionId, status: const SessionStatus.busy(since: null)),
  );

  void fail({String sessionId = "SEO"}) => event(
    event: NormalizedOtherEvent(event: BridgeSseSessionError(sessionID: sessionId)),
  );

  void usedUp({required DateTime? resetAt, String sessionId = "SEO", String? limitedModel}) => event(
    event: NormalizedQuotaInterruptionEvent(
      sessionId: sessionId,
      errorMessageId: "error",
      observedAt: clock.now(),
      resetAt: resetAt?.toUtc(),
      limitedModel: limitedModel,
    ),
  );

  void reply({String sessionId = "SEO"}) => event(
    event: NormalizedMessageEvent(
      message: Message.assistant(
        id: "reply",
        sessionID: sessionId,
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
    ),
  );

  /// Harnesses may report one end twice.
  void idle({String sessionId = "SEO"}) {
    event(
      event: NormalizedStatusEvent(sessionId: sessionId, status: const SessionStatus.idle()),
    );
    event(
      event: NormalizedOtherEvent(event: BridgeSseSessionIdle(sessionID: sessionId)),
    );
  }

  void stop() => _stops.add("SEO");

  /// One turn of [sessionId]: the agent replies, and then it ends well, with
  /// an error, or with its allowance used up until what [usedUpUntil] gives.
  void turn({
    String sessionId = "SEO",
    bool fails = false,
    bool errorAfterIdle = false,
    DateTime? Function()? usedUpUntil,
    String? limitedModel,
  }) {
    busy(sessionId: sessionId);
    reply(sessionId: sessionId);
    if (usedUpUntil != null) {
      usedUp(sessionId: sessionId, resetAt: usedUpUntil(), limitedModel: limitedModel);
    }
    final hasError = fails || usedUpUntil != null;
    if (hasError && !errorAfterIdle) fail(sessionId: sessionId);
    idle(sessionId: sessionId);
    if (hasError && errorAfterIdle) fail(sessionId: sessionId);
  }
}

final class _Sessions() implements SessionRepository {
  final Map<String, String?> accounts = {};

  /// The model picked for each session's next turns.
  final Map<String, String> models = {};

  AutoContinuationAvailability availability = AutoContinuationAvailability.conditional;

  AgentModel? _model({required String sessionId}) => switch (models[sessionId]) {
    final id? => AgentModel(providerID: "anthropic", modelID: id, variant: null),
    null => null,
  };

  @override
  AutoContinuationAvailability quotaReportingAvailability({required String pluginId}) => availability;

  @override
  bool modelLimitCovers({required String pluginId, required String? limitedModel, required String? modelId}) =>
      limitedModel == null ||
      modelId == null ||
      const ClaudePluginDescriptor().modelLimitCovers(limitedModel: limitedModel, modelId: modelId);

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => Session(
    id: sessionId,
    pluginId: "fake",
    projectID: "/scratch",
    directory: "/scratch",
    parentID: null,
    title: null,
    time: null,
    promptDefaults: SessionPromptDefaults(agent: null, model: _model(sessionId: sessionId), fastMode: false),
    branchName: null,
    lastUserActivityAt: null,
    autoContinuation: null,
    approvalOverride: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: accounts[sessionId],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Views() implements SessionViewService {
  bool continues = true;

  @override
  bool continuesAfterQuota({required String sessionId, required bool enabled}) => continues;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Push() implements PushDispatcher {
  final List<(String, String)> sent = [];
  PushSendOutcome outcome = const PushSent(devices: 1);

  /// Holds every send until it completes.
  Completer<void>? heldUntil;

  @override
  Future<PushSendOutcome> sendAgentNotification({
    required String todoId,
    required SesoriNotificationKind kind,
    required String? agentId,
    required String? senderName,
    required String title,
    required String body,
  }) async {
    await heldUntil?.future;
    sent.add((title, body));
    return outcome;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _workAccount = [HarnessAccountSummary(id: "account-1", label: "Work", email: null)];

final class _Accounts() implements HarnessAccountService {
  List<HarnessAccountSummary> added = _workAccount;

  @override
  Future<List<HarnessAccountSummary>> accountsOf({required String pluginId}) async => added;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Plugins() implements PluginLifecycleService {
  /// The other harnesses that can start a session.
  List<String> startable = ["other"];

  @override
  List<PluginMetadata> get metadataSnapshot => [
    for (final id in ["fake", "blocked", ...startable])
      PluginMetadata(
        id: id,
        displayName: id,
        isDefault: false,
        state: PluginLifecycleState.unavailable,
        actionHint: null,
        failureBlock: null,
        mcpScopes: null,
        failureReason: null,
      ),
  ];

  @override
  HarnessStartBlocker? startBlocker({required String pluginId}) =>
      pluginId == "blocked" ? HarnessStartBlocker.signInRequired : null;

  @override
  String displayName({required String pluginId}) => "Fake Code";

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
