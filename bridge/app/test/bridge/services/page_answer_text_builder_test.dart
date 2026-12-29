import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _text = PageAnswerTextBuilder();

PendingPage _page({required List<PageQuestion> questions}) => PendingPage(
  id: "page-1",
  sessionId: "ses-1",
  displaySessionId: null,
  title: "Setup",
  intro: null,
  sections: [
    PageSection(
      heading: "Section",
      body: "A long section body that never reaches the agent.",
      images: const [],
      questions: questions,
    ),
  ],
);

PageQuestion _question({
  required String id,
  required String title,
  required String? body,
  required PageQuestionKind kind,
}) => PageQuestion(id: id, title: title, body: body, images: const [], kind: kind, isRequired: false);

PageOption _option({required String id, required String label, required String? description}) =>
    PageOption(id: id, label: label, description: description, image: null, recommended: false);

final _database = _question(
  id: "db",
  title: "Database",
  body: "Which database should the\nservice use?",
  kind: PageQuestionKind.single(
    options: [
      _option(id: "pg", label: "Postgres", description: "Managed Postgres on RDS, about 40 USD a month."),
      _option(id: "sqlite", label: "SQLite", description: "A file next to the binary."),
    ],
  ),
);

final _name = _question(
  id: "name",
  title: "Name",
  body: "What should the service be called?",
  kind: const PageQuestionKind.text(),
);

final _token = _question(
  id: "token",
  title: "API token",
  body: "Paste the deploy token.",
  kind: const PageQuestionKind.secret(
    name: null,
    note: null,
    form: PageSecretForm.key,
    retention: PageSecretRetention.persistent,
  ),
);

void main() {
  group("PageAnswerTextBuilder.answerLines", () {
    test("an option answer carries the question text and the chosen option's description only", () {
      final lines = _text.answerLines(
        page: _page(questions: [_database]),
        answers: const [
          PageAnswer(
            questionId: "db",
            value: PageAnswerValue.choice(optionId: "pg"),
            note: null,
          ),
        ],
        note: null,
        unanswered: UnansweredQuestions.skipped,
      );

      expect(lines, [
        "- db “Database”: pg “Postgres”",
        "  Asked: “Which database should the service use?”",
        "  pg means: “Managed Postgres on RDS, about 40 USD a month.”",
      ]);
    });

    test("a free-text answer carries the question text and the user's text", () {
      final lines = _text.answerLines(
        page: _page(questions: [_name]),
        answers: const [
          PageAnswer(
            questionId: "name",
            value: PageAnswerValue.text(text: "billing-api"),
            note: null,
          ),
        ],
        note: null,
        unanswered: UnansweredQuestions.skipped,
      );

      expect(lines, ["- name “Name”: “billing-api”", "  Asked: “What should the service be called?”"]);
    });

    test("a secret answer carries its id and the question text, never a value", () {
      final lines = _text.answerLines(
        page: _page(questions: [_token]),
        answers: const [
          PageAnswer(
            questionId: "token",
            value: PageAnswerValue.secretProvided(secretId: "sec-1"),
            note: null,
          ),
        ],
        note: null,
        unanswered: UnansweredQuestions.skipped,
      );

      expect(lines, [
        "- token “API token”: secret provided as secret_id sec-1: a key, kept until the user deletes it; you never see its value",
        "  Asked: “Paste the deploy token.”",
      ]);
    });

    test("a multi-question page gives one block per question, trims long descriptions and skips section bodies", () {
      final longDescription = "word " * 100;
      final screens = _question(
        id: "screens",
        title: "Screens",
        body: null,
        kind: PageQuestionKind.multiple(
          options: [
            _option(id: "home", label: "Home", description: longDescription),
            _option(id: "settings", label: "Settings", description: null),
            _option(id: "about", label: "About", description: "Never chosen."),
          ],
        ),
      );
      final lines = _text.answerLines(
        page: _page(questions: [_database, screens, _name]),
        answers: const [
          PageAnswer(
            questionId: "db",
            value: PageAnswerValue.choice(optionId: "sqlite"),
            note: "Keep it local",
          ),
          PageAnswer(
            questionId: "screens",
            value: PageAnswerValue.choices(optionIds: ["home", "settings"]),
            note: null,
          ),
        ],
        note: "Ship it",
        unanswered: UnansweredQuestions.skipped,
      );

      final trimmed = "${("word " * 100).trim().substring(0, 300).trimRight()}…";
      expect(lines, [
        "- db “Database”: sqlite “SQLite”; note: “Keep it local”",
        "  Asked: “Which database should the service use?”",
        "  sqlite means: “A file next to the binary.”",
        "- screens “Screens”: home “Home”, settings “Settings”",
        "  home means: “$trimmed”",
        "- name “Name”: skipped by the user",
        "Anything else: “Ship it”",
      ]);
      expect(lines.join("\n"), isNot(contains("section body")));
    });

    test("a note without a pick says no option was picked, except on a text question", () {
      final lines = _text.answerLines(
        page: _page(questions: [_database, _name]),
        answers: const [
          PageAnswer(questionId: "db", value: null, note: "Which is faster?"),
          PageAnswer(questionId: "name", value: null, note: "You choose"),
        ],
        note: null,
        unanswered: UnansweredQuestions.skipped,
      );

      expect(lines, contains("- db “Database”: no option picked; note: “Which is faster?”"));
      expect(lines, contains("- name “Name”: no answer; note: “You choose”"));
    });

    test("a question without an answer says what became of it", () {
      for (final (unanswered, text) in [
        (UnansweredQuestions.open, "still open"),
        (UnansweredQuestions.skipped, "skipped by the user"),
        (UnansweredQuestions.closed, "not answered, closed"),
      ]) {
        expect(
          _text.answerLines(
            page: _page(questions: [_name, _token]),
            answers: const [],
            note: null,
            unanswered: unanswered,
          ),
          ["- name “Name”: $text", "- token “API token”: $text"],
        );
        expect(PageAnswerTextBuilder.answerFormat.toLowerCase(), contains("“$text”"));
      }
    });

    test("the cut never splits an emoji", () {
      final question = _question(
        id: "q",
        title: "Q",
        body: "${"a" * 299}🚀 and more",
        kind: const PageQuestionKind.text(),
      );
      final lines = _text.answerLines(
        page: _page(questions: [question]),
        answers: const [
          PageAnswer(
            questionId: "q",
            value: PageAnswerValue.text(text: "x"),
            note: null,
          ),
        ],
        note: null,
        unanswered: UnansweredQuestions.skipped,
      );

      expect(lines[1], "  Asked: “${"a" * 299}🚀…”");
    });

    test("a large page keeps every answer and note but stops the optional lines at the shared budget", () {
      final options = [
        for (var o = 0; o < 12; o++) _option(id: "o$o", label: "Option $o", description: "d" * 300),
      ];
      final questions = [
        for (var q = 0; q < 50; q++)
          _question(
            id: "q$q",
            title: "Q$q",
            body: "b" * 300,
            kind: PageQuestionKind.multiple(options: options),
          ),
      ];
      final lines = _text.answerLines(
        page: _page(questions: questions),
        answers: [
          for (var q = 0; q < 50; q++)
            PageAnswer(
              questionId: "q$q",
              value: PageAnswerValue.choices(optionIds: [for (final option in options) option.id]),
              note: "note $q",
            ),
        ],
        note: "Ship it",
        unanswered: UnansweredQuestions.skipped,
      );

      final optional = lines.where((line) => line.startsWith("  "));
      expect(optional.fold<int>(0, (sum, line) => sum + line.length), lessThanOrEqualTo(4000));
      expect(optional, isNotEmpty);
      expect(lines.where((line) => line.startsWith("- ")), hasLength(50));
      for (var q = 0; q < 50; q++) {
        expect(lines, contains(startsWith("- q$q “Q$q”: o0 “Option 0”")));
        expect(lines, contains(endsWith("; note: “note $q”")));
      }
      expect(lines.last, "Anything else: “Ship it”");
      expect(lines.length, lessThan(100));
    });

    test("a text value on a secret question is never shown", () {
      final lines = _text.answerLines(
        page: _page(questions: [_token]),
        answers: const [
          PageAnswer(
            questionId: "token",
            value: PageAnswerValue.text(text: "sk-live-123"),
            note: null,
          ),
        ],
        note: null,
        unanswered: UnansweredQuestions.skipped,
      );

      expect(lines.first, "- token “API token”: no answer");
      expect(lines.join("\n"), isNot(contains("sk-live-123")));
    });
  });

  group("the user's own line in the chat", () {
    String summary({required List<PageQuestion> questions, required List<PageAnswer> answers, String? note}) =>
        _text.answeredSummary(
          page: _page(questions: questions),
          answers: answers,
          note: note,
        );
    PageQuestion channels({required List<String> labels}) => _question(
      id: "channels",
      title: "Channels",
      body: null,
      kind: PageQuestionKind.multiple(
        options: [
          for (final (index, label) in labels.indexed) _option(id: "o$index", label: label, description: null),
        ],
      ),
    );
    const secret = PageQuestionKind.secret(
      form: PageSecretForm.key,
      retention: PageSecretRetention.persistent,
      name: null,
      note: null,
    );

    test("repeats the pick or the words of a page with one question", () {
      expect(
        summary(
          questions: [_database],
          answers: const [
            PageAnswer(
              questionId: "db",
              value: PageAnswerValue.choice(optionId: "pg"),
              note: "For now.",
            ),
          ],
        ),
        "You picked “Postgres” and added a note.",
      );
      expect(
        summary(
          questions: [_name],
          answers: const [
            PageAnswer(
              questionId: "name",
              value: PageAnswerValue.text(text: "my *new*\nservice"),
              note: null,
            ),
          ],
        ),
        r"You wrote “my \*new\* service”.",
      );
      expect(
        summary(
          questions: [_database],
          answers: const [PageAnswer(questionId: "db", value: null, note: "Neither, use MySQL")],
        ),
        "You wrote “Neither, use MySQL”.",
      );
      expect(
        summary(
          questions: [
            channels(labels: ["Email", "Phone", "Instagram"]),
          ],
          answers: const [
            PageAnswer(
              questionId: "channels",
              value: PageAnswerValue.choices(optionIds: ["o0", "o2"]),
              note: null,
            ),
          ],
        ),
        "You picked “Email” and “Instagram”.",
      );
    });

    test("counts the answers of a page with several questions", () {
      const name = PageAnswer(
        questionId: "name",
        value: PageAnswerValue.text(text: "relay"),
        note: null,
      );
      const database = PageAnswer(questionId: "db", value: null, note: "Any");
      expect(summary(questions: [_database, _name], answers: [database, name]), "You answered 2 questions on “Setup”.");
      expect(summary(questions: [_database, _name], answers: [name]), "You answered 1 question on “Setup”.");
    });

    test("never repeats a secret question's answer or note, and says the title with nothing to repeat", () {
      for (final value in const [
        PageAnswerValue.secretProvided(secretId: "secret-1"),
        PageAnswerValue.secretKey(key: "sk-123"),
        PageAnswerValue.text(text: "sk-123"),
      ]) {
        expect(
          summary(
            questions: [_question(id: "key", title: "Key", body: null, kind: secret)],
            answers: [PageAnswer(questionId: "key", value: value, note: "sk-123")],
          ),
          "You answered “Setup”.",
        );
      }
      expect(
        summary(
          questions: [
            channels(labels: ["Email"]),
          ],
          answers: const [
            PageAnswer(
              questionId: "channels",
              value: PageAnswerValue.choices(optionIds: []),
              note: null,
            ),
          ],
        ),
        "You answered “Setup”.",
      );
    });

    test("says a page was skipped when no question was answered", () {
      const skipped = PageAnswer(questionId: "db", value: null, note: null);
      expect(summary(questions: [_database], answers: const []), "You skipped “Setup”.");
      expect(summary(questions: [_database], answers: const [skipped]), "You skipped “Setup”.");
      expect(summary(questions: [_database, _name], answers: const [skipped]), "You skipped “Setup”.");
      expect(summary(questions: [_database], answers: const [], note: " \n"), "You skipped “Setup”.");
    });

    test("says only that a note was left when nothing else was answered", () {
      expect(
        summary(questions: [_database], answers: const [], note: "Ask me on Monday"),
        "You left a note on “Setup”.",
      );
    });

    test("mentions a note beside several picks, and ignores a blank one", () {
      String picked({required String note}) => summary(
        questions: [
          channels(labels: ["Email", "Phone"]),
        ],
        answers: [
          PageAnswer(
            questionId: "channels",
            value: const PageAnswerValue.choices(optionIds: ["o0", "o1"]),
            note: note,
          ),
        ],
      );
      expect(picked(note: "Email first"), "You picked “Email” and “Phone” and added a note.");
      expect(picked(note: " \n"), "You picked “Email” and “Phone”.");
    });

    // chat_message_style_test.dart renders these same lines.
    test("escapes addresses, so the chat shows them as plain text", () {
      String wrote({required String text}) => summary(
        questions: [_name],
        answers: [
          PageAnswer(
            questionId: "name",
            value: PageAnswerValue.text(text: text),
            note: null,
          ),
        ],
      );
      expect(wrote(text: "use https://example.com/my_page*"), r"You wrote “use https\://example.com/my\_page\*”.");
      expect(
        wrote(text: "see HTTPS://example.com/a_(b)?a=1&b=2 please"),
        r"You wrote “see HTTPS\://example.com/a\_(b)?a=1\&b=2 please”.",
      );
      expect(wrote(text: "WWW.example.com or me@example.com"), r"You wrote “WWW\.example.com or me\@example.com”.");
      final cut = "https://example.com/${"a" * 140}";
      expect(wrote(text: "${cut}bcd"), "You wrote “${cut.replaceFirst(":", r"\:")}…”.");
      expect(wrote(text: "Note: 5 www things."), "You wrote “Note: 5 www things.”.");
    });

    test("cuts a very long answer and says how many more picks there are", () {
      expect(
        summary(
          questions: [_name],
          answers: [
            PageAnswer(
              questionId: "name",
              value: PageAnswerValue.text(text: "😀" * 200),
              note: null,
            ),
          ],
        ),
        "You wrote “${"😀" * 160}…”.",
      );
      final labels = [
        for (final letter in ["a", "b", "c", "d"]) letter * 70,
      ];
      expect(
        summary(
          questions: [channels(labels: labels)],
          answers: const [
            PageAnswer(
              questionId: "channels",
              value: PageAnswerValue.choices(optionIds: ["o0", "o1", "o2", "o3"]),
              note: null,
            ),
          ],
        ),
        "You picked “${labels[0]}”, “${labels[1]}” and 2 more.",
      );
    });
  });
}
