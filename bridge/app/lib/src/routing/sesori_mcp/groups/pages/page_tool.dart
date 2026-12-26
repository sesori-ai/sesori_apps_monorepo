import "package:sesori_shared/sesori_shared.dart" show UpdateSecretRequest;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../secrets/secret_label_texts.dart";

/// The page tools Sesori's MCP server offers.
enum PageTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  sendPage(
    wireName: "send_page",
    readOnly: true,
    description:
        "Ask the user on a page in the Sesori app, on whichever device they pick up: for decisions, choices "
        "between options, or input you need from them, especially several questions at once or anything that "
        "needs images. Also shows information that needs no answer. Returns at once; Sesori messages this "
        "session with the user's answers, or that they closed the page, so don't wait or poll for it, and don't "
        "ask the same thing in chat too. A page has sections, each with an optional heading, a Markdown body, "
        "images and questions. Question kinds: single (pick one option), multiple (pick any options) or text "
        "(free text). Sesori gives every question its own note field and ends every page with a free-text "
        '"Anything else?" field, so do not add your own catch-all question such as "Anything else?" or '
        '"Other comments". '
        "$pageWritingGuide "
        "Images are absolute paths to png, jpg, gif or webp files, copied when sent. Limits: title 200 "
        "characters, 20 images (20 MiB each, 50 MiB in all), 50 questions, 12 options per question. "
        "Question ids are unique in the page and option ids in their question.",
    inputSchema: {
      "type": "object",
      "properties": {
        "title": {"type": "string"},
        "intro": pageIntroSchema,
        "sections": {"type": "array", "items": pageSectionSchema},
      },
      "required": ["title", "sections"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}

/// A question page's kinds and limits, for file_question_page, whose
/// harness may not list send_page.
const String pageFormatGuide =
    "Question kinds: single, multiple, text or secret (an API key or login, see the kind field). Every question gets a note field and the page ends with an "
    '"Anything else?" field, so add no catch-all question. Images are absolute paths to png, jpg, gif or webp files. '
    "Limits: title 200 characters, 20 images (20 MiB each, 50 MiB in all), 50 questions, 12 options per question.";

/// How to write a page that reads well on a phone and asks well, for every
/// tool that takes one.
const String pageWritingGuide =
    "Check the premise in the code, the app or the live state before you ask. Say what the user sees today and what "
    "would change, with one example, naming things as the app shows them. Options must really differ. Mark the one "
    "you would pick as recommended, and offer leaving things as they are when that is a real choice. For a choice "
    "about how something looks, show an image per option. Write for a phone screen. The intro is at most two short "
    "sentences of context, or leave it out; put details in a section body. In bodies, prefer a short bulleted list "
    "to paragraphs, one idea per bullet, and separate paragraphs with a blank line. An option's label names the "
    "choice in a few words; its description adds one idea in one sentence.";

/// The schema of a page's intro, for every tool that takes a page.
const Map<String, Object?> pageIntroSchema = {
  "type": "string",
  "description": "Markdown under the title: at most 2 short sentences. Put details in a section body.",
};

const String _bodyDescription = "Markdown. Prefer bullets to paragraphs; one idea per bullet.";

const Map<String, Object?> _pageImageSchema = {
  "type": "object",
  "properties": {
    "path": {"type": "string", "description": "Absolute path."},
    "caption": {"type": "string"},
  },
  "required": ["path"],
  "additionalProperties": false,
};

const Map<String, Object?> _pageImagesSchema = {"type": "array", "items": _pageImageSchema};

const Map<String, Object?> _pageOptionSchema = {
  "type": "object",
  "properties": {
    "id": {"type": "string"},
    "label": {"type": "string", "description": "A few words naming the choice."},
    "description": {
      "type": "string",
      "description":
          "Markdown, one sentence: what sets this option apart, such as what it costs or changes. Don't repeat the "
          "label.",
    },
    "image": _pageImageSchema,
    "recommended": {"type": "boolean", "description": "Shows a label; never preselected."},
  },
  "required": ["id", "label"],
  "additionalProperties": false,
};

const Map<String, Object?> _pageQuestionLeadingProperties = {
  "id": {"type": "string"},
  "title": {"type": "string"},
  "body": {"type": "string", "description": _bodyDescription},
  "images": _pageImagesSchema,
};

const Map<String, Object?> _pageQuestionTrailingProperties = {
  "options": {
    "type": "array",
    "items": _pageOptionSchema,
    "description": "single and multiple only.",
  },
  "required": {
    "type": "boolean",
    "description": "send_page: must be answered to submit; a question page allows skipping it. false by default.",
  },
};

const Map<String, Object?> _pageQuestionSchema = {
  "type": "object",
  "properties": {
    ..._pageQuestionLeadingProperties,
    "kind": {
      "type": "string",
      "enum": ["single", "multiple", "text"],
    },
    ..._pageQuestionTrailingProperties,
  },
  "required": ["id", "title", "kind"],
  "additionalProperties": false,
};

/// A question on a question page, which may also ask for a secret.
const Map<String, Object?> _questionPageQuestionSchema = {
  "type": "object",
  "properties": {
    ..._pageQuestionLeadingProperties,
    "kind": {
      "type": "string",
      "enum": ["single", "multiple", "text", "secret"],
      "description":
          "secret asks for an API key, token or login in a masked field, the only way to ask for one: never in "
          "chat, a text question or a To-do. The value never reaches you or any chat: the answer gives a secret id "
          "to use with run_with_secret, and forget_secret when you are done. A secret question is never required.",
    },
    ..._pageQuestionTrailingProperties,
    "secret_form": {
      "type": "string",
      "enum": ["key", "username_password"],
      "description": "secret only, and required for it: key for one value such as an API key or token, username_password for a login.",
    },
    "secret_name": {
      "type": "string",
      "description":
          "secret only, and required for it: the name the secret is kept under, up to ${UpdateSecretRequest.maxTitleLength} "
          "characters. $secretNameAdvice",
    },
    "secret_note": {
      "type": "string",
      "description": "secret only: $secretNoteAdvice",
    },
    "secret_retention": {
      "type": "string",
      "enum": ["ephemeral", "persistent"],
      "description":
          "secret only, and required for it. ephemeral: kept 1 day in the bridge's memory and lost when it "
          "restarts. persistent: kept in this computer's secret store until the user removes it in Settings › "
          "Secrets, where the computer offers one; the inbox instructions say whether this one does.",
    },
  },
  "required": ["id", "title", "kind"],
  "additionalProperties": false,
};

const Map<String, Object?> _pageSectionProperties = {
  "heading": {"type": "string"},
  "body": {"type": "string", "description": _bodyDescription},
  "images": _pageImagesSchema,
};

const String _questionsDescription = 'No catch-all "Anything else?" question: the page already ends with one.';

/// One page section, for send_page.
const Map<String, Object?> pageSectionSchema = {
  "type": "object",
  "properties": {
    ..._pageSectionProperties,
    "questions": {"type": "array", "items": _pageQuestionSchema, "description": _questionsDescription},
  },
  "additionalProperties": false,
};

/// One section of a question page, whose questions may ask for a secret.
const Map<String, Object?> questionPageSectionSchema = {
  "type": "object",
  "properties": {
    ..._pageSectionProperties,
    "questions": {"type": "array", "items": _questionPageQuestionSchema, "description": _questionsDescription},
  },
  "additionalProperties": false,
};
