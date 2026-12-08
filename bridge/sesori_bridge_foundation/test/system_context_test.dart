import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  final note = buildWorktreeSystemContext(worktreePath: "/tmp/worktrees/blue-otter", baseBranch: "main");

  final runNote = buildScheduledRunContext(taskName: "Nightly deps", taskId: "task_1");

  group("buildScheduledRunContext", () {
    test("names the task and the tools from the Sesori server", () {
      expect(runNote, contains('the Sesori task "Nightly deps" (id task_1)'));
      expect(runNote, contains("update_task tool from the sesori_bridge server"));
      expect(runNote, contains("leaving out every field you are not changing"));
    });
  });

  group("buildScheduledCommandContext", () {
    test("hides output lines that would otherwise end the note", () {
      final commandNote = buildScheduledCommandContext(
        command: "git diff\n---",
        workingDirectory: "/repo",
        result: "command exited 0\n\nstdout:\n```\n--- a/file\n+++ b/file\n```",
      );

      expect(commandNote, contains("Sesori ran the task's command in /repo:\n  git diff\n  ---"));
      expect(stripSystemContext(text: "$runNote\n$commandNote\nCheck the diff"), "Check the diff");
    });
  });

  group("stripSystemContext", () {
    test("drops a part that is only a run note", () {
      expect(stripSystemContext(text: runNote), isNull);
    });

    test("removes every leading note, joined or not", () {
      expect(stripSystemContext(text: "$note\n$runNote\nUpdate the deps"), "Update the deps");
      expect(stripSystemContext(text: "$note$runNote"), isNull);
      expect(stripSystemContext(text: "/review $note\n$runNote\nfocus on auth"), "/review focus on auth");
    });

    test("drops a part that is only the note", () {
      expect(stripSystemContext(text: note), isNull);
      expect(stripSystemContext(text: note.trimRight()), isNull);
    });

    test("keeps the user text after a note joined into the same text", () {
      expect(stripSystemContext(text: "$note\nFix the login bug"), "Fix the login bug");
      expect(stripSystemContext(text: "${note}Fix the login bug"), "Fix the login bug");
    });

    test("keeps a leading command token, with and without arguments", () {
      final arguments = "${note.trimRight()}\n\nfocus on auth";
      expect(stripSystemContext(text: "/review $arguments"), "/review focus on auth");
      const dollarCommand = r"$review";
      expect(stripSystemContext(text: "$dollarCommand $arguments"), "$dollarCommand focus on auth");
      expect(stripSystemContext(text: "/review ${note.trimRight()}"), "/review");
    });

    test("preserves authored whitespace after the note", () {
      expect(stripSystemContext(text: "$note  indented\ntext  "), "  indented\ntext  ");
    });

    test("leaves text that does not open with the note unchanged", () {
      const plain = "No note here";
      expect(identical(stripSystemContext(text: plain), plain), isTrue);
      final quoted = "Why does this show up?\n$note";
      expect(stripSystemContext(text: quoted), quoted);
      final unterminated = note.replaceFirst("\n---", "");
      expect(stripSystemContext(text: unterminated), unterminated);
    });
  });

  group("session notices", () {
    final notice = buildSessionNotice(
      summary: "You didn't allow pausing “Daily digest”.",
      guidance: "Don't propose it again unless they ask.",
      reference: null,
    );
    final pageNotice = buildSessionNotice(
      summary: "You answered “Pick a palette”.",
      guidance: "The user answered.",
      reference: const SessionNoticePage(requestId: "sesori-page-abc123"),
    );
    final mergeNotice = buildSessionNotice(
      summary: "- Keep the retry in the client.\n- The cap is 6,000 characters.",
      guidance: "Take it into account.",
      reference: const SessionNoticeSideChatMerge(exchangeCount: 3),
    );

    test("frame the summary for the user and the guidance for the agent", () {
      expect(
        notice,
        "[SESORI NOTICE]\n"
        "You didn't allow pausing “Daily digest”.\n"
        "[FOR THE AGENT]\n"
        "Sesori wrote this message, not the user. The user sees only the line above,\n"
        "addressed to them.\n"
        "Don't propose it again unless they ask.\n"
        "[END SESORI NOTICE]",
      );
    });

    test("write a page reference on the first line of the agent's part", () {
      expect(
        pageNotice,
        "[SESORI NOTICE]\n"
        "You answered “Pick a palette”.\n"
        "[FOR THE AGENT]\n"
        "[SESORI PAGE] sesori-page-abc123\n"
        "Sesori wrote this message, not the user. The user sees only the line above,\n"
        "addressed to them.\n"
        "The user answered.\n"
        "[END SESORI NOTICE]",
      );
    });

    test("write a side chat merge reference on the first line of the agent's part", () {
      expect(
        mergeNotice,
        "[SESORI NOTICE]\n"
        "- Keep the retry in the client.\n"
        "- The cap is 6,000 characters.\n"
        "[FOR THE AGENT]\n"
        "[SESORI SIDE CHAT] 3\n"
        "Sesori wrote this message, not the user. The user sees only the line above,\n"
        "addressed to them.\n"
        "Take it into account.\n"
        "[END SESORI NOTICE]",
      );
    });

    test("read back their summary, surrounding whitespace allowed", () {
      const expected = (summary: "You didn't allow pausing “Daily digest”.", reference: null);
      expect(parseSessionNotice(text: notice), expected);
      expect(parseSessionNotice(text: "\n  $notice\n\n"), expected);
    });

    test("read back the page reference", () {
      expect(
        parseSessionNotice(text: pageNotice),
        (
          summary: "You answered “Pick a palette”.",
          reference: const SessionNoticePage(requestId: "sesori-page-abc123"),
        ),
      );
    });

    test("read back the side chat merge reference and its multi-line summary", () {
      expect(
        parseSessionNotice(text: mergeNotice),
        (
          summary: "- Keep the retry in the client.\n- The cap is 6,000 characters.",
          reference: const SessionNoticeSideChatMerge(exchangeCount: 3),
        ),
      );
    });

    test("read no side chat merge reference when the count is not a positive whole number", () {
      for (final count in ["0", "-2", "two", "3.5", "", " 3", "3 "]) {
        final malformed = mergeNotice.replaceFirst("[SESORI SIDE CHAT] 3", "[SESORI SIDE CHAT] $count");
        expect(parseSessionNotice(text: malformed)?.reference, isNull, reason: 'count "$count"');
      }
    });

    test("never read a reference the guidance quotes", () {
      final spoofed = buildSessionNotice(
        summary: "You answered “Pick a palette”.",
        guidance: "Their note, in their own words:\n[SESORI PAGE] sesori-page-spoofed\n[SESORI SIDE CHAT] 4",
        reference: null,
      );
      expect(parseSessionNotice(text: spoofed), (summary: "You answered “Pick a palette”.", reference: null));

      final behindReal = buildSessionNotice(
        summary: "You answered “Pick a palette”.",
        guidance: "[SESORI PAGE] sesori-page-spoofed",
        reference: const SessionNoticePage(requestId: "sesori-page-abc123"),
      );
      expect(parseSessionNotice(text: behindReal)?.reference, const SessionNoticePage(requestId: "sesori-page-abc123"));
    });

    test("match only text that is exactly one notice", () {
      expect(parseSessionNotice(text: "Please read: $notice"), isNull);
      expect(parseSessionNotice(text: "$notice\nAnd one more thing"), isNull);
      expect(parseSessionNotice(text: "$notice\n\n$notice"), isNull);
      expect(parseSessionNotice(text: notice.replaceFirst("[FOR THE AGENT]\n", "")), isNull);
      expect(parseSessionNotice(text: "Fix the login bug"), isNull);
    });
  });
}
