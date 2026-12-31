import "dart:async";
import "dart:convert";
import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:claude_plugin/src/repositories/mappers/claude_quota_interruption_mapper.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/claude_stream_client_test_factory.dart";
import "support/fake_claude_process.dart";
import "support/fake_sesori_mcp_access.dart";
import "support/memory_host_json_store.dart";

/// How long the helpers below wait: starting a process reads and writes real
/// files, which can take a busy computer longer than any number of pumps.
const _waitLimit = Duration(seconds: 5);

void main() {
  group("ClaudeSessionService", () {
    late _ServiceHarness harness;

    setUp(() {
      harness = _ServiceHarness();
    });

    tearDown(() async {
      await harness.dispose();
    });

    for (final scenario in [
      "terminal",
      "weekly",
      "recovered",
      "subagent",
      "aborted",
      "warning",
      "child progress",
      "trailing stream",
      "new stream",
    ]) {
      test("quota observation waits for terminal root failure: $scenario", () async {
        unawaited(harness.enqueue("prompt", model: "haiku"));
        final process = await harness.firstProcess;
        await _waitForUserFrames(process, 1);
        process.emit(_replayOf(_userFrames(process).single, uuid: "user-replay"));
        final error = <String, Object?>{
          "type": "assistant",
          "session_id": testSessionId,
          "error": "rate_limit",
          "timestamp": scenario == "weekly" ? "2026-11-06T01:19:19.806Z" : "2026-09-23T14:12:51Z",
          "message": {
            "id": "quota-error",
            "content": [
              {
                "type": "text",
                "text": scenario == "weekly"
                    ? "You've hit your weekly limit · resets 6pm (America/Los_Angeles)"
                    : "You've hit your session limit · resets 6:30pm (Europe/Sofia)",
              },
            ],
          },
        };
        if (scenario == "warning") {
          process.emit({
            "type": "rate_limit_event",
            "rate_limit_info": {"status": "rejected", "resetsAt": 1790000000},
          });
        } else {
          process.emit({...error, if (scenario == "subagent") "parent_tool_use_id": "child-tool"});
        }
        await pump();
        expect(harness.events.whereType<BridgeSseSessionQuotaBlocked>(), isEmpty);
        if (scenario == "trailing stream" || scenario == "new stream") {
          for (final type
              in scenario == "new stream"
                  ? ["message_start"]
                  : ["content_block_stop", "message_delta", "message_stop"]) {
            process.emit({
              "type": "stream_event",
              "session_id": testSessionId,
              "event": {"type": type},
            });
          }
        }
        if (scenario == "recovered" || scenario == "child progress") {
          process.emit({
            "type": "assistant",
            "session_id": testSessionId,
            if (scenario == "child progress") "parent_tool_use_id": "child-tool",
            "message": {
              "id": "success",
              "content": [
                {"type": "text", "text": "Done"},
              ],
            },
          });
        }
        process.emit({
          ..._result(),
          "is_error": scenario != "recovered",
          if (scenario == "aborted") "terminal_reason": "aborted_streaming",
        });
        await harness.waitForIdle();
        await pump();
        final reports = harness.events.whereType<BridgeSseSessionQuotaBlocked>().toList();
        if (scenario == "terminal" ||
            scenario == "weekly" ||
            scenario == "child progress" ||
            scenario == "trailing stream") {
          expect(reports.single.sessionID, testSessionId);
          expect(reports.single.interruption.errorMessageId, "quota-error");
          expect(
            (reports.single.interruption.reset as PluginQuotaResetKnown).resetAt,
            scenario == "weekly" ? DateTime.utc(2026, 11, 6, 2) : DateTime.utc(2026, 9, 23, 15, 30),
          );
        } else {
          expect(reports, isEmpty);
        }
        process.emit({..._result(), "is_error": true});
        await pump();
        expect(harness.events.whereType<BridgeSseSessionQuotaBlocked>().length, reports.length);
      });
    }

    test("the message of a used-up 5-hour limit reports its own reset time once", () async {
      const text = "You've hit your 5-hour limit · resets 6:20am (Europe/Sofia)";
      const resetsAt = 1798604400;
      unawaited(harness.enqueue("prompt", model: "haiku"));
      final process = await harness.firstProcess;
      await _waitForUserFrames(process, 1);
      process.emit(_replayOf(_userFrames(process).single, uuid: "user-replay"));
      // As Claude Code recorded it on a subscription, without its ids.
      process.emit({
        "type": "assistant",
        "session_id": testSessionId,
        "timestamp": "2026-12-30T02:02:00Z",
        "isApiErrorMessage": true,
        "error": "rate_limit",
        "apiError": "usage_limit_reached",
        "apiErrorParams": {
          "rate_limit_info": {
            "status": "rejected",
            "resetsAt": resetsAt,
            "rateLimitType": "five_hour",
            "overageStatus": "rejected",
            "overageDisabledReason": "org_level_disabled",
            "isUsingOverage": false,
          },
          "limit_kind": "session",
          "plan_limit_line": text,
        },
        "quotaLimits": {
          "status": "rejected",
          "resetsAt": resetsAt,
          "rateLimitType": "five_hour",
          "upgradePaths": ["upgrade_plan", "overage"],
        },
        "message": {
          "id": "quota-error",
          "model": "<synthetic>",
          "stop_reason": "stop_sequence",
          "content": [
            {"type": "text", "text": text},
          ],
        },
      });
      process.emit({..._result(), "is_error": true});
      await harness.waitForIdle();
      await pump();

      final report = harness.events.whereType<BridgeSseSessionQuotaBlocked>().single;
      expect(report.sessionID, testSessionId);
      expect(report.interruption.limitedModel, isNull);
      expect(
        (report.interruption.reset as PluginQuotaResetKnown).resetAt,
        DateTime.fromMillisecondsSinceEpoch(resetsAt * 1000, isUtc: true),
      );
    });

    group("a turn refused with no readable limit", () {
      final soon = DateTime.now().toUtc().add(const Duration(hours: 2));
      final resetsAt = DateTime.utc(soon.year, soon.month, soon.day, soon.hour, soon.minute);

      void rejectLimit(FakeClaudeProcess process, {required String type}) => process.emit({
        "type": "rate_limit_event",
        "session_id": testSessionId,
        "rate_limit_info": {
          "status": "rejected",
          "resetsAt": resetsAt.millisecondsSinceEpoch ~/ 1000,
          "rateLimitType": type,
        },
      });

      /// Refuses the turn of [process]'s last prompt, and gives every report so far.
      Future<List<PluginQuotaInterruption>> refuse(FakeClaudeProcess process, {required String id}) async {
        process.emit(_replayOf(_userFrames(process).last, uuid: "replay-$id"));
        process.emit({
          "type": "assistant",
          "session_id": testSessionId,
          "error": "rate_limit",
          "message": {
            "id": id,
            "content": [
              {"type": "text", "text": "Usage is used up"},
            ],
          },
        });
        process.emit({..._result(), "is_error": true});
        process.emit({..._result(), "is_error": true});
        await harness.waitForIdle();
        await pump();
        return [for (final event in harness.events.whereType<BridgeSseSessionQuotaBlocked>()) event.interruption];
      }

      Future<FakeClaudeProcess> startOnOpus({required String limitType}) async {
        unawaited(harness.enqueue("first", model: "opus"));
        final process = await harness.firstProcess;
        await _waitForUserFrames(process, 1);
        rejectLimit(process, type: limitType);
        return process;
      }

      Future<void> changeToSonnet(FakeClaudeProcess process) async {
        unawaited(harness.enqueue("second", model: "sonnet"));
        final request = await _waitForControlSubtype(process, "set_model");
        process.emitControlResponse(requestId: request.field<String>("request_id"), payload: const {});
        await _waitForUserFrames(process, 2);
      }

      test("is reported once, with the limit of the rate-limit frame before it", () async {
        final process = await startOnOpus(limitType: "seven_day_opus");
        final report = (await refuse(process, id: "first-error")).single;
        expect((report.errorMessageId, report.limitedModel), ("first-error", "Opus"));
        expect((report.reset as PluginQuotaResetKnown).resetAt, resetsAt);
      });

      test("doesn't get the old model's limit after a model change", () async {
        final process = await startOnOpus(limitType: "seven_day_opus");
        expect(await refuse(process, id: "first-error"), hasLength(1));
        await changeToSonnet(process);
        expect(await refuse(process, id: "second-error"), hasLength(1));
      });

      test("keeps the whole login's limit after a model change", () async {
        final process = await startOnOpus(limitType: "five_hour");
        expect(await refuse(process, id: "first-error"), hasLength(1));
        await changeToSonnet(process);
        final report = (await refuse(process, id: "second-error")).last;
        expect((report.errorMessageId, report.limitedModel), ("second-error", null));
        expect((report.reset as PluginQuotaResetKnown).resetAt, resetsAt);
      });

      test("doesn't get the old account's limit after an account change", () async {
        await harness.accountTokens.write(accountId: "account-a", token: "sk-ant-oat01-a");
        final process = await startOnOpus(limitType: "five_hour");
        expect(await refuse(process, id: "first-error"), hasLength(1));
        unawaited(harness.enqueue("second", model: "opus", accountId: "account-a"));
        await _waitForStdinClose(process);
        process.completeStdinClose();
        final next = await harness.processAt(1);
        await _waitForUserFrames(next, 1);
        expect(await refuse(next, id: "second-error"), hasLength(1));
      });
    });

    test("an exit under a steered turn reports one failure for the turn", () async {
      final failures = <({String sessionId, Object cause, bool isSynthetic})>[];
      final subscription = harness.service.turnFailures.listen(failures.add);
      unawaited(harness.enqueue("first", model: "haiku"));
      unawaited(harness.enqueue("second", model: "haiku"));
      final process = await harness.firstProcess;
      await _waitForUserFrames(process, 2);
      process.emit(_replayOf(_userFrames(process)[0], uuid: "replay-first"));
      process.emit(_replayOf(_userFrames(process)[1], uuid: "replay-second"));

      process.exit(1);
      await harness.waitForIdle();
      await subscription.cancel();

      expect(failures, hasLength(1));
    });

    test("a prompt cancelled while the CLI starts stays silent when the start then fails", () async {
      harness.holdInitialize = Completer<void>();
      final failures = <({String sessionId, Object cause, bool isSynthetic})>[];
      final subscription = harness.service.turnFailures.listen(failures.add);
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "control_request");

      expect(harness.service.cancelQueuedPrompt(sessionId: testSessionId, promptId: "prompt-first"), isTrue);
      process.exit(1);
      await harness.waitForIdle();
      await subscription.cancel();

      expect(_userFrames(process), isEmpty);
      expect(failures, isEmpty);
      expect(harness.events.whereType<BridgeSseSessionError>(), isEmpty);
    });

    test("dispatches same-effort prompts as steering input", () async {
      unawaited(harness.enqueue("first", model: "haiku"));
      unawaited(harness.enqueue("second", model: "haiku"));
      final process = await harness.firstProcess;
      await _waitForUserFrames(process, 2);

      expect(_userFrames(process), everyElement(containsPair("priority", "next")));
      process.emit(_replayOf(_userFrames(process)[0], uuid: "replay-first"));
      process.emit(_replayOf(_userFrames(process)[1], uuid: "replay-second"));
      process.emit(_result());
      await harness.waitForIdle();

      expect(_userText(process, 0), "first");
      expect(_userText(process, 1), "second");
    });

    test("waits for a turn boundary before applying selection changes", () async {
      unawaited(harness.enqueue("first", model: "haiku"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(
        harness.enqueue(
          "second",
          model: "sonnet",
          permissionMode: ClaudePermissionMode.plan,
        ),
      );
      await pump();

      expect(_userFrames(process), hasLength(1));
      process.emit(_replayOf(_userFrames(process).single, uuid: "replay-first"));
      process.emit(_result());

      final model = await _waitForControlSubtype(process, "set_model");
      expect(model.field<Map<String, Object?>>("request")["model"], "sonnet");
      process.emitControlResponse(requestId: model.field<String>("request_id"), payload: const {});
      final permission = await _waitForControlSubtype(process, "set_permission_mode");
      expect(permission.field<Map<String, Object?>>("request")["mode"], "plan");
      process.emitControlResponse(requestId: permission.field<String>("request_id"), payload: const {});
      await _waitForUserFrames(process, 2);
      process.emit(_replayOf(_userFrames(process).last, uuid: "replay-second"));
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("turns fast mode on after a fresh launch, before the first turn", () async {
      unawaited(harness.enqueue("first", fastMode: true));
      final process = await harness.firstProcess;

      final fast = await _waitForControlSubtype(process, "apply_flag_settings");
      expect(fast.field<Map<String, Object?>>("request")["settings"], {"fastMode": true});
      expect(_userFrames(process), isEmpty, reason: "the turn waits for the setting to apply");
      process.emitControlResponse(requestId: fast.field<String>("request_id"), payload: const {});
      await _waitForUserFrames(process, 1);
      expect(harness.repository.appliedSelection(sessionId: testSessionId)?.fastMode, isTrue);
      process.emit(_replayOf(_userFrames(process).single, uuid: "replay-first"));
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("sends fast mode only when it changes, at a turn boundary", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(harness.enqueue("second"));
      await _waitForUserFrames(process, 2);
      expect(_controlSubtypes(process), isNot(contains("apply_flag_settings")), reason: "a fresh process starts off");

      unawaited(harness.enqueue("third", fastMode: true));
      await pump();
      expect(
        _controlSubtypes(process),
        isNot(contains("apply_flag_settings")),
        reason: "the running turn keeps its speed",
      );
      process.emit(_replayOf(_userFrames(process)[0], uuid: "replay-first"));
      process.emit(_replayOf(_userFrames(process)[1], uuid: "replay-second"));
      process.emit(_result());

      final fast = await _waitForControlSubtype(process, "apply_flag_settings");
      expect(fast.field<Map<String, Object?>>("request")["settings"], {"fastMode": true});
      process.emitControlResponse(requestId: fast.field<String>("request_id"), payload: const {});
      await _waitForUserFrames(process, 3);
      process.emit(_replayOf(_userFrames(process).last, uuid: "replay-third"));
      process.emit(_result());
      await harness.waitForIdle();

      unawaited(harness.enqueue("fourth", fastMode: true));
      await _waitForUserFrames(process, 4);
      expect(_controlSubtypes(process).where((subtype) => subtype == "apply_flag_settings"), hasLength(1));
      process.emit(_replayOf(_userFrames(process).last, uuid: "replay-fourth"));
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("a rejected fast-mode setting fails the queued turn without writing it", () async {
      unawaited(harness.enqueue("first", fastMode: true));
      final process = await harness.firstProcess;
      final fast = await _waitForControlSubtype(process, "apply_flag_settings");
      process.emitControlError(requestId: fast.field<String>("request_id"), error: "fast mode unavailable");
      await harness.waitForIdle();

      expect(_userFrames(process), isEmpty);
      expect(harness.events.whereType<BridgeSseSessionError>(), hasLength(1));
      expect(harness.service.queuedPrompts(sessionId: testSessionId), isEmpty);
      expect(harness.repository.appliedSelection(sessionId: testSessionId)?.fastMode, isFalse);
    });

    test("a rejected fast-mode setting fails the blocking initial turn's acceptance", () async {
      final acceptance = harness.service.enqueueInitialTurn(
        accountId: null,
        isSynthetic: false,
        sessionId: testSessionId,
        directory: "/tmp/project",
        createNew: true,
        parts: [const PluginPromptPart.text(text: "initial")],
        model: null,
        effort: null,
        permissionMode: null,
        fastMode: true,
      );
      final process = await harness.firstProcess;
      final fast = await _waitForControlSubtype(process, "apply_flag_settings");
      process.emitControlError(requestId: fast.field<String>("request_id"), error: "fast mode unavailable");

      await expectLater(
        acceptance,
        throwsA(isA<ClaudeControlException>().having((error) => error.message, "message", "fast mode unavailable")),
      );
      expect(_userFrames(process), isEmpty);
      await harness.waitForIdle();
    });

    test("abort cancels the running turn and submitted steering input", () async {
      unawaited(harness.enqueue("first", model: "haiku"));
      unawaited(harness.enqueue("second", model: "haiku"));
      final process = await harness.firstProcess;
      await _waitForUserFrames(process, 2);

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      process.emit(_result());
      await harness.waitForIdle();

      expect(_userFrames(process), hasLength(2));
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    // The sandbox repro on CLI 2.1.353: a `priority: next` notice written
    // mid-tool is still queued when a Stop interrupts with `cancel_queued`,
    // and the CLI answers with its uuid under `cancelled`; the model never
    // reads it.
    test("a Sesori prompt the Stop's interrupt cancelled has not reached the agent", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true));
      await _waitForUserFrames(process, 2);
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");
      expect(reached, isNotNull);

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(
        requestId: interrupt.field<String>("request_id"),
        payload: {
          "cancelled": [_userFrames(process)[1].field<String>("uuid")],
          "still_queued": const <String>[],
        },
      );
      process.emit(_result());
      await abort;
      await harness.waitForIdle();

      expect(await reached, PluginSesoriPromptReach.dropped);
      await pump();
      final removed = harness.events.whereType<BridgeSseMessageRemoved>().single;
      expect(removed.messageID, _userFrames(process)[1].field<String>("uuid"), reason: "its resend is the only row");
      expect(removed.isUnreadNotice, isTrue);
    });

    for (final (label, createNew) in [("starts", true), ("resumes", false)]) {
      test("a Sesori prompt a Stop catches while its process $label has not reached the agent", () async {
        harness.holdInitialize = Completer<void>();
        await harness.enqueue("notice", promptId: "notice-1", isSynthetic: true, createNew: createNew);
        final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");
        final process = await harness.firstProcess;
        await waitForFrame(process, "control_request");

        await harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
        harness.holdInitialize?.complete();
        await harness.waitForIdle();

        expect(_userFrames(process), isEmpty);
        expect(await reached, PluginSesoriPromptReach.dropped);
      });
    }

    test("a prompt the bridge keeps goes out only once the bridge allows it", () async {
      final hold = RecordingPromptHold();
      final gate = hold.gateHandOvers();
      harness.service.takePromptHold(promptId: "prompt-1", hold: hold);
      await harness.enqueue("first", promptId: "prompt-1");
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "prompt-1");
      final process = await harness.firstProcess;
      await waitForFrame(process, "control_request");
      await pumpEventQueue();
      expect(hold.handOvers, 1);
      expect(_userFrames(process), isEmpty);

      gate.complete();
      await waitForFrame(process, "user");
      process.emit(_result());
      await harness.waitForIdle();
      expect(await reached, PluginSesoriPromptReach.read);
      expect(hold.handOvers, 1);
    });

    test("a prompt the bridge does not let out is dropped, and the next one goes out", () async {
      harness.service.takePromptHold(promptId: "prompt-1", hold: RecordingPromptHold(allows: false));
      await harness.enqueue("first", promptId: "prompt-1");
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "prompt-1");
      expect(await reached, PluginSesoriPromptReach.dropped);
      expect(harness.service.queuedPrompts(sessionId: testSessionId), isEmpty);

      unawaited(harness.enqueue("second"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      expect(_userFrames(process), hasLength(1));
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("a prompt the bridge keeps is uncertain when the CLI ends without saying it read it", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      harness.service.takePromptHold(promptId: "prompt-2", hold: RecordingPromptHold());
      await harness.enqueue("second", promptId: "prompt-2");
      await _waitForUserFrames(process, 2);
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "prompt-2");
      process.exit(1);
      await harness.waitForIdle();
      expect(await reached, PluginSesoriPromptReach.uncertain);
    });

    test("a command behind the running turn is not handed over while it waits", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      final hold = RecordingPromptHold();
      harness.service.takePromptHold(promptId: "prompt-2", hold: hold);
      await harness.enqueue("/compact", promptId: "prompt-2", command: "compact");
      await pumpEventQueue();
      expect(hold.handOvers, 0);

      process.emit(_result());
      await _waitForUserFrames(process, 2);
      expect(hold.handOvers, 1);
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("a user's prompt answers whether it reached the agent too", () async {
      harness.holdInitialize = Completer<void>();
      await harness.enqueue("waiting", promptId: "prompt-1", createNew: true);
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "prompt-1");
      final process = await harness.firstProcess;
      await waitForFrame(process, "control_request");

      await harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      harness.holdInitialize?.complete();
      await harness.waitForIdle();

      expect(_userFrames(process), isEmpty);
      expect(await reached, PluginSesoriPromptReach.dropped);
    });

    test("a Sesori prompt the interrupt left queued counts as reached, so it is not sent twice", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true));
      await _waitForUserFrames(process, 2);
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(
        requestId: interrupt.field<String>("request_id"),
        payload: {
          "cancelled": const <String>[],
          "still_queued": [_userFrames(process)[1].field<String>("uuid")],
        },
      );
      process.emit(_result());
      await abort;
      await harness.waitForIdle();

      expect(await reached, PluginSesoriPromptReach.read);
      expect(harness.events.whereType<BridgeSseMessageRemoved>(), isEmpty);
    });

    test("a Sesori prompt steered into a running turn reaches the agent at the CLI's echo", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true));
      await _waitForUserFrames(process, 2);
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");
      var settled = false;
      unawaited(reached?.then((_) => settled = true));
      await pump();
      expect(settled, isFalse);

      final frame = _userFrames(process)[1];
      process.emit({
        "type": "user",
        "message": frame.field<Map<String, Object?>>("message"),
        "session_id": testSessionId,
        "parent_tool_use_id": null,
        "uuid": frame.field<String>("uuid"),
        "isReplay": true,
      });

      expect(await reached, PluginSesoriPromptReach.read);
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("a Sesori prompt that starts a turn reached the agent at once", () async {
      unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true));
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      expect(await reached, PluginSesoriPromptReach.read);
      expect(harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1"), isNull);
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("a Sesori prompt a Stop drops before its dispatch has not reached the agent", () async {
      unawaited(harness.enqueue("first", model: "haiku"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      // A model change waits for the turn boundary, so the notice is still queued.
      unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true, model: "sonnet"));
      await pump();
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      process.emit(_result());
      await abort;
      await harness.waitForIdle();

      expect(_userFrames(process), hasLength(1));
      expect(await reached, PluginSesoriPromptReach.dropped);
    });

    for (final (label, createNew) in [("start", true), ("resume", false)]) {
      test("a Sesori prompt whose process failed to $label never reached the CLI", () async {
        harness.failInitializes = 1;
        unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true, createNew: createNew));
        final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");
        expect(reached, isNotNull);
        final process = await harness.firstProcess;
        await harness.waitForIdle();

        expect(_userFrames(process), isEmpty);
        expect(await reached, PluginSesoriPromptReach.failed);
        expect(
          harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1"),
          isNull,
          reason: "asked once it failed, it says nothing, so the bridge takes it at acceptance",
        );

        // The next send starts a working process; the bridge's resend is read.
        unawaited(harness.enqueue("notice", promptId: "notice-2", isSynthetic: true, createNew: createNew));
        final resent = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-2");
        final next = await harness.processAt(1);
        await waitForFrame(next, "user");
        expect(await resent, PluginSesoriPromptReach.read);
        next.emit(_result());
        await harness.waitForIdle();
      });
    }

    test("a Sesori prompt behind the running turn never reached the CLI when the process exits", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true));
      await _waitForUserFrames(process, 2);
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");

      process.exit(1);
      await harness.waitForIdle();

      expect(await reached, PluginSesoriPromptReach.failed);
      expect(
        harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1"),
        isNull,
        reason: "asked once it failed, it says nothing, so the bridge takes it at acceptance",
      );
      await pump();
      final removed = harness.events.whereType<BridgeSseMessageRemoved>().single;
      expect(removed.messageID, _userFrames(process)[1].field<String>("uuid"), reason: "its resend is the only row");
    });

    test("a Sesori prompt that started a turn stays read when the process exits mid-turn", () async {
      unawaited(harness.enqueue("notice", promptId: "notice-1", isSynthetic: true));
      final reached = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "notice-1");
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      process.exit(1);
      await harness.waitForIdle();

      expect(await reached, PluginSesoriPromptReach.read);
    });

    test("a turn that ends while a stop waits for it goes idle once", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await pump();
      process.emit(_result());
      await abort;
      await harness.waitForIdle();
      await pump();

      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
    });

    test("holds a prompt accepted during abort for a fresh process", () async {
      unawaited(harness.enqueue("first"));
      final first = await harness.firstProcess;
      await waitForFrame(first, "user");
      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(first, "interrupt");

      unawaited(harness.enqueue("second"));
      await pump();

      expect(_userFrames(first), hasLength(1));
      first.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      final second = await harness.processAt(1);
      await waitForFrame(second, "user");

      expect(_userText(second, 0), "second");
      second.emit(_result());
      await harness.waitForIdle();
    });

    test("next turn resumes in a fresh process after abort", () async {
      unawaited(harness.enqueue("first", model: "haiku"));
      final first = await harness.firstProcess;
      await waitForFrame(first, "user");

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(first, "interrupt");
      first.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      await harness.waitForIdle();

      unawaited(harness.enqueue("second", model: "haiku"));
      final second = await harness.processAt(1);
      await waitForFrame(second, "user");

      expect(harness.specs.last.launch, isA<ClaudeResumedSession>());
      expect(_userText(second, 0), "second");
    });

    // The step 7 sandbox: a resumed process records the model its first
    // reply names; a prompt that names none keeps it.
    test("a prompt with no model steers into a resumed session's turn without switching its model", () async {
      unawaited(harness.enqueue("first"));
      final first = await harness.firstProcess;
      await waitForFrame(first, "user");
      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(first, "interrupt");
      first.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      await harness.waitForIdle();

      unawaited(harness.enqueue("second"));
      final second = await harness.processAt(1);
      await waitForFrame(second, "user");
      expect(harness.specs.last.launch, isA<ClaudeResumedSession>());
      second.emit({
        "type": "assistant",
        "session_id": testSessionId,
        "message": {
          "id": "msg-resumed",
          "model": "claude-opus-4-7",
          "content": [
            {"type": "text", "text": "Working"},
          ],
        },
      });
      await pump();

      unawaited(harness.enqueue("notice", isSynthetic: true));
      await _waitForUserFrames(second, 2);

      expect(_userFrames(second)[1]["priority"], "next");
      expect(_controlSubtypes(second), isNot(contains("set_model")));
      second.emit(_result());
      await harness.waitForIdle();
    });

    test("abort tears down the process when interrupt fails", () async {
      await harness.dispose();
      harness = _ServiceHarness(failInterrupt: true);
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      await harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      await harness.waitForIdle();

      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("interruptActiveWork aborts and waits for active sessions within its budget", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      var ended = false;
      final interruption = harness.service
          .interruptActiveWork(budget: const Duration(seconds: 1))
          .whenComplete(() => ended = true);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      // The CLI writes the reply's text so far only after its acknowledgement.
      await pumpEventQueue();
      expect(ended, isFalse);
      process.emit(_result());

      expect(await interruption, {testSessionId});
      expect(harness.service.currentWorkState, PluginWorkState.idle);
    });

    test("interruptActiveWork ends a process with a running sub-agent without interrupting it", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      await pump();

      expect(await harness.service.interruptActiveWork(budget: const Duration(seconds: 1)), {testSessionId});

      expect(
        process.written.where((frame) => frame["type"] == "control_request").map((frame) => frame["request"]),
        everyElement(isNot(containsPair("subtype", "interrupt"))),
      );
      expect(process.killed, isTrue);
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      expect(harness.service.currentWorkState, PluginWorkState.idle);
      expect(harness.events.whereType<BridgeSseSessionError>(), isEmpty);
    });

    test("a Stop still interrupts a running sub-agent", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      await pump();

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      process.emit(_result());

      expect(await abort, isA<PluginAbortAccepted>());
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("routes control asks and clears them when the process exits", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit({
        "type": "control_request",
        "request_id": "permission-1",
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "Write",
          "input": {"file_path": "a.dart"},
        },
      });
      await pump();
      expect(harness.approvals.pendingPermissionsForSession(sessionId: testSessionId), hasLength(1));
      expect(
        harness.service.getSessionReadiness(sessionId: testSessionId, sessionExists: true),
        PluginSessionReadiness.awaitingInput,
      );

      process.exit(1);
      await harness.waitForIdle();

      expect(harness.approvals.pendingPermissionsForSession(sessionId: testSessionId), isEmpty);
      expect(harness.events.whereType<BridgeSseSessionError>(), hasLength(1));
    });

    test("retires an ask the CLI withdraws without answering it", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit({
        "type": "control_request",
        "request_id": "permission-1",
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "Write",
          "input": {"file_path": "a.dart"},
        },
      });
      await pump();
      final pending = harness.approvals.pendingPermissionsForSession(sessionId: testSessionId).single;

      process.emit({"type": "control_cancel_request", "request_id": "permission-1"});
      await pump();

      expect(harness.approvals.pendingPermissionsForSession(sessionId: testSessionId), isEmpty);
      expect(
        harness.events.whereType<BridgeSsePermissionReplied>().single.requestID,
        pending.id,
      );
      expect(
        process.written.where((frame) => frame["type"] == "control_response"),
        isEmpty,
      );
    });

    test("reaps an idle process and transparently resumes the next turn", () async {
      unawaited(harness.enqueue("first", model: "haiku"));
      final first = await harness.firstProcess;
      await waitForFrame(first, "user");
      first.emit({
        "type": "control_request",
        "request_id": "permission-1",
        "session_id": testSessionId,
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "Write",
          "input": {"file_path": "a.dart"},
          "permission_suggestions": [
            {
              "type": "addRules",
              "destination": "session",
              "behavior": "allow",
              "rules": [
                {"toolName": "Write"},
              ],
            },
          ],
        },
      });
      await pump();
      expect(harness.approvals.replyPermission(id: "br-1", reply: PluginPermissionReply.always), isTrue);
      first.emit(_result());
      await harness.waitForIdle();

      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);

      unawaited(harness.enqueue("second", model: "haiku"));
      final second = await harness.processAt(1);
      await waitForFrame(second, "user");

      expect(harness.specs.last.launch, isA<ClaudeResumedSession>());
      expect(harness.specs.last.model, "haiku");
      expect(harness.specs.last.allowedTools, ["Write"]);
    });

    test("a process resumed after Always on a file edit starts in accept-edits", () async {
      unawaited(harness.enqueue("first", permissionMode: ClaudePermissionMode.standard));
      final first = await harness.firstProcess;
      await waitForFrame(first, "user");
      expect(harness.specs.first.arguments, containsAllInOrder(["--permission-mode", "manual"]));
      first.emit({
        "type": "control_request",
        "request_id": "permission-1",
        "session_id": testSessionId,
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "Write",
          "input": {"file_path": "a.dart"},
          "permission_suggestions": [
            {"type": "setMode", "mode": "acceptEdits", "destination": "session"},
          ],
        },
      });
      await pump();
      expect(harness.approvals.replyPermission(id: "br-1", reply: PluginPermissionReply.always), isTrue);
      first.emit(_result());
      await harness.waitForIdle();

      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);

      unawaited(harness.enqueue("second", permissionMode: ClaudePermissionMode.standard));
      final second = await harness.processAt(1);
      await waitForFrame(second, "user");

      expect(harness.specs.last.arguments, containsAllInOrder(["--permission-mode", "acceptEdits"]));
      expect(
        second.written.where(
          (frame) => switch (frame["request"]) {
            {"subtype": "set_permission_mode"} => true,
            _ => false,
          },
        ),
        isEmpty,
      );
    });

    test("a release ends an idle process at once, and the next turn resumes it afresh", () async {
      unawaited(harness.enqueue("first"));
      final first = await harness.firstProcess;
      await waitForFrame(first, "user");
      first.emit(_result());
      await harness.waitForIdle();

      expect(await harness.service.releaseProcess(sessionId: testSessionId), PluginSessionRelease.released);
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      // Nothing left to release.
      expect(await harness.service.releaseProcess(sessionId: testSessionId), PluginSessionRelease.notHeld);

      unawaited(harness.enqueue("second"));
      final second = await harness.processAt(1);
      await waitForFrame(second, "user");
      expect(harness.specs.last.launch, isA<ClaudeResumedSession>());
    });

    test("a release keeps a process that runs a turn or waits for a ScheduleWakeup", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      expect(await harness.service.releaseProcess(sessionId: testSessionId), PluginSessionRelease.kept);
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);

      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();
      expect(await harness.service.releaseProcess(sessionId: testSessionId), PluginSessionRelease.kept);
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
    });

    test("aborting an idle session preserves its scheduled reap", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_result());
      await harness.waitForIdle();

      await harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      harness.clock.elapse();
      await pump();

      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("concurrent disposal waits for an in-flight idle teardown", () async {
      await harness.dispose();
      harness = _ServiceHarness(stdinCloseCompletes: false);
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_result());
      await harness.waitForIdle();
      harness.clock.elapse();
      await _waitForStdinClose(process);

      final first = harness.service.dispose();
      final second = harness.service.dispose();
      var completed = false;
      unawaited(first.then((_) => completed = true));
      await pump();

      expect(identical(first, second), isTrue);
      expect(completed, isFalse);
      process.completeStdinClose();
      await first;
      expect(completed, isTrue);
    });

    test("defers the idle reap while a ScheduleWakeup is pending", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();

      harness.clock.elapse();
      await pump();

      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
      expect(
        harness.service.getSessionReadiness(sessionId: testSessionId, sessionExists: true),
        PluginSessionReadiness.queued,
      );
    });

    test("reaps a process whose wakeup is one idle timeout stale", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: -100000));
      process.emit(_result());
      await harness.waitForIdle();

      harness.clock.elapse();
      await pump();

      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("surfaces a CLI self-started wakeup turn as busy and idle again on its result", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();
      harness.events.clear();

      // The wakeup fires: the CLI streams a turn the bridge never enqueued.
      process.emit(_assistantTextFrame(text: "waking up"));
      await harness.waitForBusy();

      expect(harness.service.currentWorkState, PluginWorkState.busy);
      expect(await _status(harness), isA<PluginSessionStatusBusy>());
      expect(harness.events.whereType<BridgeSseSessionStatus>(), isNotEmpty);

      process.emit(_result());
      await harness.waitForIdle();

      expect(await _status(harness), isA<PluginSessionStatusIdle>());
      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));

      // The finished self-started turn cleared the wakeup and rearmed the reap.
      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("classifies a prompt during a self-started wakeup as steering", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();
      process.emit(_assistantTextFrame(text: "waking up"));
      await harness.waitForBusy();
      final dispatches = <ClaudeTurnDispatched>[];
      final subscription = harness.service.dispatches.listen(dispatches.add);

      unawaited(harness.enqueue("steer"));
      await _waitForUserFrames(process, 2);

      expect(dispatches.single.isSteering, isTrue);
      process.emit(_replayOf(_userFrames(process).last, uuid: "replay-steer"));
      process.emit(_result());
      await harness.waitForIdle();
      await subscription.cancel();
    });

    test("holds a command until a self-started wakeup finishes", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();
      process.emit(_assistantTextFrame(text: "waking up"));
      await harness.waitForBusy();

      unawaited(harness.enqueue("command", command: "review"));
      await pump();

      expect(_userFrames(process), hasLength(1));
      process.emit(_result());
      await _waitForUserFrames(process, 2);
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("abort interrupts a self-started wakeup turn", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();

      process.emit(_assistantTextFrame(text: "waking up"));
      await harness.waitForBusy();

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await pump();

      // The Stop waits for the interrupted turn to end, so its interrupt
      // record reaches the bridge before the process goes.
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
      process.emit(_result());
      await abort;
      await harness.waitForIdle();

      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      expect(harness.service.currentWorkState, PluginWorkState.idle);
    });

    test("a ScheduleWakeup stop call clears the pending wakeup", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();

      // The fired turn ends the loop: ScheduleWakeup({stop: true}) then result.
      process.emit(_scheduleWakeupStopFrame());
      await harness.waitForBusy();
      process.emit(_result());
      await harness.waitForIdle();

      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("rearms the idle timeout immediately when settings change", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_result());
      await harness.waitForIdle();

      expect(harness.clock.delays, [const Duration(minutes: 5)]);

      harness.idleTimeout = null;
      harness.idleTimeoutChanges.add(null);
      await pump();
      harness.clock.elapseAt(index: 0);
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);

      harness.idleTimeout = const Duration(minutes: 1);
      harness.idleTimeoutChanges.add(harness.idleTimeout);
      await pump();
      expect(harness.clock.delays, [
        const Duration(minutes: 5),
        const Duration(minutes: 1),
      ]);

      harness.clock.elapseAt(index: 1);
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("a process exit clears the pending wakeup", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_scheduleWakeupFrame(delaySeconds: 600));
      process.emit(_result());
      await harness.waitForIdle();

      process.exit(0);
      await pump();

      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("accepts a steering send at enqueue while a turn is running", () async {
      unawaited(harness.enqueue("first", model: "haiku"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      var accepted = false;
      unawaited(harness.enqueue("second", model: "haiku").then((_) => accepted = true));
      await pump();

      expect(accepted, isTrue, reason: "acceptance must not wait for the running turn");
      await _waitForUserFrames(process, 2);
      expect(_userFrames(process).last["priority"], "next");
    });

    test("exposes queued entries until dispatch settles and emits full-list updates", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(harness.enqueue("second"));
      await pump();

      // The prompt is listed before busy, so a client never shows work without it.
      expect(
        harness.events
            .where((event) => event is BridgeSseQueuedPromptsUpdated || event is BridgeSseSessionStatus)
            .first,
        isA<BridgeSseQueuedPromptsUpdated>(),
      );
      expect(
        harness.service.queuedPrompts(sessionId: testSessionId).map((prompt) => prompt.id),
        ["prompt-first", "prompt-second"],
      );
      final updates = harness.events.whereType<BridgeSseQueuedPromptsUpdated>().toList();
      expect(updates.last.prompts.map((prompt) => prompt.id), ["prompt-first", "prompt-second"]);

      await _waitForUserFrames(process, 2);
      process.emit(_replayOf(_userFrames(process)[0], uuid: "replay-first"));
      process.emit(_replayOf(_userFrames(process)[1], uuid: "replay-second"));
      process.emit(_result());
      await harness.waitForIdle();

      expect(harness.service.queuedPrompts(sessionId: testSessionId), isEmpty);
      final finalUpdate = harness.events.whereType<BridgeSseQueuedPromptsUpdated>().last;
      expect(finalUpdate.prompts, isEmpty);
    });

    test("cancels a pending entry before dispatch and refuses a dispatched one", () async {
      unawaited(harness.enqueue("first"));
      unawaited(harness.enqueue("second"));

      expect(
        harness.service.cancelQueuedPrompt(sessionId: testSessionId, promptId: "prompt-second"),
        isTrue,
      );
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      expect(
        harness.service.cancelQueuedPrompt(sessionId: testSessionId, promptId: "prompt-first"),
        isFalse,
        reason: "the dispatched running turn is governed by abort, not cancel",
      );
      expect(
        harness.service.queuedPrompts(sessionId: testSessionId).single.dispatchState,
        PluginQueuedPromptDispatchState.dispatched,
      );
      await pump();
      expect(
        harness.events.whereType<BridgeSseQueuedPromptsUpdated>().last.prompts.single.dispatchState,
        PluginQueuedPromptDispatchState.dispatched,
      );

      expect(
        harness.service.queuedPrompts(sessionId: testSessionId).map((prompt) => prompt.id),
        ["prompt-first"],
      );

      process.emit(_result());
      await harness.waitForIdle();

      expect(_userFrames(process), hasLength(1), reason: "the cancelled turn must never dispatch");
    });

    test("publishes typed command dispatch before queue consumption", () async {
      final dispatches = <ClaudeTurnDispatched>[];
      final subscription = harness.service.dispatches.listen(dispatches.add);
      unawaited(harness.enqueue("run-command", command: "review"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      await pump();

      expect(dispatches.single.command, "review");
      expect(dispatches.single.isSteering, isFalse);
      expect(harness.service.queuedPrompts(sessionId: testSessionId), hasLength(1));
      harness.service.consumeQueuedPrompt(sessionId: testSessionId, promptId: "prompt-run-command");
      process.emit(_result());
      await harness.waitForIdle();
      await subscription.cancel();
    });

    test("consumeQueuedPrompt removes the echoed entry", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      expect(harness.service.queuedPrompts(sessionId: testSessionId), hasLength(1));

      harness.service.consumeQueuedPrompt(sessionId: testSessionId, promptId: "prompt-first");

      expect(harness.service.queuedPrompts(sessionId: testSessionId), isEmpty);
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("abort clears queued entries and announces the empty queue", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      unawaited(harness.enqueue("second"));
      await pump();

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      process.emit(_result());
      await harness.waitForIdle();

      expect(harness.service.queuedPrompts(sessionId: testSessionId), isEmpty);
      expect(harness.events.whereType<BridgeSseQueuedPromptsUpdated>().last.prompts, isEmpty);
      expect(_userFrames(process), hasLength(2));
    });

    test("a turn settling after deleteSession publishes no queue update", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");

      await harness.service.deleteSession(sessionId: testSessionId);
      final eventCountAfterDelete = harness.events.length;
      process.emit(_result());
      await pump();
      await pump();

      final lateEvents = harness.events.skip(eventCountAfterDelete);
      expect(lateEvents.whereType<BridgeSseQueuedPromptsUpdated>(), isEmpty);
    });

    test("blocking initial turn completes acceptance only at dispatch", () async {
      var accepted = false;
      final acceptance = harness.service
          .enqueueInitialTurn(
            accountId: null,
            isSynthetic: false,
            sessionId: testSessionId,
            directory: "/tmp/project",
            createNew: true,
            parts: [const PluginPromptPart.text(text: "initial")],
            model: null,
            effort: null,
            permissionMode: null,
            fastMode: false,
          )
          .then((_) => accepted = true);
      await pump();
      expect(accepted, isFalse, reason: "acceptance waits for the spawn and stdin write");

      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      await acceptance;
      expect(accepted, isTrue);
      process.emit(_result());
      await harness.waitForIdle();
    });

    test("a running background task keeps the session busy past its turn until the wake-up turn settles", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();

      expect(harness.service.currentWorkState, PluginWorkState.busy);
      expect(await _status(harness), isA<PluginSessionStatusBusy>());
      expect(harness.events.whereType<BridgeSseSessionIdle>(), isEmpty);
      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);

      // The notification itself opens the wake-up turn: no transient idle.
      process.emit(_taskNotificationFrame());
      await pump();
      expect(harness.service.currentWorkState, PluginWorkState.busy);
      expect(harness.events.whereType<BridgeSseSessionIdle>(), isEmpty);

      process.emit(_assistantTextFrame(text: "Agent completed with result: hi"));
      process.emit(_result());
      await harness.waitForIdle();

      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("a shell left running ends its turn idle and keeps the process until its wake-up turn settles", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_shellStartedFrame());
      process.emit(_result());
      await pump();

      // The reply is done, but a plugin stop or the idle reap would kill the shell.
      expect(await _status(harness), isA<PluginSessionStatusIdle>());
      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      expect(
        harness.service.getSessionReadiness(sessionId: testSessionId, sessionExists: true),
        PluginSessionReadiness.idle,
      );
      expect(harness.service.currentWorkState, PluginWorkState.busy);
      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);

      // The shell's exit wakes the agent into a turn of its own.
      process.emit(_shellNotificationFrame(status: "completed"));
      await pump();
      expect(await _status(harness), isA<PluginSessionStatusBusy>());
      process.emit(_assistantTextFrame(text: "The server exited."));
      process.emit(_result());
      await harness.waitForIdle();

      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(2));
      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("a shell stopped after its turn ended does not end that turn again", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_shellStartedFrame());
      process.emit(_result());
      await pump();

      process.emit(_shellNotificationFrame(status: "stopped"));
      await harness.waitForIdle();

      expect(await _status(harness), isA<PluginSessionStatusIdle>());
      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      harness.clock.elapse();
      await pump();
      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
    });

    test("a prompt sent while only a shell runs dispatches at once as a new turn", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_shellStartedFrame());
      process.emit(_result());
      await pump();
      final dispatches = <ClaudeTurnDispatched>[];
      final subscription = harness.service.dispatches.listen(dispatches.add);

      unawaited(harness.enqueue("second"));
      await _waitForUserFrames(process, 2);

      expect(dispatches.single.isSteering, isFalse);
      expect(await _status(harness), isA<PluginSessionStatusBusy>());
      process.emit(_replayOf(_userFrames(process).last, uuid: "replay-second"));
      process.emit(_result());
      await pump();

      expect(await _status(harness), isA<PluginSessionStatusIdle>());
      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(2));
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
      await subscription.cancel();
    });

    test("abort stops a shell left running after its turn", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_shellStartedFrame());
      process.emit(_result());
      await pump();

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      await harness.waitForIdle();

      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
    });

    test("a sub-agent's own shell task does not report the main agent running", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();
      process.emit({
        "type": "system",
        "subtype": "task_started",
        "session_id": testSessionId,
        "task_id": "sub-agent-shell",
        "tool_use_id": "toolu-sub-agent-bash",
        "description": "Run the build",
        "task_type": "local_bash",
        "owned_by_subagent": true,
        "is_backgrounded": false,
        "parent_task_id": "agent-task-1",
      });
      await pump();

      expect(harness.service.isMainAgentRunning(sessionId: testSessionId), isFalse);
      expect(await _status(harness), isA<PluginSessionStatusBusy>());

      // The shell outlives its sub-agent and keeps the process resident.
      process.emit(_taskNotificationFrame());
      await pump();
      harness.clock.elapse();
      await pump();
      expect(await _status(harness), isA<PluginSessionStatusBusy>());
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
    });

    test("a sub-agent's own shell finishing opens no main-agent turn", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();
      process.emit({
        "type": "system",
        "subtype": "task_started",
        "session_id": testSessionId,
        "task_id": "sub-agent-shell",
        "tool_use_id": "toolu-sub-agent-bash",
        "description": "Run the build",
        "task_type": "local_bash",
        "owned_by_subagent": true,
        "is_backgrounded": true,
        "parent_task_id": "agent-task-1",
      });
      await pump();

      // The sub-agent receives the notification; the main agent stays idle.
      process.emit({
        "type": "system",
        "subtype": "task_notification",
        "session_id": testSessionId,
        "task_id": "sub-agent-shell",
        "tool_use_id": "toolu-sub-agent-bash",
        "status": "completed",
        "summary": "Background command finished",
      });
      await pump();

      expect(harness.service.isMainAgentRunning(sessionId: testSessionId), isFalse);
      expect(await _status(harness), isA<PluginSessionStatusBusy>(), reason: "the sub-agent still runs");
      expect(harness.service.currentWorkState, PluginWorkState.busy);
    });

    test("a sub-agent's own shell finishing through a <task-notification> opens no main-agent turn", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();
      process.emit({
        "type": "system",
        "subtype": "task_started",
        "session_id": testSessionId,
        "task_id": "sub-agent-shell",
        "tool_use_id": "toolu-sub-agent-bash",
        "description": "Run the build",
        "task_type": "local_bash",
        "owned_by_subagent": true,
        "is_backgrounded": true,
        "parent_task_id": "agent-task-1",
      });
      await pump();

      process.emit({
        "type": "user",
        "session_id": testSessionId,
        "message": {
          "role": "user",
          "content":
              "<task-notification>\n<task-id>sub-agent-shell</task-id>\n<tool-use-id>toolu-sub-agent-bash</tool-use-id>\n"
              "<status>completed</status>\n<summary>Background command finished</summary>\n</task-notification>",
        },
      });
      await pump();

      expect(harness.service.isMainAgentRunning(sessionId: testSessionId), isFalse);
      expect(await _status(harness), isA<PluginSessionStatusBusy>(), reason: "the sub-agent still runs");
    });

    test("a background sub-agent's permission asks leave the main agent idle through its tool calls", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();

      for (final step in [1, 2]) {
        process.emit({
          ..._assistantFrame(
            content: [
              {
                "type": "tool_use",
                "id": "toolu-sub-agent-bash-$step",
                "name": "Bash",
                "input": {"command": "make step$step"},
              },
            ],
          ),
          "parent_tool_use_id": "toolu-agent",
        });
        process.emit({
          "type": "control_request",
          "request_id": "permission-$step",
          "session_id": testSessionId,
          "request": {
            "subtype": "can_use_tool",
            "tool_name": "Bash",
            "input": {"command": "make step$step"},
            "tool_use_id": "toolu-sub-agent-bash-$step",
            "agent_id": "agent-task-1",
          },
        });
        await pump();
        // As the bridge's YOLO auto-approval answers it, before any client sees it.
        expect(harness.approvals.replyPermission(id: "br-$step", reply: PluginPermissionReply.once), isTrue);
        process.emit({
          "type": "system",
          "subtype": "task_started",
          "session_id": testSessionId,
          "task_id": "sub-agent-shell-$step",
          "tool_use_id": "toolu-sub-agent-bash-$step",
          "description": "Run step $step",
          "task_type": "local_bash",
          "owned_by_subagent": true,
          "is_backgrounded": false,
          "parent_task_id": "agent-task-1",
        });
        process.emit({
          "type": "system",
          "subtype": "task_notification",
          "session_id": testSessionId,
          "task_id": "sub-agent-shell-$step",
          "tool_use_id": "toolu-sub-agent-bash-$step",
          "status": "completed",
          "summary": "Run step $step",
        });
        await pump();

        expect(harness.service.isMainAgentRunning(sessionId: testSessionId), isFalse, reason: "after step $step");
        expect(await _status(harness), isA<PluginSessionStatusBusy>(), reason: "the sub-agent still runs");
      }

      // The sub-agent's own completion opens the main agent's wake-up turn.
      process.emit(_taskNotificationFrame());
      await pump();
      expect(harness.service.isMainAgentRunning(sessionId: testSessionId), isTrue);
    });

    test("a forwarded sub-agent frame after the root result does not open a root turn", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_result());
      await harness.waitForIdle();

      process.emit({..._assistantTextFrame(text: "child output"), "parent_tool_use_id": "toolu-agent"});
      await pump();

      expect(harness.service.currentWorkState, PluginWorkState.idle);
      expect(await _status(harness), isA<PluginSessionStatusIdle>());
    });

    test("a process exit cancels the running tasks it hosted and settles idle", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();
      expect(harness.service.currentWorkState, PluginWorkState.busy);

      process.exit(1);
      await harness.waitForIdle();

      expect(await _status(harness), isA<PluginSessionStatusIdle>());
      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
    });

    test("abort tears down a session whose only work is a background task", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      await harness.waitForIdle();

      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      expect(await _status(harness), isA<PluginSessionStatusIdle>());
    });

    test("a confirm stop is refused with the sub-agent count while sub-agents run, with no side effect", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      await pump();

      final midTurn = await harness.service.abort(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.confirm,
      );
      process.emit(_result());
      await pump();
      final afterTurn = await harness.service.abort(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.confirm,
      );

      expect(
        midTurn,
        isA<PluginAbortRejectedSubAgentsRunning>()
            .having((r) => r.runningSubAgentCount, "count", 1)
            .having((r) => r.mainAgentRunning, "main", isTrue),
      );
      expect(afterTurn, isA<PluginAbortRejectedSubAgentsRunning>().having((r) => r.mainAgentRunning, "main", isFalse));
      expect(
        process.written.any(
          (frame) =>
              frame["type"] == "control_request" &&
              frame.field<Map<String, Object?>>("request")["subtype"] == "interrupt",
        ),
        isFalse,
      );
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
      expect(harness.service.currentWorkState, PluginWorkState.busy);
    });

    test("a keep stop during a live main turn is refused: the CLI interrupt would kill the sub-agents", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      await pump();

      final result = await harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.keep);

      expect(result, isA<PluginAbortRejectedSubAgentsRunning>().having((r) => r.mainAgentRunning, "main", isTrue));
      expect(_controlSubtypes(process), isNot(contains("interrupt")));
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
    });

    test("a keep stop with an idle main agent interrupts nothing and keeps the sub-agent running", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();

      final result = await harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.keep);

      expect(result, isA<PluginAbortAccepted>().having((r) => r.workKept, "kept", isTrue));
      expect(_controlSubtypes(process), isNot(contains("interrupt")));
      expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
      expect(harness.service.currentWorkState, PluginWorkState.busy);
    });

    test("a stopped task notification settles the session instead of opening a wake-up turn", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();
      expect(harness.service.currentWorkState, PluginWorkState.busy);

      process.emit({..._taskNotificationFrame(), "status": "stopped"});
      await pump();

      // The task is gone and nothing else runs: idle is settled now, and the
      // abort must not hang either.
      expect(await _status(harness), isA<PluginSessionStatusIdle>());
      expect(harness.service.currentWorkState, PluginWorkState.idle);
      expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      expect(await abort.timeout(const Duration(seconds: 2)), isA<PluginAbortAccepted>());
    });

    for (final isSynthetic in [false, true]) {
      test("a resumed process's notice of an unfinished task does not settle the "
          "${isSynthetic ? "synthetic " : ""}prompt dispatched behind it", () async {
        unawaited(harness.enqueue("first", isSynthetic: isSynthetic));
        final process = await harness.firstProcess;
        await waitForFrame(process, "user");

        // A resumed CLI closes a background task the transcript left unfinished
        // and ends that notification with a result of its own, after the
        // handshake but before it reads the prompt.
        process.emit(_unfinishedAtResumeFrame());
        process.emit(_initFrame());
        process.emit(_taskNotificationResult());
        await pump();

        expect(harness.service.currentWorkState, PluginWorkState.busy);
        expect(harness.events.whereType<BridgeSseSessionIdle>(), isEmpty);

        final written = _userFrames(process).single;
        process.emit(_replayOf(written, uuid: written.field<String>("uuid")));
        process.emit(_assistantTextFrame(text: "hi"));
        process.emit(_result());
        await harness.waitForIdle();

        expect(harness.events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      });
    }

    test("a stop tears the process down and cancels its tasks; keep with no tasks does the same", () async {
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_taskStartedFrame());
      process.emit(_result());
      await pump();

      final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
      final interrupt = await _waitForControlSubtype(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      expect(await abort, isA<PluginAbortAccepted>());
      await harness.waitForIdle();

      expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      expect(await _status(harness), isA<PluginSessionStatusIdle>());
    });

    test("delete waits for an in-flight idle teardown", () async {
      await harness.dispose();
      harness = _ServiceHarness(stdinCloseCompletes: false);
      unawaited(harness.enqueue("first"));
      final process = await harness.firstProcess;
      await waitForFrame(process, "user");
      process.emit(_result());
      await harness.waitForIdle();
      harness.clock.elapse();
      await _waitForStdinClose(process);

      final deletion = harness.service.deleteSession(sessionId: testSessionId);
      var completed = false;
      unawaited(deletion.then((_) => completed = true));
      await pump();
      expect(completed, isFalse);

      process.completeStdinClose();
      await deletion;
      expect(completed, isTrue);
    });

    group("side questions", () {
      test("ask the running process as is, without a selection change or teardown", () async {
        unawaited(harness.enqueue("prompt", model: "haiku"));
        final process = await harness.firstProcess;
        await waitForFrame(process, "user");
        final controlsBefore = _controlSubtypes(process).length;

        final answer = harness.ask();
        final request = await _waitForControlSubtype(process, "side_question");
        process.emitControlResponse(
          requestId: request.field<String>("request_id"),
          payload: {"response": "Midway.", "synthetic": false},
        );

        expect(await answer, isA<PluginSideAnswered>().having((a) => a.text, "text", "Midway."));
        expect(_controlSubtypes(process).skip(controlsBefore), ["side_question"]);
        expect(harness.processes, hasLength(1));
        expect(process.stdinClosed, isFalse);
        expect(harness.service.currentWorkState, PluginWorkState.busy);
      });

      test("resume an idle session with no selection, then reap it", () async {
        final answer = harness.ask();
        final process = await harness.firstProcess;
        final request = await _waitForControlSubtype(process, "side_question");
        final spec = harness.specs.single;
        expect(spec.launch, isA<ClaudeResumedSession>());
        expect(spec.purpose, ClaudeProcessPurpose.session);
        expect([spec.model, spec.effort, spec.permissionMode], [null, null, null]);
        expect(_controlSubtypes(process), ["initialize", "side_question"]);
        expect(_userFrames(process), isEmpty);

        process.emitControlResponse(
          requestId: request.field<String>("request_id"),
          payload: {"response": null, "synthetic": false},
        );
        expect(
          await answer,
          isA<PluginSideRefused>().having((r) => r.reason, "reason", PluginSideRefusal.noAnswer),
        );
        expect(harness.service.currentWorkState, PluginWorkState.idle);
        expect(harness.clock.delays, [const Duration(minutes: 5)]);

        harness.clock.elapse();
        await _waitForStdinClose(process);
        expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      });

      test("a prompt sent while the resume connects still applies its own selection", () async {
        final answer = harness.ask();
        unawaited(harness.enqueue("prompt", model: "haiku"));
        final process = await harness.firstProcess;
        final request = await _waitForControlSubtype(process, "side_question");
        final setModel = await _waitForControlSubtype(process, "set_model");
        expect(setModel.field<Map<String, Object?>>("request")["model"], "haiku");
        process.emitControlResponse(requestId: setModel.field<String>("request_id"), payload: const {});
        await waitForFrame(process, "user");
        process.emitControlResponse(
          requestId: request.field<String>("request_id"),
          payload: {"response": "Fine.", "synthetic": false},
        );

        expect(await answer, isA<PluginSideAnswered>());
        expect(harness.processes, hasLength(1));
      });

      test("an idle reap waits for an ask on the resident process, then rearms", () async {
        unawaited(harness.enqueue("first"));
        final process = await harness.firstProcess;
        await waitForFrame(process, "user");
        process.emit(_result());
        await harness.waitForIdle();

        final answer = harness.ask();
        final request = await _waitForControlSubtype(process, "side_question");
        harness.clock.elapse();
        await pump();
        expect(process.stdinClosed, isFalse);

        process.emitControlResponse(
          requestId: request.field<String>("request_id"),
          payload: {"response": "Still here.", "synthetic": false},
        );
        expect(await answer, isA<PluginSideAnswered>());
        expect(harness.clock.delays, [const Duration(minutes: 5), const Duration(minutes: 5)]);
        harness.clock.elapse();
        await _waitForStdinClose(process);
      });

      test("an ask during an abort's teardown resumes only after it", () async {
        await harness.dispose();
        harness = _ServiceHarness(stdinCloseCompletes: false);
        unawaited(harness.enqueue("first"));
        final first = await harness.firstProcess;
        await waitForFrame(first, "user");
        final abort = harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
        final interrupt = await _waitForControlSubtype(first, "interrupt");
        first.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
        first.emit({..._result(), "subtype": "error_during_execution", "is_error": true});
        await _waitForStdinClose(first);

        final answer = harness.ask();
        await pump();
        expect(harness.processes, hasLength(1));

        first.completeStdinClose();
        await abort;
        final second = await harness.processAt(1);
        final request = await _waitForControlSubtype(second, "side_question");
        second.emitControlResponse(
          requestId: request.field<String>("request_id"),
          payload: {"response": "After.", "synthetic": false},
        );
        expect(await answer, isA<PluginSideAnswered>());
        second.completeStdinClose();
      });

      test("a session deleted while the resume waits is not brought back", () async {
        unawaited(harness.enqueue("prompt").then<void>((_) {}, onError: (Object _) {}));
        final answer = expectLater(harness.ask(), throwsStateError);
        await harness.firstProcess;
        await harness.service.deleteSession(sessionId: testSessionId);

        await answer;
        expect(harness.processes, hasLength(1));
      });
    });

    group("start process", () {
      test("resumes an idle session with no selection and no turn, then reaps it", () async {
        await harness.start();
        final process = await harness.firstProcess;
        final spec = harness.specs.single;
        expect(spec.launch, isA<ClaudeResumedSession>());
        expect(spec.purpose, ClaudeProcessPurpose.session);
        expect([spec.model, spec.effort, spec.permissionMode], [null, null, null]);
        expect(_userFrames(process), isEmpty);
        expect(harness.repository.isResident(sessionId: testSessionId), isTrue);
        expect(harness.service.currentWorkState, PluginWorkState.idle);
        expect(harness.clock.delays, [const Duration(minutes: 5)]);

        harness.clock.elapse();
        await _waitForStdinClose(process);
        expect(harness.repository.isResident(sessionId: testSessionId), isFalse);
      });

      test("replaces an idle process once its account is signed in again", () async {
        await harness.accountTokens.write(accountId: "account-a", token: "sk-ant-oat01-old");
        await harness.start(accountId: "account-a");
        final old = await harness.firstProcess;
        await harness.start(accountId: "account-a");
        expect(harness.processes, hasLength(1), reason: "the same sign-in keeps the process");

        await harness.accountTokens.write(accountId: "account-a", token: "sk-ant-oat01-new");
        await harness.start(accountId: "account-a");

        await _waitForStdinClose(old);
        expect(harness.specs, hasLength(2));
        expect(harness.specs.last.environment["CLAUDE_CODE_OAUTH_TOKEN"], "sk-ant-oat01-new");
      });

      group("while the keychain that holds its token is locked", () {
        const waiting =
            "This Mac's keychain is locked, so Claude Code can't use this account right now. Unlock the Mac. "
            "Waiting work then continues by itself.";

        String? shownMessage() => switch (harness.service.sessionStatuses[testSessionId]) {
          PluginSessionStatusRetry(:final message) => message,
          PluginSessionStatusBusy() || PluginSessionStatusIdle() || null => null,
        };

        Future<void> untilShown() async {
          while (shownMessage() == null) {
            await pump();
          }
        }

        setUp(() async {
          await harness.accountTokens.write(accountId: "account-a", token: "sk-ant-oat01-a");
          harness.accountStore.isLocked = true;
        });

        test("queued work waits with the reason, looks again every 30 seconds, and goes out once", () async {
          final failures = <Object>[];
          final subscription = harness.service.turnFailures.listen((failure) => failures.add(failure.cause));
          unawaited(harness.enqueue("first", accountId: "account-a"));
          await untilShown();
          expect(shownMessage(), waiting);
          expect(harness.service.queuedPrompts(sessionId: testSessionId).single.text, "first");
          expect(harness.clock.delays, [const Duration(seconds: 30)]);

          harness.clock.elapse();
          await pump();
          expect(harness.clock.delays, hasLength(2));
          expect(harness.specs, isEmpty);

          harness.accountStore.isLocked = false;
          harness.clock.elapse();
          final process = await harness.firstProcess;
          await _waitForUserFrames(process, 1);
          expect(shownMessage(), isNull);
          expect(_userFrames(process), hasLength(1));
          expect(harness.specs.single.environment["CLAUDE_CODE_OAUTH_TOKEN"], "sk-ant-oat01-a");
          await subscription.cancel();
          expect(failures, isEmpty);
        });

        test("a Stop ends the wait at once and nothing goes out after the unlock", () async {
          unawaited(harness.enqueue("first", accountId: "account-a", isSynthetic: true));
          final reach = harness.service.sesoriPromptReachesAgent(sessionId: testSessionId, promptId: "prompt-first");
          await untilShown();
          await harness.service.abort(sessionId: testSessionId, subAgents: PluginAbortSubAgentPolicy.stop);
          await harness.waitForIdle();
          expect(await reach, PluginSesoriPromptReach.dropped);

          harness.accountStore.isLocked = false;
          harness.clock.elapse();
          await pump();
          expect(harness.specs, isEmpty);
        });

        test("cancelling the prompt that waits ends the wait at once", () async {
          unawaited(harness.enqueue("first", accountId: "account-a"));
          await untilShown();
          expect(harness.service.cancelQueuedPrompt(sessionId: testSessionId, promptId: "prompt-first"), isTrue);
          await harness.waitForIdle();
          expect(harness.specs, isEmpty);
        });

        test("a process already on the account goes on", () async {
          harness.accountStore.isLocked = false;
          unawaited(harness.enqueue("first", accountId: "account-a"));
          final process = await harness.firstProcess;
          await _waitForUserFrames(process, 1);

          harness.accountStore.isLocked = true;
          unawaited(harness.enqueue("second", accountId: "account-a"));
          await _waitForUserFrames(process, 2);
          expect(harness.specs, hasLength(1));
        });

        test("a new session is refused with the reason, as its creation can't wait", () async {
          await expectLater(
            harness.service.enqueueInitialTurn(
              accountId: "account-a",
              sessionId: testSessionId,
              directory: "/tmp/project",
              createNew: true,
              parts: const [PluginPromptPart.text(text: "hello")],
              model: null,
              effort: null,
              permissionMode: null,
              fastMode: false,
              isSynthetic: false,
            ),
            throwsA(
              isA<PluginRefusalException>().having(
                (error) => error.userFacingReason,
                "reason",
                "This Mac's keychain is locked, so Claude Code can't use this account right now. Unlock the Mac.",
              ),
            ),
          );
        });
      });

      test("refuses a queued turn on an account whose project sets its own key, with a reason row", () async {
        final project = Directory.systemTemp.createTempSync("claude-own-key-");
        addTearDown(() => project.deleteSync(recursive: true));
        File("${project.path}/.claude/settings.json")
          ..createSync(recursive: true)
          ..writeAsStringSync('{"env": {"ANTHROPIC_API_KEY": "sk-project"}}');
        await harness.accountTokens.write(accountId: "account-a", token: "sk-ant-oat01-a");
        final refusals = <({String sessionId, Object cause, bool isSynthetic})>[];
        final subscription = harness.service.turnFailures.listen(refusals.add);

        await harness.service.enqueueTurn(
          accountId: "account-a",
          isSynthetic: false,
          sessionId: testSessionId,
          directory: project.path,
          createNew: false,
          parts: const [PluginPromptPart.text(text: "hello")],
          model: null,
          effort: null,
          permissionMode: null,
          fastMode: false,
          promptId: "prompt-hello",
          displayText: "hello",
          command: null,
          attachmentCount: 0,
        );
        await harness.waitForIdle();
        await subscription.cancel();

        expect(harness.specs, isEmpty);
        expect(refusals.single.sessionId, testSessionId);
        expect(refusals.single.cause, isA<ClaudeProjectCredentialException>());
      });

      test("keeps a resident process and rearms its idle reap", () async {
        unawaited(harness.enqueue("first"));
        final process = await harness.firstProcess;
        await waitForFrame(process, "user");
        process.emit(_result());
        await harness.waitForIdle();

        await harness.start();
        expect(harness.processes, hasLength(1));
        expect(harness.clock.delays, [const Duration(minutes: 5), const Duration(minutes: 5)]);
        // The reap armed when the turn ended no longer ends the process.
        harness.clock.elapseAt(index: 0);
        await pump();
        expect(process.stdinClosed, isFalse);
        harness.clock.elapseAt(index: 1);
        await _waitForStdinClose(process);
      });
    });

    group("rewind", () {
      setUp(() => harness.writeTranscript());

      test("respawns the idle session at the edited prompt's parent, then sends the prompt there", () async {
        unawaited(harness.enqueue("first"));
        final first = await harness.firstProcess;
        await waitForFrame(first, "user");
        first.emit(_result());
        await harness.waitForIdle();

        await harness.rewind("edited", model: "haiku");
        await _waitForStdinClose(first);
        final second = await harness.processAt(1);
        final frame = await waitForFrame(second, "user");

        expect(
          harness.specs[1].arguments,
          containsAllInOrder(["--resume=$testSessionId", "--resume-session-at=$_cutEntry"]),
        );
        // The selection the edit was sent with is the respawned process's own.
        expect(harness.specs[1].arguments, containsAllInOrder(["--permission-mode", "plan"]));
        expect(harness.specs[1].arguments, containsAllInOrder(["--model", "haiku"]));
        expect(frame.field<Map<String, Object?>>("message")["content"], [
          {"type": "text", "text": "edited"},
        ]);
        expect(harness.service.queuedPrompts(sessionId: testSessionId).single.id, "prompt-edited");
        expect(harness.processes, hasLength(2));

        second.emit(_result());
        await harness.waitForIdle();
        // The respawned process is reaped like any other; the next resume is a
        // plain one, which follows the new leaf.
        harness.clock.elapse();
        await _waitForStdinClose(second);
        unawaited(harness.enqueue("later"));
        await harness.processAt(2);
        expect(harness.specs[2].arguments, contains("--resume=$testSessionId"));
        expect(harness.specs[2].arguments.where((argument) => argument.startsWith("--resume-session-at")), isEmpty);
      });

      test("supersedes an armed idle reap", () async {
        unawaited(harness.enqueue("first"));
        final first = await harness.firstProcess;
        await waitForFrame(first, "user");
        first.emit(_result());
        await harness.waitForIdle();

        final rewind = harness.rewind("edited");
        // The transcript read runs in an isolate, past the harness's pumps.
        while (harness.processes.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        final second = harness.processes[1];
        // The reap armed when the first turn ended fires while the respawn
        // connects.
        harness.clock.elapseAt(index: 0);
        await rewind;
        await waitForFrame(second, "user");

        expect(second.stdinClosed, isFalse);
        expect(harness.processes, hasLength(2));
      });

      test(
        "holds the session while it respawns: a second edit is refused, and a new send goes after the edit",
        () async {
          unawaited(harness.enqueue("first"));
          final first = await harness.firstProcess;
          await waitForFrame(first, "user");
          first.emit(_result());
          await harness.waitForIdle();

          final hold = harness.holdRewind = Completer<void>();
          final rewind = harness.rewind("edited");
          while (harness.processes.length < 2) {
            await Future<void>.delayed(const Duration(milliseconds: 5));
          }

          await expectLater(
            harness.rewind("again"),
            throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "status", 409)),
          );
          unawaited(harness.enqueue("other", permissionMode: ClaudePermissionMode.plan));
          await pump();
          hold.complete();
          await rewind;
          final second = harness.processes[1];
          List<Object?> prompts() => [
            for (final frame in second.written)
              if (frame["type"] == "user") frame.field<Map<String, Object?>>("message")["content"],
          ];
          await waitForFrame(second, "user");
          expect(harness.service.queuedPrompts(sessionId: testSessionId).map((prompt) => prompt.id), [
            "prompt-edited",
            "prompt-other",
          ]);
          second.emit(_result());
          for (var attempt = 0; attempt < 50 && prompts().length < 2; attempt++) {
            await pump();
          }

          expect(prompts(), [
            [
              {"type": "text", "text": "edited"},
            ],
            [
              {"type": "text", "text": "other"},
            ],
          ]);
          expect(harness.processes, hasLength(2));
        },
      );

      test("lists the edited prompt before busy, while the session respawns", () async {
        unawaited(harness.enqueue("first"));
        final first = await harness.firstProcess;
        await waitForFrame(first, "user");
        first.emit(_result());
        await harness.waitForIdle();
        harness.events.clear();

        final hold = harness.holdRewind = Completer<void>();
        final rewind = harness.rewind("edited");
        while (harness.processes.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }

        // A client counts a busy session's working time from its newest prompt;
        // busy before this one would count from a message the edit removes.
        final updates = harness.events.where(
          (event) => event is BridgeSseQueuedPromptsUpdated || event is BridgeSseSessionStatus,
        );
        expect(
          updates.first,
          isA<BridgeSseQueuedPromptsUpdated>().having(
            (update) => update.prompts.map((prompt) => prompt.id),
            "prompts",
            ["prompt-edited"],
          ),
        );
        expect(updates.whereType<BridgeSseSessionStatus>(), hasLength(1));

        hold.complete();
        await rewind;
        await waitForFrame(harness.processes[1], "user");
        expect(harness.service.queuedPrompts(sessionId: testSessionId).single.id, "prompt-edited");
      });

      test("refuses a prompt with no resumable entry before touching the process", () async {
        unawaited(harness.enqueue("first"));
        final first = await harness.firstProcess;
        await waitForFrame(first, "user");
        first.emit(_result());
        await harness.waitForIdle();

        await expectLater(
          harness.rewind("edited", beforeMessageId: _firstPrompt),
          throwsA(isA<PluginBranchPointUnavailableException>()),
        );
        await expectLater(
          harness.rewind("edited", beforeMessageId: "00000000-0000-4000-8000-00000000ffff"),
          throwsA(isA<PluginBranchPointUnavailableException>()),
        );
        expect(first.stdinClosed, isFalse);
        expect(harness.processes, hasLength(1));
        expect(harness.service.queuedPrompts(sessionId: testSessionId), isEmpty);
      });

      test("refuses a busy session", () async {
        unawaited(harness.enqueue("first"));
        final first = await harness.firstProcess;
        await waitForFrame(first, "user");

        await expectLater(
          harness.rewind("edited"),
          throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "status", 409)),
        );
        expect(first.stdinClosed, isFalse);
      });

      test("a CLI without the option refuses the edit before accepting it", () async {
        await harness.dispose();
        harness = _ServiceHarness(rewindUnsupported: true)..writeTranscript();

        await expectLater(
          harness.rewind("edited"),
          throwsA(
            isA<PluginBranchPointUnavailableException>().having(
              (error) => error.cause,
              "cause",
              isA<ClaudeRewindUnsupportedException>(),
            ),
          ),
        );
        expect(harness.service.queuedPrompts(sessionId: testSessionId), isEmpty);
        await pump();
        expect(harness.events.whereType<BridgeSseQueuedPromptsUpdated>().lastOrNull?.prompts ?? const [], isEmpty);
        expect(harness.service.currentWorkState, PluginWorkState.idle);
      });
    });
  });
}

final class _ServiceHarness({
  final bool stdinCloseCompletes = true,
  final bool failInterrupt = false,
  final bool rewindUnsupported = false,
}) {
  /// Mutable so tests can exercise runtime settings changes.
  Duration? idleTimeout = const Duration(minutes: 5);
  final _LockableStore accountStore = _LockableStore();
  late final ClaudeAccountTokenStorage accountTokens = ClaudeAccountTokenStorage(store: accountStore);
  final StreamController<Duration?> idleTimeoutChanges = StreamController<Duration?>.broadcast(sync: true);

  this {
    repository = ClaudeSessionProcessRepository(
      projectSettings: const ClaudeProjectSettingsApi(),
      accountTokens: accountTokens,
      supportsMcpAuthentication: true,
      processFactory: _spawn,
      binaryPath: "claude",
      transcriptsDirectory: "/tmp/sesori/transcripts",
      uploadsDirectory: "/tmp/sesori/uploads",
      sesoriMcp: FakeSesoriMcpAccess(),
      sesoriMcpConfig: ClaudeSesoriMcpConfigApi(directory: "/tmp/sesori/state"),
      environment: const {},
    );
    approvals = ClaudeApprovalRegistry(
      emit: events.add,
      respond: ({required sessionId, required requestId, required payload}) =>
          repository.answerControlRequest(sessionId: sessionId, requestId: requestId, payload: payload),
    );
    service = ClaudeSessionService(
      processes: repository,
      transcripts: ClaudeTranscriptCatalogRepository(
        transcriptApi: ClaudeTranscriptApi(environment: {"CLAUDE_CONFIG_DIR": configDirectory.path}),
      ),
      approvals: approvals,
      quotaMapper: ClaudeQuotaInterruptionMapper(contentMapper: const ClaudeContentMapper()),
      clock: clock,
      resolveIdleTimeout: () => idleTimeout,
      idleTimeoutChanges: idleTimeoutChanges.stream,
    );
    subscription = service.events.listen(events.add);
  }

  final Directory configDirectory = Directory.systemTemp.createTempSync("claude-session-service-");
  final List<ClaudeLaunchSpec> specs = [];
  final List<FakeClaudeProcess> processes = [];
  final List<BridgeSseEvent> events = [];
  final _ControlledClock clock = _ControlledClock();
  late final ClaudeSessionProcessRepository repository;
  late final ClaudeApprovalRegistry approvals;
  late final ClaudeSessionService service;
  late final StreamSubscription<BridgeSseEvent> subscription;

  Future<FakeClaudeProcess> get firstProcess => processAt(0);

  /// When set, a rewound process answers `initialize` only once it completes.
  Completer<void>? holdRewind;

  /// When set, every process answers `initialize` only once it completes.
  Completer<void>? holdInitialize;

  /// How many next processes refuse `initialize`, as a CLI that cannot start.
  int failInitializes = 0;

  Future<ClaudeProcessHandle> _spawn(ClaudeLaunchSpec spec) async {
    final process = FakeClaudeProcess(stdinCloseCompletes: stdinCloseCompletes);
    specs.add(spec);
    processes.add(process);
    unawaited(() async {
      final request = await waitForFrame(process, "control_request");
      if (rewindUnsupported && spec.arguments.any((argument) => argument.startsWith("--resume-session-at"))) {
        process
          ..emitStderrRaw(utf8.encode("error: unknown option '--resume-session-at=$_cutEntry'\n"))
          ..exit(1);
        await process.close();
        return;
      }
      if (spec.arguments.any((argument) => argument.startsWith("--resume-session-at"))) await holdRewind?.future;
      await holdInitialize?.future;
      if (failInitializes > 0) {
        failInitializes--;
        process.emitControlError(requestId: request.field<String>("request_id"), error: "initialize failed");
        return;
      }
      process.emitControlResponse(requestId: request.field<String>("request_id"), payload: sampleHandshake);
      if (failInterrupt) {
        final interrupt = await _waitForControlSubtype(process, "interrupt");
        process.emitControlError(requestId: interrupt.field<String>("request_id"), error: "interrupt failed");
      }
    }());
    return process;
  }

  Future<void> enqueue(
    String text, {
    String? model,
    String? promptId,
    String? command,
    ClaudePermissionMode? permissionMode,
    bool fastMode = false,
    bool isSynthetic = false,
    bool createNew = true,
    String? accountId,
  }) {
    return service
        .enqueueTurn(
          accountId: accountId,
          isSynthetic: isSynthetic,
          sessionId: testSessionId,
          directory: "/tmp/project",
          createNew: createNew,
          parts: [PluginPromptPart.text(text: text)],
          model: model,
          effort: null,
          permissionMode: permissionMode,
          fastMode: fastMode,
          promptId: promptId ?? "prompt-$text",
          displayText: text,
          command: command,
          attachmentCount: 0,
        )
        .catchError((Object _) {});
  }

  /// Writes a two-turn transcript whose second prompt is [_secondPrompt].
  void writeTranscript() {
    final project = Directory("${configDirectory.path}/projects/-tmp-project")..createSync(recursive: true);
    Map<String, Object?> record(String uuid, String? parent, String type) => {
      "type": type,
      "uuid": uuid,
      "parentUuid": parent,
      "isSidechain": false,
      "sessionId": testSessionId,
      "cwd": "/tmp/project",
      "message": {
        "role": type,
        "content": [
          {"type": "text", "text": uuid},
        ],
      },
    };
    File("${project.path}/$testSessionId.jsonl").writeAsStringSync(
      "${[
        record(_firstPrompt, null, "user"),
        record(_cutEntry, _firstPrompt, "assistant"),
        record(_secondPrompt, _cutEntry, "user"),
        record("00000000-0000-4000-8000-000000000004", _secondPrompt, "assistant"),
      ].map(jsonEncode).join("\n")}\n",
    );
  }

  Future<void> rewind(String text, {String beforeMessageId = _secondPrompt, String? model}) =>
      service.rewindAndEnqueueTurn(
        accountId: null,
        sessionId: testSessionId,
        directory: "/tmp/project",
        beforeMessageId: beforeMessageId,
        parts: [PluginPromptPart.text(text: text)],
        model: model,
        effort: null,
        permissionMode: ClaudePermissionMode.plan,
        fastMode: false,
        promptId: "prompt-$text",
        displayText: text,
        attachmentCount: 0,
      );

  Future<PluginSideAnswer> ask({String? accountId}) => service.askSideQuestion(
    accountId: accountId,
    sessionId: testSessionId,
    directory: "/tmp/project",
    question: "Why?",
    history: const [],
  );

  Future<void> start({String? accountId}) =>
      service.startProcess(accountId: accountId, sessionId: testSessionId, directory: "/tmp/project");

  Future<FakeClaudeProcess> processAt(int index) async {
    for (final clock = Stopwatch()..start(); clock.elapsed < _waitLimit;) {
      if (processes.length > index) return processes[index];
      await pump();
    }
    throw StateError("process $index was not spawned");
  }

  Future<void> waitForIdle() => service.currentWorkState == PluginWorkState.idle
      ? Future<void>.value()
      : service.workState.firstWhere((state) => state == PluginWorkState.idle);

  Future<void> waitForBusy() => service.currentWorkState == PluginWorkState.busy
      ? Future<void>.value()
      : service.workState.firstWhere((state) => state == PluginWorkState.busy);

  Future<void> dispose() async {
    await service.dispose();
    await subscription.cancel();
    await idleTimeoutChanges.close();
    for (final process in processes) {
      await process.close();
    }
    configDirectory.deleteSync(recursive: true);
  }
}

const String _firstPrompt = "00000000-0000-4000-8000-000000000001";
const String _cutEntry = "00000000-0000-4000-8000-000000000002";
const String _secondPrompt = "00000000-0000-4000-8000-000000000003";

final class _LockableStore() extends MemoryHostJsonStore {
  bool isLocked = false;

  @override
  Future<String?> readRestricted({required String name}) async =>
      isLocked ? throw const HostSecretStoreLockedException() : await super.readRestricted(name: name);
}

final class _ControlledClock() extends ServerClock {
  final List<Completer<void>> _delays = [];

  final List<Duration> delays = [];
  @override
  Future<void> delay({required Duration duration}) {
    final completer = Completer<void>();
    delays.add(duration);
    _delays.add(completer);
    return completer.future;
  }

  void elapse() {
    for (final delay in _delays.toList(growable: false)) {
      if (!delay.isCompleted) delay.complete();
    }
    _delays.clear();
  }

  void elapseAt({required int index}) {
    final delay = _delays[index];
    if (!delay.isCompleted) delay.complete();
  }
}

List<Map<String, Object?>> _userFrames(FakeClaudeProcess process) =>
    process.written.where((frame) => frame["type"] == "user").toList(growable: false);

String? _userText(FakeClaudeProcess process, int index) {
  final message = _userFrames(process)[index].field<Map<String, Object?>>("message");
  final content = message.field<List<Object?>>("content");
  return expectType<Map<String, Object?>>(content.single)["text"] as String?;
}

Future<void> _waitForUserFrames(FakeClaudeProcess process, int count) async {
  for (final clock = Stopwatch()..start(); clock.elapsed < _waitLimit;) {
    if (_userFrames(process).length >= count) return;
    await pump();
  }
  throw StateError("expected $count user frames, saw ${_userFrames(process).length}");
}

Future<void> _waitForStdinClose(FakeClaudeProcess process) async {
  for (final clock = Stopwatch()..start(); clock.elapsed < _waitLimit;) {
    if (process.stdinClosed) return;
    await pump();
  }
  throw StateError("process stdin was not closed");
}

Future<Map<String, Object?>> _waitForControlSubtype(FakeClaudeProcess process, String subtype) async {
  for (final clock = Stopwatch()..start(); clock.elapsed < _waitLimit;) {
    for (final frame in process.written) {
      final request = frame["request"];
      if (frame["type"] == "control_request" && request is Map && request["subtype"] == subtype) return frame;
    }
    await pump();
  }
  throw StateError("control request '$subtype' was not written");
}

Map<String, Object?> _result() => {
  "type": "result",
  "subtype": "success",
  "session_id": testSessionId,
  "is_error": false,
};

Map<String, Object?> _replayOf(Map<String, Object?> written, {required String uuid}) => {
  ...written,
  "uuid": uuid,
  "isReplay": true,
};

Future<PluginSessionStatus> _status(_ServiceHarness harness) async =>
    harness.service.sessionStatuses[testSessionId] ?? fail("missing session status");

Map<String, Object?> _taskStartedFrame() => {
  "type": "system",
  "subtype": "task_started",
  "session_id": testSessionId,
  "task_id": "agent-task-1",
  "tool_use_id": "toolu-agent",
  "description": "Say hi",
  "task_type": "local_agent",
};

Map<String, Object?> _taskNotificationFrame() => {
  "type": "system",
  "subtype": "task_notification",
  "session_id": testSessionId,
  "task_id": "agent-task-1",
  "tool_use_id": "toolu-agent",
  "status": "completed",
  "summary": "hi",
};

Map<String, Object?> _shellStartedFrame() => {
  "type": "system",
  "subtype": "task_started",
  "session_id": testSessionId,
  "task_id": "shell-task-1",
  "tool_use_id": "toolu-shell",
  "description": "Run the dev server",
  "task_type": "local_bash",
};

Map<String, Object?> _shellNotificationFrame({required String status}) => {
  "type": "system",
  "subtype": "task_notification",
  "session_id": testSessionId,
  "task_id": "shell-task-1",
  "tool_use_id": "toolu-shell",
  "status": status,
  "summary": "Background command $status",
};

/// The frames Claude Code 2.1.337 sends when a resumed process closes a
/// background agent that its transcript left running, with the ids replaced.
Map<String, Object?> _unfinishedAtResumeFrame() => {
  "type": "system",
  "subtype": "task_notification",
  "session_id": testSessionId,
  "task_id": "orphan-agent",
  "status": "failed",
  "reason": "unfinished_at_resume",
  "task_type": "local_agent",
  "output_file": "",
  "summary": "Background agent \"Wait\" didn't finish before the previous session ended",
};

Map<String, Object?> _initFrame() => {"type": "system", "subtype": "init", "session_id": testSessionId};

Map<String, Object?> _taskNotificationResult() => {
  ..._result(),
  "num_turns": 0,
  "result": "",
  "origin": {"kind": "task-notification"},
};

Map<String, Object?> _scheduleWakeupFrame({required int delaySeconds}) => _assistantFrame(
  content: [
    {
      "type": "tool_use",
      "id": "wakeup-1",
      "name": "ScheduleWakeup",
      "input": {"delaySeconds": delaySeconds, "prompt": "continue the loop"},
    },
  ],
);

Map<String, Object?> _scheduleWakeupStopFrame() => _assistantFrame(
  content: [
    {
      "type": "tool_use",
      "id": "wakeup-2",
      "name": "ScheduleWakeup",
      "input": {"stop": true},
    },
  ],
);

Map<String, Object?> _assistantTextFrame({required String text}) => _assistantFrame(
  content: [
    {"type": "text", "text": text},
  ],
);

Map<String, Object?> _assistantFrame({required List<Map<String, Object?>> content}) => {
  "type": "assistant",
  "session_id": testSessionId,
  "message": {
    "id": "msg-${_frameSequence++}",
    "model": "claude-sonnet-4-5",
    "content": content,
  },
};

int _frameSequence = 0;

Iterable<String?> _controlSubtypes(FakeClaudeProcess process) => process.written
    .where((frame) => frame["type"] == "control_request")
    .map((frame) => frame.field<Map<String, Object?>>("request")["subtype"] as String?);
