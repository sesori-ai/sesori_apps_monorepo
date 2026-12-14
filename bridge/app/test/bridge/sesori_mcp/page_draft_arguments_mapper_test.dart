import "package:sesori_bridge/src/routing/sesori_mcp/groups/pages/page_draft_arguments_mapper.dart";
import "package:sesori_bridge/src/routing/sesori_mcp/models/sesori_mcp_tool_arguments.dart";
import "package:sesori_bridge/src/services/page_draft_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show InvalidToolArguments;
import "package:test/test.dart";

void main() {
  const mapper = PageDraftArgumentsMapper();

  List<PageSectionDraft> sections({required Map<String, Object?> question, required bool secrets}) => mapper.sections(
    sections: [
      PageSectionArgument.fromJson({
        "questions": [question],
      }),
    ],
    secrets: secrets,
  );

  test("a secret question on a question page parses its form and retention", () {
    final draft = sections(
      question: {
        "id": "q1",
        "title": "GitHub login",
        "kind": "secret",
        "secret_form": "username_password",
        "secret_retention": "ephemeral",
      },
      secrets: true,
    );

    expect(
      draft.single.questions.single.kind,
      isA<PageSecretDraft>()
          .having((kind) => kind.form, "form", PageSecretForm.usernamePassword)
          .having((kind) => kind.retention, "retention", PageSecretRetention.ephemeral),
    );
  });

  test("a secret question needs its form and retention", () {
    for (final (field, question) in [
      ("secret_form", {"id": "q1", "title": "Key", "kind": "secret", "secret_retention": "ephemeral"}),
      ("secret_retention", {"id": "q1", "title": "Key", "kind": "secret", "secret_form": "key"}),
    ]) {
      expect(
        () => sections(question: question, secrets: true),
        throwsA(
          isA<InvalidToolArguments>().having(
            (error) => error.reason,
            "reason",
            "sections[0].questions[0].$field is required when its kind is secret.",
          ),
        ),
      );
    }
  });

  test("send_page takes no secret question", () {
    expect(
      () => sections(
        question: {
          "id": "q1",
          "title": "Key",
          "kind": "secret",
          "secret_form": "key",
          "secret_retention": "ephemeral",
        },
        secrets: false,
      ),
      throwsA(isA<InvalidToolArguments>()),
    );
  });
}
