import "package:omp_plugin/src/repositories/mappers/omp_harness_turn_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  const mapper = OmpHarnessTurnMapper();

  PluginMessagePart text(String text) =>
      PluginMessagePart.text(id: "m1-text", sessionID: "s1", messageID: "m1", text: text);

  PluginMessageWithParts user({required List<PluginMessagePart> parts}) => PluginMessageWithParts(
    info: const PluginMessage.user(
      id: "m1",
      sessionID: "s1",
      agent: null,
      time: null,
      promptId: null,
      invocation: null,
    ),
    parts: parts,
  );

  bool kept(PluginMessageWithParts message) => mapper.withoutHarnessTurns(messages: [message]).isNotEmpty;

  test("drops a user turn that is one whole OMP harness block", () {
    const leftoverReminder =
        "<system-reminder>\nYour bash calls left 1 process running:\n- pid 4242 (&, started 3s ago): `sleep 600 &`\n"
        "</system-reminder>";
    for (final block in [
      leftoverReminder,
      "<system-notice>\nCheckpoint is active.\n</system-notice>\n",
      '<system-interrupt reason="thinking_loop">\nStop and act.\n</system-interrupt>',
      '<tangent-notice handle="job-1">\nwork\n</tangent-notice>',
      '<irc from="parent">\nhello\n</irc>',
    ]) {
      expect(kept(user(parts: [text(block)])), isFalse, reason: block);
    }
  });

  test("drops OMP's own notice about a background command, not a message that only mentions one", () {
    for (final notice in [
      "Background job bash-1 finished after 1m15s: sleep 75; echo done",
      "Background job bash-1 failed (exit code 3) after 2.1s\nBackground job bash-2 was cancelled after 4s",
      "Background job bash-1 (npm start) is still running. Its output matched /ready/:\nready",
      "Supervised process web has since ended. Its output matched /ready/:\nready",
      "Supervised process web exited with exit code 1.",
    ]) {
      expect(kept(user(parts: [text(notice)])), isFalse, reason: notice);
    }
    for (final typed in [
      "Background job bash-1 finished, what did it print?",
      "Why did you say: Background job bash-1 finished after 3s",
      "Supervised process web is gone",
    ]) {
      expect(kept(user(parts: [text(typed)])), isTrue, reason: typed);
    }
  });

  test("drops a user turn whose every text part is a harness block", () {
    final message = user(
      parts: [
        text("<system-reminder>\none\n</system-reminder>"),
        text("<system-warning>\ntwo\n</system-warning>"),
      ],
    );

    expect(kept(message), isFalse);
  });

  test("keeps user text that is not wholly a harness block", () {
    for (final typed in [
      "start a server",
      "Why did you get this? <system-reminder>\nx\n</system-reminder>",
      "<system-reminder>\nx\n</system-reminder>\nand then do this",
      "<system-reminder>\nunclosed",
      "<system-reminder>a</system-reminder>\nPlease compare these.\n<system-reminder>b</system-reminder>",
      "<system-reminder>\nx\n</system-notice>",
      "<skill>\nbody\n</skill>",
      "<context-window-reminder>\nx\n</context-window-reminder>",
    ]) {
      expect(kept(user(parts: [text(typed)])), isTrue, reason: typed);
    }
    expect(
      kept(user(parts: [text("<system-reminder>\nx\n</system-reminder>"), text("my own words")])),
      isTrue,
    );
  });

  test("keeps assistant replies that quote a harness block", () {
    final reply = PluginMessageWithParts(
      info: const PluginMessage.assistant(
        id: "m2",
        sessionID: "s1",
        agent: null,
        modelID: null,
        providerID: null,
        variant: null,
        sender: PluginMessageSender.agent,
        time: null,
      ),
      parts: [text("<system-reminder>\nx\n</system-reminder>")],
    );

    expect(mapper.withoutHarnessTurns(messages: [reply]), [reply]);
  });
}
