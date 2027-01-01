import "dart:async";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";

void main() {
  late TestChatHistory history;

  setUp(() => history = createTestChatHistory());

  Future<Map<String, String>> import({
    required List<MessageWithParts> transcript,
    required int? lastImportedAt,
    required int syncedAt,
    bool replayRenamesMessages = false,
  }) => history.repository.replaceSessionMessages(
    sessionId: _sessionId,
    storageScope: testAttachmentStorageScope(sessionId: _sessionId),
    messages: transcript,
    lastImportedAt: lastImportedAt,
    watermark: syncedAt,
    backendActivityAt: syncedAt,
    syncedAt: syncedAt,
    interruptedAfterMessageId: null,
    isTurnOver: true,
    replayRenamesMessages: replayRenamesMessages,
  );

  Future<List<String>> storedIds() async => [
    for (final row in await history.database.chatHistoryDao.getMessages(
      sessionId: _sessionId,
      limit: null,
      before: null,
    ))
      row.messageId,
  ];

  /// The part rows an import wrote at [syncedAt]; an untouched one keeps the
  /// time of the import that wrote it.
  Future<List<String>> partsWrittenAt({required int syncedAt}) async => [
    for (final row in await history.database.chatHistoryDao.getParts(sessionId: _sessionId, messageIds: null))
      if (row.updatedAt == syncedAt) row.partId,
  ];

  Future<List<String?>> shownErrors() async {
    final page = await history.repository.getSessionMessages(
      sessionId: _sessionId,
      storageScope: testAttachmentStorageScope(sessionId: _sessionId),
    );
    return [
      for (final message in page.messages)
        for (final part in message.parts)
          if (part case MessagePartTool(state: ToolStateFull(:final error))) error,
    ];
  }

  test("a re-read of an unchanged transcript writes no part and keeps every message", () async {
    final transcript = [for (var index = 1; index <= 1200; index++) _reply(id: "m$index", text: "text $index")];
    await import(transcript: transcript, lastImportedAt: null, syncedAt: 100);
    await import(transcript: transcript, lastImportedAt: 100, syncedAt: 200);

    expect(await storedIds(), [for (var index = 1; index <= 1200; index++) "m$index"]);
    expect(await partsWrittenAt(syncedAt: 200), isEmpty);
  });

  test("a re-read writes the edited, moved and new rows and drops the removed ones", () async {
    await import(
      transcript: [
        for (final id in ["a", "b", "c", "d", "e"]) _reply(id: id, text: "text $id"),
      ],
      lastImportedAt: null,
      syncedAt: 100,
    );
    await import(
      transcript: [
        _reply(id: "a", text: "text a"),
        _reply(id: "d", text: "text d"),
        _reply(id: "c", text: "edited"),
        _reply(id: "e", text: "text e"),
        _reply(id: "f", text: "text f"),
      ],
      lastImportedAt: 100,
      syncedAt: 200,
    );

    final page = await history.repository.getSessionMessages(
      sessionId: _sessionId,
      storageScope: testAttachmentStorageScope(sessionId: _sessionId),
    );
    expect(
      [for (final message in page.messages) (message.info.id, message.parts.map(_textOf).join())],
      [("a", "text a"), ("d", "text d"), ("c", "edited"), ("e", "text e"), ("f", "text f")],
    );
    expect(await partsWrittenAt(syncedAt: 200), unorderedEquals(["c-p", "f-p"]));
  });

  test("a step the user refused keeps those words over the harness's own, and no other failed step", () async {
    const ambiguous = "Not run: refused or not answered in time";
    const refused = "You didn't allow this step";
    await import(
      transcript: [
        _failedEdit(id: "a", error: refused),
        _failedEdit(id: "b", error: ambiguous),
        _failedEdit(id: "c", error: refused),
      ],
      lastImportedAt: null,
      syncedAt: 100,
    );
    await import(
      transcript: [
        _failedEdit(id: "a", error: ambiguous),
        _failedEdit(id: "b", error: ambiguous),
        _failedEdit(id: "c", error: "User denied permission."),
      ],
      lastImportedAt: 100,
      syncedAt: 200,
    );

    expect(await shownErrors(), [refused, ambiguous, refused]);
  });

  test("a refused step keeps those words, once, when the replay has it under another id", () async {
    const ambiguous = "Not run: refused or not answered in time";
    const refused = "You didn't allow this step";
    List<MessageWithParts> transcript({required String prefix, required String first}) => [
      _reply(id: "$prefix-1", text: "one"),
      _failedEdit(id: "$prefix-2", error: first),
      _reply(id: "$prefix-3", text: "two"),
      _failedEdit(id: "$prefix-4", error: ambiguous),
      _reply(id: "$prefix-5", text: "three"),
    ];
    await import(
      transcript: transcript(prefix: "live", first: refused),
      lastImportedAt: null,
      syncedAt: 100,
    );
    final replay = transcript(prefix: "replay", first: ambiguous);
    for (final (lastImportedAt, syncedAt) in [(null, 200), (200, 300)]) {
      await import(transcript: replay, lastImportedAt: lastImportedAt, syncedAt: syncedAt);

      expect(await storedIds(), [for (final message in replay) message.info.id]);
      expect(await shownErrors(), [refused, ambiguous]);
    }
  });

  test("a live row the replay lacks stays while a row an earlier import wrote goes", () async {
    await import(
      transcript: [
        _reply(id: "a", text: "one"),
        _reply(id: "b", text: "two"),
      ],
      lastImportedAt: null,
      syncedAt: 100,
    );
    // Confirmed unchanged, so only its time moves along.
    await import(
      transcript: [
        _reply(id: "a", text: "one"),
        _reply(id: "b", text: "two"),
      ],
      lastImportedAt: 100,
      syncedAt: 200,
    );
    await history.repository.upsertMessage(
      sessionId: _sessionId,
      message: _reply(id: "live", text: "").info,
      updatedAt: 250,
    );
    await history.repository.upsertPart(
      sessionId: _sessionId,
      storageScope: testAttachmentStorageScope(sessionId: _sessionId),
      part: _reply(id: "live", text: "only live").parts.single,
      updatedAt: 250,
    );
    await import(
      transcript: [_reply(id: "a", text: "one")],
      lastImportedAt: 200,
      syncedAt: 300,
    );

    expect(await storedIds(), ["a", "live"]);
  });

  test("a chat keeps what came before a compaction when its harness replays only what came after", () async {
    await import(
      transcript: [
        _prompt(id: "u1", text: "Fix it"),
        _reply(id: "a1", text: "fixed"),
        _prompt(id: "u2", text: "now the tests"),
        _reply(id: "a2", text: "tested"),
      ],
      lastImportedAt: null,
      syncedAt: 100,
    );
    final compacted = [
      _prompt(id: "u2", text: "now the tests"),
      _reply(id: "a2", text: "tested"),
      _prompt(id: "u3", text: "and the docs"),
    ];
    await import(transcript: compacted, lastImportedAt: 100, syncedAt: 200);
    await import(transcript: compacted, lastImportedAt: 200, syncedAt: 300);

    expect(await storedIds(), ["u1", "a1", "u2", "a2", "u3"]);
  });

  Future<void> capture({required MessageWithParts message, required int at}) async {
    await history.repository.upsertMessage(sessionId: _sessionId, message: message.info, updatedAt: at);
    await history.repository.upsertPart(
      sessionId: _sessionId,
      storageScope: testAttachmentStorageScope(sessionId: _sessionId),
      part: message.parts.single,
      updatedAt: at,
    );
  }

  group("a reply captured live, then a turn from outside Sesori", () {
    Future<List<String>> after({required List<MessageWithParts> live, required List<MessageWithParts> replay}) async {
      final earlier = [_prompt(id: "h0", text: "A"), _reply(id: "h1", text: "ra")];
      await import(transcript: earlier, lastImportedAt: null, syncedAt: 100);
      for (final message in live) {
        await capture(message: message, at: 150);
      }
      await import(transcript: [...earlier, ...replay], lastImportedAt: 100, syncedAt: 200);
      return await storedIds();
    }

    final live = [_prompt(id: "live-user", text: "B"), _reply(id: "live-reply", text: "rb")];
    final outside = [_prompt(id: "h4", text: "C"), _reply(id: "h5", text: "rc")];

    test("shows the reply once", () async {
      final replay = [_prompt(id: "h2", text: "B"), _reply(id: "h3", text: "rb"), ...outside];
      expect(await after(live: live, replay: replay), ["h0", "h1", "h2", "h3", "h4", "h5"]);
    });

    // Hermes streams the outside turn to Sesori too, without its prompt.
    test("shows the reply once when the outside reply was captured without its text", () async {
      final replay = [_prompt(id: "h2", text: "B"), _reply(id: "h3", text: "rb"), ...outside];
      expect(
        await after(
          live: [
            ...live,
            _reply(id: "live-outside", text: ""),
          ],
          replay: replay,
        ),
        ["h0", "h1", "h2", "h3", "h4", "h5"],
      );
    });

    test("keeps a reply the replay words differently", () async {
      final replay = [_prompt(id: "h2", text: "B"), _reply(id: "h3", text: "rb and more"), ...outside];
      expect(await after(live: live, replay: replay), contains("live-reply"));
    });

    test("keeps the reply when two replayed ones could be it", () async {
      final replay = [
        _prompt(id: "h2", text: "B"),
        _reply(id: "h3", text: "rb"),
        ...outside,
        _prompt(id: "h6", text: "B"),
        _reply(id: "h7", text: "rb"),
        _prompt(id: "h8", text: "D"),
      ];
      expect(await after(live: live, replay: replay), contains("live-reply"));
    });

    test("keeps a message the user sent last that the replay lacks", () async {
      final replay = [_prompt(id: "h2", text: "B"), _reply(id: "h3", text: "rb"), ...outside];
      expect(
        await after(
          live: [
            ...live,
            _prompt(id: "live-last", text: "E"),
          ],
          replay: replay,
        ),
        contains("live-last"),
      );
    });
  });

  group("a harness that numbers its replayed messages", () {
    /// The replay of [texts], numbered by place; a prompt starts with a capital.
    List<MessageWithParts> numbered({required List<String> texts}) => [
      for (final (index, text) in texts.indexed)
        if (text == text.toLowerCase()) _reply(id: "h$index", text: text) else _prompt(id: "h$index", text: text),
    ];

    Future<List<String>> shown() async {
      final page = await history.repository.getSessionMessages(
        sessionId: _sessionId,
        storageScope: testAttachmentStorageScope(sessionId: _sessionId),
      );
      for (final message in page.messages) {
        expect(message.parts.map((part) => part.messageID), everyElement(message.info.id));
      }
      return [for (final message in page.messages) message.parts.map(_textOf).join()];
    }

    Future<List<String>> after({required List<List<String>> replays}) async {
      int? lastImportedAt;
      for (final (index, texts) in replays.indexed) {
        final syncedAt = 100 * (index + 1);
        await import(
          transcript: numbered(texts: texts),
          lastImportedAt: lastImportedAt,
          syncedAt: syncedAt,
          replayRenamesMessages: true,
        );
        lastImportedAt = syncedAt;
      }
      return await shown();
    }

    const whole = ["A", "ra", "B", "rb", "C", "rc"];

    test("keeps the turns before a compaction, on every later re-read", () async {
      const compacted = ["C", "rc", "D"];
      expect(await after(replays: [whole, compacted, compacted, compacted]), ["A", "ra", "B", "rb", "C", "rc", "D"]);
    });

    test("keeps the turns a summary took the place of", () async {
      const compacted = ["A", "summary", "C", "rc"];
      expect(await after(replays: [whole, compacted, compacted]), ["A", "B", "rb", "summary", "C", "rc"]);
    });

    test("keeps the reply a compaction summary took the place of", () async {
      await import(
        transcript: numbered(texts: whole),
        lastImportedAt: null,
        syncedAt: 100,
        replayRenamesMessages: true,
      );
      final compacted = [
        _prompt(id: "h0", text: "A"),
        _compaction(id: "compaction-0"),
        _prompt(id: "h1", text: "C"),
        _reply(id: "h2", text: "rc"),
      ];
      for (final (last, synced) in [(100, 200), (200, 300), (300, 400)]) {
        await import(transcript: compacted, lastImportedAt: last, syncedAt: synced, replayRenamesMessages: true);
        expect(await shown(), ["A", "ra", "B", "rb", "", "C", "rc"]);
      }
    });

    test("keeps a reply captured live through later re-reads of a compacted session", () async {
      for (final message in [
        _prompt(id: "h0", text: "A"),
        _reply(id: "live-reply", text: "ra"),
        _prompt(id: "h1", text: "C"),
      ]) {
        await capture(message: message, at: 50);
      }
      final compacted = [
        _prompt(id: "h0", text: "A"),
        _compaction(id: "compaction-0"),
        _prompt(id: "h1", text: "C"),
      ];
      for (final (last, synced) in [(null, 100), (100, 200), (200, 300)]) {
        await import(transcript: compacted, lastImportedAt: last, syncedAt: synced, replayRenamesMessages: true);
        expect(await shown(), ["A", "", "ra", "C"]);
      }
    });

    test("keeps every turn when the replay holds only later ones", () async {
      expect(
        await after(
          replays: [
            whole,
            ["D", "rd"],
            ["D", "rd"],
          ],
        ),
        [...whole, "D", "rd"],
      );
    });

    test("keeps both of two equal messages", () async {
      const compacted = ["Yes", "r2"];
      expect(
        await after(
          replays: [
            ["Yes", "r1", "B", "rb", "Yes", "r2"],
            compacted,
            compacted,
          ],
        ),
        ["Yes", "r1", "B", "rb", "Yes", "r2"],
      );
    });

    test("shows an unchanged or longer session once", () async {
      expect(
        await after(
          replays: [
            whole,
            whole,
            [...whole, "D", "rd"],
          ],
        ),
        [...whole, "D", "rd"],
      );
    });

    test("a message captured in the millisecond of an import doesn't stay beside its replayed copy", () async {
      for (final live in [_prompt(id: "p1-user", text: "A"), _reply(id: "p1-halt", text: "stopped")]) {
        await history.repository.upsertMessage(sessionId: _sessionId, message: live.info, updatedAt: 100);
        await history.repository.upsertPart(
          sessionId: _sessionId,
          storageScope: testAttachmentStorageScope(sessionId: _sessionId),
          part: live.parts.single,
          updatedAt: 100,
        );
      }
      int? lastImportedAt;
      for (final syncedAt in [100, 200]) {
        await import(
          transcript: numbered(texts: ["A", "ra"]),
          lastImportedAt: lastImportedAt,
          syncedAt: syncedAt,
          replayRenamesMessages: true,
        );
        lastImportedAt = (await history.repository.getSyncState(sessionId: _sessionId))?.syncedAt;
      }
      expect(await shown(), ["A", "ra"]);
    });

    test("a live message kept by one re-read stays once", () async {
      await import(
        transcript: numbered(texts: whole),
        lastImportedAt: null,
        syncedAt: 100,
        replayRenamesMessages: true,
      );
      final live = _prompt(id: "p1-user", text: "D");
      await history.repository.upsertMessage(sessionId: _sessionId, message: live.info, updatedAt: 150);
      await history.repository.upsertPart(
        sessionId: _sessionId,
        storageScope: testAttachmentStorageScope(sessionId: _sessionId),
        part: live.parts.single,
        updatedAt: 150,
      );
      for (final (last, synced) in [(100, 200), (200, 300), (300, 400)]) {
        await import(
          transcript: numbered(texts: ["C", "rc"]),
          lastImportedAt: last,
          syncedAt: synced,
          replayRenamesMessages: true,
        );
      }
      expect(await shown(), [...whole, "D"]);
    });
  });

  test("an opening prompt the replay holds under another id gives way to it", () async {
    await import(
      transcript: [
        _prompt(id: "old", text: "Fix it"),
        _prompt(id: "u2", text: "now the tests"),
      ],
      lastImportedAt: null,
      syncedAt: 100,
    );
    await import(
      transcript: [
        _prompt(id: "new", text: "Fix it, please"),
        _prompt(id: "u2", text: "now the tests"),
      ],
      lastImportedAt: 100,
      syncedAt: 200,
    );

    expect(await storedIds(), ["new", "u2"]);
  });

  test("a part whose message never followed gives way to the replay's message", () async {
    for (final id in ["a", "lost"]) {
      await history.repository.upsertPart(
        sessionId: _sessionId,
        storageScope: testAttachmentStorageScope(sessionId: _sessionId),
        part: MessagePart.text(id: "$id-early", sessionID: _sessionId, messageID: id, text: "interim"),
        updatedAt: 50,
      );
    }
    await import(
      transcript: [_reply(id: "a", text: "final")],
      lastImportedAt: null,
      syncedAt: 100,
    );

    expect(await partsWrittenAt(syncedAt: 50), isEmpty);
    expect(await partsWrittenAt(syncedAt: 100), ["a-p"]);
  });

  test("an interrupted message the replay holds under its own id takes nothing from its neighbor", () async {
    final transcript = [_reply(id: "a", text: "first"), _reply(id: "b", text: "same")];
    await import(transcript: transcript, lastImportedAt: null, syncedAt: 100);
    final replaced = await history.repository.replaceSessionMessages(
      sessionId: _sessionId,
      storageScope: testAttachmentStorageScope(sessionId: _sessionId),
      messages: [
        transcript.first,
        _reply(id: "new", text: "same"),
        transcript.last,
      ],
      lastImportedAt: 100,
      watermark: 200,
      backendActivityAt: 200,
      syncedAt: 200,
      interruptedAfterMessageId: "b",
      isTurnOver: true,
      replayRenamesMessages: false,
    );

    expect(replaced, isEmpty);
    expect(await storedIds(), ["a", "new", "b"]);
  });

  group("a live message with a picture, replayed under another id", () {
    Future<void> live({required MessageWithParts message}) async {
      await history.repository.upsertMessage(sessionId: _sessionId, message: message.info, updatedAt: 50);
      for (final part in message.parts) {
        await history.repository.upsertPart(
          sessionId: _sessionId,
          storageScope: testAttachmentStorageScope(sessionId: _sessionId),
          part: part,
          updatedAt: 50,
        );
      }
    }

    for (final (name, replayed) in [
      ("without its file name", _picture),
      ("without its file name and encoded anew", _otherPicture),
    ]) {
      test("shows once when the picture comes back $name", () async {
        await live(
          message: _userMessage(id: "prm_1", text: "hello", picture: null),
        );
        await live(
          message: _reply(id: "live-1", text: "hi"),
        );
        await live(
          message: _userMessage(id: "prm_2", text: "look", picture: (name: "p.png", base64: _picture)),
        );
        await live(
          message: _reply(id: "live-2", text: "a dot"),
        );

        await import(
          transcript: [
            _userMessage(id: "r1", text: "hello", picture: null),
            _reply(id: "r2", text: "hi"),
            _userMessage(id: "r3", text: "look", picture: (name: null, base64: replayed)),
            _reply(id: "r4", text: "a dot"),
          ],
          lastImportedAt: null,
          syncedAt: 100,
        );

        expect(await storedIds(), ["r1", "r2", "r3", "r4"]);
      });
    }

    test("stays when the replay holds only an earlier one with the same text", () async {
      await live(
        message: _userMessage(id: "prm_1", text: "look", picture: (name: "a.png", base64: _picture)),
      );
      await live(
        message: _reply(id: "live-1", text: "a dot"),
      );
      await live(
        message: _userMessage(id: "prm_2", text: "look", picture: (name: "b.png", base64: _otherPicture)),
      );

      await import(
        transcript: [
          _userMessage(id: "r1", text: "look", picture: (name: null, base64: _picture)),
          _reply(id: "r2", text: "a dot"),
        ],
        lastImportedAt: null,
        syncedAt: 100,
      );

      expect(await storedIds(), contains("prm_2"));
    });

    test("stays when its text came without a picture in the replay", () async {
      await live(
        message: _userMessage(id: "prm_1", text: "look", picture: (name: "a.png", base64: _picture)),
      );
      await import(
        transcript: [_userMessage(id: "r1", text: "look", picture: null)],
        lastImportedAt: null,
        syncedAt: 100,
      );

      expect(await storedIds(), containsAll(["prm_1", "r1"]));
    });
  });

  test("the bridge answers other work while a long transcript is compared", () async {
    final transcript = [for (var index = 0; index < 3000; index++) _reply(id: "m$index", text: "text $index " * 20)];
    await import(transcript: transcript, lastImportedAt: null, syncedAt: 100);
    var turns = 0;
    final timer = Timer.periodic(Duration.zero, (_) => turns++);
    await import(
      transcript: [for (final message in transcript) _reply(id: "again-${message.info.id}", text: "other")],
      lastImportedAt: 100,
      syncedAt: 200,
    );
    timer.cancel();

    expect(turns, greaterThan(5));
  });
}

const _sessionId = "ses_a";

String _textOf(MessagePart part) => part is MessagePartText ? part.text : "";

MessageWithParts _reply({required String id, required String text}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: _sessionId,
    agent: "agent",
    modelID: "model",
    providerID: "provider",
    sender: MessageSender.agent,
    time: null,
    notice: null,
  ),
  parts: [MessagePart.text(id: "$id-p", sessionID: _sessionId, messageID: id, text: text)],
);

MessageWithParts _compaction({required String id}) => _reply(id: id, text: "").copyWith(
  parts: [
    MessagePart.compaction(
      id: "$id-p",
      sessionID: _sessionId,
      messageID: id,
      state: const .completed(summary: "summary", freedTokens: null, trigger: null),
    ),
  ],
);

MessageWithParts _prompt({required String id, required String text}) => MessageWithParts(
  info: Message.user(
    id: id,
    sessionID: _sessionId,
    agent: null,
    promptId: null,
    handoff: null,
    invocation: null,
    time: null,
  ),
  parts: [MessagePart.text(id: "$id-p", sessionID: _sessionId, messageID: id, text: text)],
);

MessageWithParts _failedEdit({required String id, required String error}) => _reply(id: id, text: "").copyWith(
  parts: [
    MessagePart.tool(
      id: "$id-p",
      sessionID: _sessionId,
      messageID: id,
      tool: "edit",
      state: ToolState(
        status: ToolStatus.error,
        title: "a.txt",
        shellCommand: null,
        output: null,
        error: error,
      ),
      sesoriTool: null,
      sesoriDetail: null,
    ),
  ],
);

/// Two pictures of one pixel each.
const _picture = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==";
const _otherPicture =
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==";

MessageWithParts _userMessage({
  required String id,
  required String text,
  required ({String? name, String base64})? picture,
}) => MessageWithParts(
  info: Message.user(
    id: id,
    sessionID: _sessionId,
    agent: null,
    time: null,
    promptId: null,
    invocation: null,
    handoff: null,
  ),
  parts: [
    MessagePart.text(id: "$id-p", sessionID: _sessionId, messageID: id, text: text),
    if (picture case (:final name, :final base64))
      MessagePart.file(
        id: "$id-f",
        sessionID: _sessionId,
        messageID: id,
        attachment: MessageAttachment.inlineImage(mime: "image/png", base64: base64, filename: name),
      ),
  ],
);
