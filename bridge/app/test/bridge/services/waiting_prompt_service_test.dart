import "dart:async";
import "dart:convert";
import "dart:io";

import "package:drift/drift.dart" show Value;
import "package:drift/native.dart" show SqliteException;
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/waiting_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/kept_prompt_removal_listener.dart";
import "package:sesori_bridge/src/models/plugin_unavailable_after_check_exception.dart";
import "package:sesori_bridge/src/models/session_stop_source.dart";
import "package:sesori_bridge/src/repositories/accepted_prompts_repository.dart";
import "package:sesori_bridge/src/repositories/models/waiting_prompt.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_bridge/src/repositories/waiting_prompt_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/waiting_prompt_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/fake_session_options_service.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

const _picture = "UElDVFVSRS1CWVRFUw==";

void main() {
  late AppDatabase db;
  late TestChatHistory history;
  late _Bridge bridge;

  setUp(() async {
    db = createTestDatabase();
    history = createTestChatHistory();
    for (final id in ["s1", "s2"]) {
      await insertTestSession(
        db: db,
        sessionId: id,
        backendSessionId: "backend-$id",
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
    }
    bridge = _Bridge(db: db, history: history);
  });

  tearDown(() async {
    await bridge.stop();
    await db.close();
  });

  Future<Map<String, String>> rows() async => {
    for (final row in await WaitingPromptsDao(database: db).getAll()) row.promptId: row.state.name,
  };

  /// Ends the bridge without any of its shutdown, and starts the next one.
  Future<void> killAndRestart() async {
    // A dead bridge never hears its harness again.
    bridge.plugin.isDead = true;
    bridge = _Bridge(db: db, history: history);
    await bridge.recover();
  }

  Future<void> stopAndRestart() async {
    bridge.waiting.beginShutdown();
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
    await pumpEventQueue();
    await bridge.stop();
    bridge = _Bridge(db: db, history: history);
    await bridge.recover();
  }

  test("a normal stop sends the waiting prompts again, once and in order", () async {
    await bridge.send(id: "p1", text: "first");
    await bridge.send(id: "p2", text: "look", picture: true);
    await bridge.send(id: "p3", text: "", command: "compact");
    await bridge.send(id: "p4", text: "last");
    expect(await rows(), {"p1": "handedOver", "p2": "handedOver", "p3": "handedOver", "p4": "handedOver"});

    await stopAndRestart();

    expect(bridge.plugin.sent, ["p1", "p2", "p3", "p4"]);
    expect(bridge.plugin.commands, ["compact"]);
    expect(
      bridge.plugin.sentParts["p2"]?.whereType<PluginPromptPartFileData>().map((part) => part.base64),
      [_picture],
    );
    // Uncertain again, until the harness shows taking them.
    expect((await rows()).values.toSet(), {"handedOver"});

    for (final id in ["p1", "p2", "p3", "p4"]) {
      bridge.waiting.observeMessage(message: _userMessage(promptId: id));
    }
    await pumpEventQueue();
    expect(await rows(), isEmpty);
    await stopAndRestart();
    expect(bridge.plugin.sent, isEmpty);
  });

  test("a second normal stop sends them again, still once per bridge", () async {
    await bridge.send(id: "p1", text: "first");
    await bridge.send(id: "p2", text: "second");
    await stopAndRestart();
    await stopAndRestart();
    expect(bridge.plugin.sent, ["p1", "p2"]);
  });

  test("a killed bridge never sends an unconfirmed prompt again, and keeps showing it", () async {
    await bridge.send(id: "p1", text: "first");
    await killAndRestart();
    expect(bridge.plugin.sent, isEmpty);
    expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.maybeSent});

    // Nor after the restart that follows.
    await stopAndRestart();
    expect(bridge.plugin.sent, isEmpty);
    expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.maybeSent});
  });

  test("a kill while the prompts of a normal stop are sent again never sends one twice", () async {
    await bridge.send(id: "p1", text: "first");
    await bridge.send(id: "p2", text: "second");
    bridge.waiting.beginShutdown();
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
    await pumpEventQueue();
    await bridge.stop();

    // Dies while the harness is being given the first one.
    bridge = _Bridge(db: db, history: history)..plugin.sendGate = Completer();
    await bridge.recover();
    expect(bridge.plugin.sent, ["p1"]);
    expect(await rows(), {"p1": "handedOver", "p2": "unsent"});

    await killAndRestart();
    // The second would overtake the first, so it waits for the user as well.
    expect(bridge.plugin.sent, isEmpty);
    expect(await bridge.queue(), {
      "p1": QueuedPromptDispatchState.maybeSent,
      "p2": QueuedPromptDispatchState.notSent,
    });

    // Neither holds up what is written next, nor another chat.
    await bridge.send(id: "p3", text: "third");
    expect(bridge.plugin.sent, ["p3"]);
  });

  test("a prompt whose mark could not be written is not handed over, nor is a later one", () async {
    await bridge.send(id: "p1", text: "first");
    await bridge.send(id: "p2", text: "second");
    bridge.waiting.beginShutdown();
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
    await pumpEventQueue();
    await bridge.stop();
    await db.customStatement(
      "CREATE TRIGGER refuse BEFORE UPDATE ON waiting_prompts WHEN OLD.prompt_id = 'p1' "
      "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );

    bridge = _Bridge(db: db, history: history);
    await bridge.recover();

    expect(bridge.plugin.sent, isEmpty);
    expect(await bridge.queue(), {
      "p1": QueuedPromptDispatchState.notSent,
      "p2": QueuedPromptDispatchState.notSent,
    });
    expect(await rows(), {"p1": "unsent", "p2": "notSent"});
  });

  test("a prompt whose row could not be written is refused", () async {
    await db.customStatement(
      "CREATE TRIGGER refuse BEFORE INSERT ON waiting_prompts BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );
    await expectLater(bridge.send(id: "p1", text: "first"), throwsA(isA<SqliteException>()));
    expect(bridge.plugin.sent, isEmpty);
  });

  test("after a kill, a prompt the chat already shows is delivered", () async {
    await bridge.send(id: "p1", text: "first");
    await history.service.captureMessage(
      sessionId: "s1",
      message: _userMessage(promptId: "p1"),
    );
    await killAndRestart();
    expect(await bridge.queue(), isEmpty);
    expect(await rows(), isEmpty);
  });

  test("a prompt its harness read stays until the harness stops listing it", () async {
    await bridge.send(id: "p1", text: "first");
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.read, keepsListing: true);
    await pumpEventQueue();
    expect(await rows(), {"p1": "handedOver"});

    bridge.plugin.queuedPrompts.clear();
    await bridge.waiting.removeRead(sessionId: "s1");
    await pumpEventQueue();
    expect(await rows(), isEmpty);
  });

  test("a harness that says it read one while the bridge stops does not settle it", () async {
    await bridge.send(id: "p1", text: "first");
    bridge.waiting.beginShutdown();
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.read);
    await pumpEventQueue();
    expect(await rows(), {"p1": "handedOver"});
  });

  test("a stop that runs out of time leaves them uncertain", () async {
    await bridge.send(id: "p1", text: "first");
    bridge.waiting.beginShutdown();
    await bridge.stop();
    expect(await rows(), {"p1": "handedOver"});
  });

  test("a harness that holds its prompts itself needs none kept", () async {
    bridge.plugin.reportsReach = false;
    await bridge.send(id: "p1", text: "first");
    await pumpEventQueue();
    expect(await rows(), isEmpty);
  });

  test("a failed start keeps the prompt as not sent, and announces it", () async {
    final announced = <List<QueuedPromptDispatchState>>[];
    final subscription = bridge.waiting.queueChanges.listen(
      (change) => announced.add([for (final prompt in change.prompts) prompt.dispatchState]),
    );
    addTearDown(subscription.cancel);
    await bridge.send(id: "p1", text: "first");
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.failed);
    await pumpEventQueue();
    expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.notSent});
    expect(await rows(), {"p1": "notSent"});
    expect(announced, [
      [QueuedPromptDispatchState.notSent],
    ]);
  });

  test("a prompt the harness refuses stays with the app, one sent again stays here", () async {
    bridge.plugin.sendPromptError = StateError("no harness");
    await expectLater(bridge.send(id: "p1", text: "first"), throwsStateError);
    await pumpEventQueue();
    expect(await rows(), isEmpty);
    bridge.plugin.sendPromptError = null;

    await bridge.send(id: "p1", text: "first");
    bridge.waiting.beginShutdown();
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
    await pumpEventQueue();
    await bridge.stop();
    bridge = _Bridge(db: db, history: history)..plugin.sendPromptError = StateError("no harness");
    await bridge.recover();
    expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.notSent});
    expect(await rows(), {"p1": "notSent"});
  });

  group("when its harness can't be used after the wait for its first check", () {
    const unavailable = PluginUnavailableAfterCheckException(operation: "sendPrompt", message: "unavailable");

    test("a prompt stays with Retry, as its app may have left the chat", () async {
      bridge.plugin.sendPromptError = unavailable;
      await bridge.send(id: "p1", text: "first");
      await pumpEventQueue();
      expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.notSent});
      expect(await rows(), {"p1": "notSent"});

      bridge.plugin.sendPromptError = null;
      await bridge.retry(id: "p1");
      expect(bridge.plugin.sent.last, "p1");
      expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.queued});
    });

    test("because the bridge stops, the next one sends it", () async {
      bridge.plugin
        ..usesHolds = true
        ..sendPromptError = unavailable;
      bridge.waiting.beginShutdown();
      await bridge.send(id: "p1", text: "first");
      await stopAndRestart();
      expect(bridge.plugin.sent, ["p1"]);
    });
  });

  group("when the first check at a bridge start finds the harness signed out", () {
    const signedOut = PluginSetupAuthenticationRequired(actionHint: "Log in.");

    /// The next bridge, online after its first check, with [second] to come.
    Future<void> startSignedOut({required List<PluginSetupStatus> second}) async {
      bridge.waiting.beginShutdown();
      bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
      await pumpEventQueue();
      await bridge.stop();
      bridge = _Bridge(db: db, history: history, setupChecks: [signedOut, ...second]);
      addTearDown(bridge.runtime.dispose);
      await bridge.runtime.inspectSetup(pluginIds: const {}, markUnselectedNotInspected: true);
      await bridge.runtime.inspectSetup(pluginIds: const {"fake"}, markUnselectedNotInspected: false);
    }

    test("a message sent before the second check stays with its app once that finds it signed out too", () async {
      await startSignedOut(second: const [signedOut, PluginSetupReady()]);
      await bridge.recover();
      final refused = expectLater(
        bridge.send(id: "p1", text: "first"),
        throwsA(isA<PluginOperationException>().having((e) => e.statusCode, "status code", 503)),
      );
      await pumpEventQueue();
      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await refused;
      await pumpEventQueue();
      expect(await bridge.queue(), isEmpty);
      expect(await rows(), isEmpty);

      // Signed in again: only the app's Retry sends it.
      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await pumpEventQueue();
      expect(bridge.plugin.sent, isEmpty);
      await bridge.send(id: "p1", text: "first");
      expect(bridge.plugin.sent, ["p1"]);
    });

    test("a message sent before the second check runs once when the login is fine", () async {
      await startSignedOut(second: const [PluginSetupReady()]);
      await bridge.recover();
      final sent = bridge.send(id: "p1", text: "first");
      await pumpEventQueue();
      expect(bridge.plugin.sent, isEmpty);
      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await sent;
      await pumpEventQueue();
      expect(bridge.plugin.sent, ["p1"]);
    });

    test("a message the last bridge left stays here with Retry", () async {
      await bridge.send(id: "p1", text: "first");
      await startSignedOut(second: const [signedOut, PluginSetupReady()]);
      unawaited(bridge.recover());
      await pumpEventQueue();
      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await pumpEventQueue();
      expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.notSent});
      expect(await rows(), {"p1": "notSent"});

      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await bridge.retry(id: "p1");
      expect(bridge.plugin.sent, ["p1"]);
    });

    test("a message the last bridge left runs once when the login is fine", () async {
      await bridge.send(id: "p1", text: "first");
      await startSignedOut(second: const [PluginSetupReady()]);
      unawaited(bridge.recover());
      await pumpEventQueue();
      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await pumpEventQueue();
      expect(bridge.plugin.sent, ["p1"]);
    });

    test("a notice is refused, so what sent it keeps it and sends it later", () async {
      await startSignedOut(second: const [signedOut, PluginSetupReady()]);
      await bridge.recover();
      const mark = PromptStampNotice(detail: null);
      final refused = expectLater(
        bridge.send(id: "n1", text: "notice", mark: mark),
        throwsA(isA<PluginOperationException>()),
      );
      await pumpEventQueue();
      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await refused;
      expect(await bridge.queue(), isEmpty);
      expect(await rows(), isEmpty);

      await bridge.runtime.recheckSignIn(pluginId: "fake");
      await bridge.send(id: "n2", text: "notice", mark: mark);
      expect(bridge.plugin.sent, ["n2"]);
    });
  });

  test("an app's Stop returns the prompts to its composer, so none is kept", () async {
    await bridge.send(id: "p1", text: "first");
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.failed);
    await pumpEventQueue();
    await bridge.send(id: "p2", text: "second");
    await bridge.stopTurn(source: SessionStopSource.clientRequest);
    // The harness may answer after the Stop itself returned.
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
    await pumpEventQueue();
    expect(await rows(), isEmpty);
    expect(await bridge.queue(), isEmpty);
  });

  test("a stop nobody pressed in an app keeps the dropped prompts", () async {
    await bridge.send(id: "p1", text: "first");
    await bridge.stopTurn(source: SessionStopSource.agentPause);
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
    await pumpEventQueue();
    expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.notSent});
  });

  test("cancel deletes the prompt and its picture", () async {
    await bridge.send(id: "p1", text: "look", picture: true);
    await killAndRestart();
    expect(await _rawRows(db: db), contains(_picture));

    expect(await bridge.prompts.cancelQueuedPrompt(sessionId: "s1", promptId: "p1"), isTrue);
    expect(await _rawRows(db: db), isEmpty);
    expect(await bridge.queue(), isEmpty);
    expect(await bridge.prompts.cancelQueuedPrompt(sessionId: "s1", promptId: "p1"), isFalse);
  });

  test("cancel leaves a prompt its harness no longer gives back", () async {
    await bridge.send(id: "p1", text: "first");
    bridge.plugin.queuedPrompts.clear();
    expect(await bridge.prompts.cancelQueuedPrompt(sessionId: "s1", promptId: "p1"), isFalse);
    expect(await rows(), {"p1": "handedOver"});
  });

  test("deleting the session deletes its prompts and their pictures", () async {
    await bridge.send(id: "p1", text: "look", picture: true);
    await (db.delete(db.sessionTable)..where((table) => table.sessionId.equals("s1"))).go();
    expect(await _rawRows(db: db), isEmpty);
  });

  test("archiving the session deletes its prompts and their pictures", () async {
    await bridge.send(id: "p1", text: "look", picture: true);
    bridge.mutations.archived(sessionId: "s1");
    await pumpEventQueue();
    expect(await _rawRows(db: db), isEmpty);
    expect(bridge.waiting.holds(sessionId: "s1", promptId: "p1"), isFalse);
  });

  test("the same prompt id again is answered as accepted, and never sent twice", () async {
    // Waiting in its harness.
    await bridge.send(id: "p1", text: "first");
    await bridge.send(id: "p1", text: "first");
    expect(bridge.plugin.sent, ["p1"]);

    // Not sent: the app repeats by itself, so this is no Retry.
    await killAndRestart();
    await bridge.send(id: "p1", text: "first");
    expect(bridge.plugin.sent, isEmpty);
    expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.maybeSent});

    // Delivered.
    bridge.waiting.observeMessage(message: _userMessage(promptId: "p1"));
    await pumpEventQueue();
    await bridge.send(id: "p1", text: "first");
    expect(bridge.plugin.sent, isEmpty);

    // A bridge that died before it recorded the accept.
    await bridge.send(id: "p2", text: "second");
    await db.customStatement("DELETE FROM accepted_prompts_table");
    await killAndRestart();
    await bridge.send(id: "p2", text: "second");
    expect(bridge.plugin.sent, isEmpty);
  });

  test("Retry sends a prompt that may not have been sent, with its picture, once", () async {
    await bridge.send(id: "p1", text: "look", picture: true);
    await bridge.send(id: "p2", text: "", command: "compact");
    await killAndRestart();

    expect(await bridge.retry(id: "p1"), isTrue);
    expect(bridge.plugin.sent, ["p1"]);
    expect(bridge.plugin.sentParts["p1"], hasLength(2));
    expect((await bridge.queue())["p1"], QueuedPromptDispatchState.queued);
    expect((await bridge.queue())["p2"], QueuedPromptDispatchState.maybeSent);
    expect(await rows(), {"p1": "handedOver", "p2": "handedOver"});

    // The app repeats it when its answer was lost.
    expect(await bridge.retry(id: "p1"), isTrue);
    expect(bridge.plugin.sent, ["p1"]);
    expect(await bridge.retry(id: "p2"), isTrue);
    expect(bridge.plugin.commands, ["compact"]);

    // Uncertain again, so another kill still sends nothing by itself.
    await killAndRestart();
    expect(bridge.plugin.sent, isEmpty);
  });

  test("a Retry the harness refuses, or a prompt nobody knows, says so", () async {
    await bridge.send(id: "p1", text: "first");
    await killAndRestart();
    bridge.plugin.sendPromptError = StateError("no harness");
    await expectLater(bridge.retry(id: "p1"), throwsStateError);
    expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.notSent});
    bridge.plugin.sendPromptError = null;
    expect(await bridge.retry(id: "p1"), isTrue);
    expect(bridge.plugin.sent, ["p1"]);
    expect(await bridge.retry(id: "unknown"), isFalse);
  });

  test("another chat's prompts are sent again whatever happened in the first", () async {
    await bridge.send(id: "p1", text: "first");
    bridge.plugin.settleAll(reach: PluginSesoriPromptReach.failed);
    await pumpEventQueue();
    await bridge.send(id: "p2", text: "second", sessionId: "s2");
    await stopAndRestart();
    expect(bridge.plugin.sent, ["p2"]);
  });

  group("a plugin that says where its prompts are", () {
    Future<void> kill() async {
      bridge.plugin.isDead = true;
      bridge = _Bridge(db: db, history: history, usesHolds: true);
      await bridge.recover();
    }

    /// A shutdown the plugin reports nothing in, as behind an earlier turn nobody confirmed ended.
    Future<void> stopSilently() async {
      bridge.waiting.beginShutdown();
      await bridge.stop();
      bridge = _Bridge(db: db, history: history, usesHolds: true);
      await bridge.recover();
    }

    setUp(() async {
      bridge = _Bridge(db: db, history: history, usesHolds: true);
      await bridge.send(id: "p1", text: "first");
      await bridge.send(id: "p2", text: "", command: "compact");
      await bridge.send(id: "p3", text: "look", picture: true);
      expect((await rows()).values.toSet(), {"unsent"});
    });

    test("killed before it hands any over: all are sent again, in order", () async {
      await kill();
      expect(bridge.plugin.sent, ["p1", "p2", "p3"]);
      await kill();
      expect(bridge.plugin.sent, ["p1", "p2", "p3"]);
    });

    test("killed once it may hand one over: that one waits for the user, and so do the later ones", () async {
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      await kill();
      expect(bridge.plugin.sent, isEmpty);
      expect(await bridge.queue(), {
        "p1": QueuedPromptDispatchState.maybeSent,
        "p2": QueuedPromptDispatchState.notSent,
        "p3": QueuedPromptDispatchState.notSent,
      });
    });

    test("killed after it handed one over: the chat shows that one, and the later ones are sent", () async {
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      await history.service.captureMessage(
        sessionId: "s1",
        message: _userMessage(promptId: "p1"),
      );
      await kill();
      expect(bridge.plugin.sent, ["p2", "p3"]);
    });

    test("one whose hand-over can't be recorded is not handed over, and keeps showing", () async {
      await db.customStatement(
        "CREATE TRIGGER refuse BEFORE UPDATE ON waiting_prompts BEGIN SELECT RAISE(ABORT, 'disk full'); END",
      );
      expect(await bridge.plugin.handOver(id: "p1"), isFalse);
      bridge.plugin.settle(id: "p1", reach: PluginSesoriPromptReach.dropped);
      await pumpEventQueue();
      expect((await bridge.queue())["p1"], QueuedPromptDispatchState.notSent);
      expect((await rows())["p1"], "unsent");
    });

    test("two stops without a report send them again, once per bridge", () async {
      await stopSilently();
      expect(bridge.plugin.sent, ["p1", "p2", "p3"]);
      await stopSilently();
      expect(bridge.plugin.sent, ["p1", "p2", "p3"]);
    });

    test("a stopping bridge lets none out, and leaves one already going out to the user", () async {
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      bridge.waiting.beginShutdown();
      expect(await bridge.plugin.handOver(id: "p2"), isFalse);
      bridge.plugin.settle(id: "p1", reach: PluginSesoriPromptReach.uncertain);
      bridge.plugin.settleAll(reach: PluginSesoriPromptReach.dropped);
      await pumpEventQueue();
      expect(await rows(), {"p1": "handedOver", "p2": "unsent", "p3": "unsent"});
    });

    test("one the harness failed on halfway waits for the user, unless an app's Stop took it back", () async {
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      bridge.plugin.settle(id: "p1", reach: PluginSesoriPromptReach.uncertain);
      await pumpEventQueue();
      expect((await bridge.queue())["p1"], QueuedPromptDispatchState.maybeSent);
      expect((await rows())["p1"], "handedOver");

      expect(await bridge.plugin.handOver(id: "p2"), isTrue);
      await bridge.stopTurn(source: SessionStopSource.clientRequest);
      bridge.plugin.settle(id: "p2", reach: PluginSesoriPromptReach.uncertain);
      await pumpEventQueue();
      expect((await rows()).keys, ["p3"]);
    });

    test("one the harness gave back is sent again after a kill", () async {
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      await bridge.plugin.takeBack(id: "p1");
      await kill();
      expect(bridge.plugin.sent, ["p1", "p2", "p3"]);
    });

    test("one the user removed is not handed over", () async {
      expect(await bridge.prompts.cancelQueuedPrompt(sessionId: "s1", promptId: "p1"), isTrue);
      expect(await bridge.plugin.handOver(id: "p1"), isFalse);
    });

    test("killed after a Retry that was not handed over yet: the next bridge sends it", () async {
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      await kill();
      expect(await bridge.retry(id: "p1"), isTrue);
      expect(bridge.plugin.sent, ["p1"]);
      expect((await rows())["p1"], "unsent");
      await kill();
      expect(bridge.plugin.sent, ["p1"]);
    });

    test("a harness that can't be given one while the bridge stops leaves it to the next", () async {
      bridge.plugin.isDead = true;
      bridge = _Bridge(db: db, history: history, usesHolds: true);
      final refusal = Completer<void>();
      bridge.plugin
        ..sendGate = refusal
        ..sendPromptErrorAfterGate = StateError("stopping");
      await bridge.recover();
      bridge.waiting.beginShutdown();
      refusal.complete();
      await pumpEventQueue();
      expect((await rows()).values.toSet(), {"unsent"});
      await kill();
      expect(bridge.plugin.sent, ["p1", "p2", "p3"]);
    });
  });

  group("a harness whose history proves what it has", () {
    late SessionRepository sessions;
    late _HoldingPlugin harness;
    late TestPluginRuntime harnessRuntime;

    _Bridge next() => _Bridge(db: db, history: history, usesHolds: true, provesHistory: true);

    Future<void> kill() async {
      bridge.plugin.isDead = true;
      bridge = next();
      await bridge.recover();
    }

    /// The harness drops what it had not read, and never answered the rest.
    Future<void> stopWithoutOutput() async {
      bridge.waiting.beginShutdown();
      await bridge.stop();
      bridge = next();
      await bridge.recover();
    }

    Future<List<String>> chat() async => [
      for (final row in await history.database.chatHistoryDao.getMessages(sessionId: "s1", limit: null, before: null))
        row.messageId,
    ];

    /// Sends the prompt, which the harness gets and records.
    Future<void> sendRecorded({required String id, required String text, bool picture = false}) async {
      await bridge.send(id: id, text: text, picture: picture);
      expect(await bridge.plugin.handOver(id: id), isTrue);
      harness.messagesResult = [...harness.messagesResult, _harnessMessage(id: "history-$id")];
    }

    setUp(() {
      harness = _HoldingPlugin();
      history = createTestChatHistory(
        sessionRepository: sessions = singlePluginSessionRepository(
          plugin: harness,
          sessionDao: db.sessionDao,
          projectsDao: db.projectsDao,
          unseenCalculator: const SessionUnseenCalculator(),
          acceptedPromptsDao: AcceptedPromptsDao(database: db),
          runtime: harnessRuntime = createTestPluginRuntime(plugins: [harness])
            ..historyProvingPluginIds.add(harness.id),
        ),
      );
      bridge = next();
    });

    /// The user messages the chat of s1 serves, each with its prompt id.
    Future<Map<String, String?>> servedPromptIds() async {
      final page = await history.service.getSessionMessages(sessionId: "s1");
      return {
        for (final message in page.messages)
          if (message.info case MessageUser(:final id, :final promptId)) id: promptId,
      };
    }

    test("of two messages with the same text, only the one the harness took carries its prompt id", () async {
      for (final id in ["p1", "p2"]) {
        await bridge.send(id: id, text: "again");
        expect(await bridge.plugin.handOver(id: id), isTrue);
      }
      harness.messagesResult = [
        _harnessMessage(id: "typed-in-the-harness", text: "again"),
        _harnessMessage(id: "history-p1", text: "again"),
      ];
      await kill();

      expect(await servedPromptIds(), {"typed-in-the-harness": null, "history-p1": "p1"});
      // The usage limit's continuation reads the harness's snapshot without the stored chat.
      expect(
        [
          for (final message in (await sessions.getSessionMessages(sessionId: "s1")).messages)
            if (message.info case MessageUser(:final promptId)) promptId,
        ],
        [null, "p1"],
      );
      expect(await bridge.queue(), {"p2": QueuedPromptDispatchState.maybeSent});
    });

    test("a message whose history id can't be worked out is served without a prompt id", () async {
      harnessRuntime.historyProvingPluginIds.clear();
      await bridge.send(id: "p1", text: "again");
      harness.messagesResult = [_harnessMessage(id: "history-p1", text: "again")];

      expect(await servedPromptIds(), {"history-p1": null});
    });

    test("a prompt of another session never lends its id", () async {
      await bridge.send(id: "p1", text: "again", sessionId: "s2");
      harness.messagesResult = [_harnessMessage(id: "history-p1", text: "again")];

      expect(await servedPromptIds(), {"history-p1": null});
    });

    for (final (name, end) in [("a kill", kill), ("a normal stop", stopWithoutOutput)]) {
      test("$name while it worked on a message shows that one once, and sends the one behind it once", () async {
        await sendRecorded(id: "p1", text: "first", picture: true);
        await bridge.send(id: "p2", text: "second");

        await end();

        expect(await chat(), ["history-p1"]);
        expect(bridge.plugin.sent, ["p2"]);
        expect(await rows(), {"p2": "unsent"});
        expect(await bridge.queue(), {"p2": QueuedPromptDispatchState.queued});

        // Neither comes back after another restart.
        expect(await bridge.plugin.handOver(id: "p2"), isTrue);
        harness.messagesResult = [...harness.messagesResult, _harnessMessage(id: "history-p2")];
        await end();
        expect(await chat(), ["history-p1", "history-p2"]);
        expect(bridge.plugin.sent, isEmpty);
        expect(await rows(), isEmpty);
        expect(await bridge.queue(), isEmpty);
      });
    }

    test("of two identical messages only the recorded one counts as sent", () async {
      await sendRecorded(id: "p1", text: "again");
      await bridge.send(id: "p2", text: "again");
      expect(await bridge.plugin.handOver(id: "p2"), isTrue);
      await kill();
      expect(await bridge.queue(), {"p2": QueuedPromptDispatchState.maybeSent});
      expect(await rows(), {"p2": "handedOver"});
      expect(bridge.plugin.sent, isEmpty);
    });

    test("a history that can't be read leaves it to the user, whose Retry reads it again first", () async {
      await sendRecorded(id: "p1", text: "first");
      harness.throwOnGetMessagesError = StateError("offline");
      await kill();
      expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.maybeSent});

      harness.throwOnGetMessagesError = null;
      expect(await bridge.retry(id: "p1"), isTrue);
      expect(bridge.plugin.sent, isEmpty);
      expect(await bridge.queue(), isEmpty);
      expect(await chat(), ["history-p1"]);
    });

    test("one its harness records only after a refused Retry is not sent by the next", () async {
      await bridge.send(id: "p1", text: "first");
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      await kill();
      bridge.plugin.sendPromptError = StateError("still running");
      await expectLater(bridge.retry(id: "p1"), throwsStateError);
      expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.notSent});

      bridge.plugin.sendPromptError = null;
      harness.messagesResult = [_harnessMessage(id: "history-p1")];
      expect(await bridge.retry(id: "p1"), isTrue);
      expect(bridge.plugin.sent, isEmpty);
      expect(await rows(), isEmpty);
    });

    test("Retry of one the history doesn't have sends it once", () async {
      await bridge.send(id: "p1", text: "first");
      expect(await bridge.plugin.handOver(id: "p1"), isTrue);
      await kill();
      expect(await bridge.queue(), {"p1": QueuedPromptDispatchState.maybeSent});
      expect(await bridge.retry(id: "p1"), isTrue);
      expect(bridge.plugin.sent, ["p1"]);
    });
  });

  test("neither the text nor the picture reaches the log", () async {
    final log = _Sink();
    final level = Log.level;
    Log.level = LogLevel.verbose;
    addTearDown(() => Log.level = level);
    await IOOverrides.runZoned(stderr: () => log, () async {
      await bridge.send(id: "p1", text: "private words", picture: true);
      await stopAndRestart();
      bridge.plugin.settleAll(reach: PluginSesoriPromptReach.failed);
      await pumpEventQueue();
      await killAndRestart();
      await db
          .update(db.waitingPromptsTable)
          .write(
            const WaitingPromptsTableCompanion(state: Value(WaitingPromptState.unsent)),
          );
      // A row that can no longer be read.
      await db.customStatement("UPDATE waiting_prompts SET request_json = '{\"private words' || request_json");
      await killAndRestart();
    });
    expect(log.text, contains("p1"));
    expect(log.text, contains("Could not read the prompts"));
    expect(log.text, isNot(contains("private words")));
    expect(log.text, isNot(contains(_picture)));
  });
}

Future<String> _rawRows({required AppDatabase db}) async => [
  for (final row in await db.customSelect("SELECT * FROM waiting_prompts").get()) "${row.data}",
].join("\n");

Message _userMessage({required String promptId}) => Message.user(
  id: "msg-$promptId",
  sessionID: "s1",
  agent: null,
  time: null,
  promptId: promptId,
  invocation: null,
  handoff: null,
);

PluginMessageWithParts _harnessMessage({required String id, String? text}) => PluginMessageWithParts(
  info: PluginMessage.user(
    promptId: null,
    invocation: null,
    id: id,
    sessionID: "backend-s1",
    agent: null,
    time: const PluginMessageTime(created: 1, completed: null),
  ),
  parts: [
    if (text != null) PluginMessagePart.text(id: "$id-text", sessionID: "backend-s1", messageID: id, text: text),
  ],
);

/// One run of the bridge's prompt services over a database that outlives it.
class _Bridge({
  required final AppDatabase _db,
  required final TestChatHistory _history,
  final bool _usesHolds = false,
  final bool _provesHistory = false,

  /// What its harness's setup checks say, in a runtime that starts with none
  /// done. Null for a harness that is always ready.
  final List<PluginSetupStatus>? _setupChecks,
}) {
  late final _HoldingPlugin plugin = _HoldingPlugin()..usesHolds = _usesHolds;
  final _Mutations mutations = _Mutations();
  late final SessionRepository _sessions = singlePluginSessionRepository(
    plugin: plugin,
    sessionDao: _db.sessionDao,
    projectsDao: _db.projectsDao,
    unseenCalculator: const SessionUnseenCalculator(),
    runtime: runtime,
  );
  late final PluginRuntime runtime = switch (_setupChecks) {
    final checks? => createUncheckedTestPluginRuntime(api: plugin, checks: checks),
    null => createTestPluginRuntime(plugins: [plugin])..historyProvingPluginIds.addAll([if (_provesHistory) plugin.id]),
  };
  late final SessionOperationDispatcher _dispatcher = SessionOperationDispatcher(sessionRepository: _sessions);
  late final WaitingPromptService waiting = WaitingPromptService(
    repository: WaitingPromptRepository(dao: WaitingPromptsDao(database: _db)),
    sessions: _sessions,
    chatHistory: _history.service,
  );
  late final KeptPromptRemovalListener _removals = KeptPromptRemovalListener(
    source: mutations.mutations,
    waitingPrompts: waiting,
  );
  late final SessionPromptService prompts = SessionPromptService(
    waitingPrompts: waiting,
    leftBehindProcesses: FakeLeftBehindProcesses(),
    sesoriAgents: const FakeSesoriAgents(),
    continuations: const EmptySessionContinuations(),
    mutations: mutations,
    views: const PassThroughSessionViews(),
    sessionRepository: _sessions,
    acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: _db)),
    dispatcher: _dispatcher,
    archivedSessionValidator: ArchivedSessionValidator(sessionRepository: _sessions),
    sessionOptionsService: FakeSessionOptionsService(),
    promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
    chatHistory: _history.service,
    scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: _db)),
  );
  late final SessionAbortService _abort = SessionAbortService(
    waitingPrompts: waiting,
    sessionRepository: _sessions,
    dispatcher: _dispatcher,
    continuations: const EmptySessionContinuations(),
    views: const PassThroughSessionViews(),
    mutations: mutations,
  );
  bool _started = false;

  /// What the orchestrator does before it serves any client.
  Future<void> recover() async {
    _started = true;
    _removals.start();
    await prompts.recoverWaitingPrompts();
    await pumpEventQueue();
  }

  Future<void> send({
    required String id,
    required String text,
    bool picture = false,
    String? command,
    String sessionId = "s1",
    BridgePromptMark? mark,
  }) async {
    if (!_started) await recover();
    await prompts.sendPrompt(
      sessionId: sessionId,
      promptId: id,
      parts: [
        PromptPart.text(text: text),
        if (picture) const PromptPart.fileData(mime: "image/png", base64: _picture, filename: "shot.png"),
      ],
      variant: null,
      fastMode: false,
      agent: null,
      model: null,
      command: command,
      commandSource: null,
      mark: mark,
    );
  }

  Future<bool> retry({required String id}) => prompts.retryQueuedPrompt(sessionId: "s1", promptId: id);

  Future<Map<String, QueuedPromptDispatchState>> queue() async => {
    for (final prompt in await _sessions.getQueuedPrompts(sessionId: "s1")) prompt.id: prompt.dispatchState,
  };

  Future<void> stopTurn({required SessionStopSource source}) => _abort.abortSession(
    sessionId: "s1",
    subAgents: SessionAbortSubAgentPolicy.stop,
    useAtomicStop: false,
    source: source,
  );

  Future<void> stop() async {
    await _removals.dispose();
    await waiting.dispose();
  }
}

/// A harness plugin that holds each user prompt until the test settles it.
class _HoldingPlugin() extends FakeBridgePlugin {
  final List<String> sent = [];
  final List<String> commands = [];
  final Map<String, List<PluginPromptPart>> sentParts = {};
  final Map<String, Completer<PluginSesoriPromptReach>> _reaches = {};
  bool reportsReach = true;
  bool isDead = false;

  /// Whether it tells the bridge where its prompts are.
  bool usesHolds = false;
  final Map<String, PluginPromptHold> _holds = {};

  /// Hands the prompt to the harness as a plugin with holds does: only once allowed.
  Future<bool> handOver({required String id}) async => await _holds[id]?.handOver() ?? true;

  Future<void> takeBack({required String id}) async => await _holds[id]?.takeBack();

  @override
  bool takePromptHold({required String promptId, required PluginPromptHold hold}) {
    if (usesHolds) _holds[promptId] = hold;
    return usesHolds;
  }

  /// Holds each call of [sendPrompt] while set.
  Completer<void>? sendGate;
  Object? sendPromptErrorAfterGate;

  void settle({required String id, required PluginSesoriPromptReach reach}) {
    queuedPrompts.removeWhere((prompt) => prompt.id == id);
    _reaches.remove(id)?.complete(reach);
  }

  /// Answers every open prompt with [reach].
  void settleAll({required PluginSesoriPromptReach reach, bool keepsListing = false}) {
    if (isDead) return;
    if (!keepsListing) queuedPrompts.clear();
    for (final completer in _reaches.values) {
      completer.complete(reach);
    }
    _reaches.clear();
  }

  @override
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      reportsReach ? (_reaches[promptId] = Completer()).future : null;

  @override
  Future<void> sendPrompt({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    if (sendPromptError case final error?) throw error;
    _take(promptId: promptId);
    sentParts[promptId] = parts;
    await sendGate?.future;
    if (sendPromptErrorAfterGate case final error?) throw error;
  }

  @override
  Future<void> sendCommand({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    _take(promptId: promptId);
    commands.add(command);
  }

  void _take({required String promptId}) {
    sent.add(promptId);
    queuedPrompts.add(
      PluginQueuedPrompt(
        dispatchState: PluginQueuedPromptDispatchState.queued,
        id: promptId,
        text: null,
        command: null,
        attachmentCount: 0,
        createdAt: 1,
      ),
    );
  }
}

class _Mutations() implements SessionMutationDispatcher {
  final StreamController<LocalSessionMutation> _controller = StreamController.broadcast(sync: true);

  @override
  Stream<LocalSessionMutation> get mutations => _controller.stream;

  void archived({required String sessionId}) => _controller.add(
    SessionArchived(
      session: Session(
        id: sessionId,
        projectID: "/repo",
        directory: "/repo",
        parentID: null,
        title: null,
        time: null,
        promptDefaults: null,
        branchName: null,
        lastUserActivityAt: null,
        autoContinuation: null,
        approvalOverride: null,
        pinOrder: null,
        pluginId: "fake",
        accountId: null,
        forkedFrom: null,
        interruption: null,
        scheduledTask: null,
      ),
    ),
  );

  @override
  Future<void> acknowledgeInterruption({required String sessionId}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sink() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  String get text => _buffer.toString();

  @override
  void writeln([Object? object = ""]) => _buffer.writeln(object);

  @override
  bool get hasTerminal => false;

  @override
  bool get supportsAnsiEscapes => false;

  @override
  Encoding encoding = utf8;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
