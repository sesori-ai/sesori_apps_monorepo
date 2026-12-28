import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../../../../services/inbox_service.dart";
import "../../../../services/issue_report_service.dart";
import "../../../../services/user_notification_service.dart";
import "../pages/page_tool.dart";

/// The tools Sesori's orchestrator files questions and To-dos for the user
/// with, and the ones Sesori and its agents report Sesori's own problems and
/// notify the user's phone with.
enum InboxTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  fileQuestionPage(
    wireName: "file_question_page",
    readOnly: false,
    description:
        "File a question page in the user's Questions inbox in the Sesori app: for decisions, choices between "
        "options, or input only the user can give. It never blocks you: keep working, and the user's answers "
        "come back to you later as a Sesori notice. The user may submit with some questions unanswered. Until "
        "the user opens the page you can add questions with add_to_question_page, so collect related questions "
        "on one page instead of filing several. $pageFormatGuide $pageWritingGuide Put choices you made without "
        "asking in a “Decided without asking” section, one line each. The user picks in settings which priorities "
        "notify their "
        "phone; high and urgent by default. When a page goes stale, or the user answers it in chat, change it "
        "with update_question_page or withdraw it with dismiss_question_page rather than leaving it waiting. The user may instead reject the whole page: then "
        "act on none of its questions, follow up in chat on their note if they left one, and otherwise take it "
        "as “not now”. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "title": {"type": "string"},
        "intro": pageIntroSchema,
        "sections": {"type": "array", "items": questionPageSectionSchema},
        "priority": _prioritySchema,
        "for_agent": _forAgentSchema,
        "opening": {
          "type": "string",
          "enum": ["past_sessions", "offer"],
          "description":
              "Only for the two first-run pages your first-run guidance names, which the app shows as one-tap cards "
              "in your chat: past_sessions for the past-sessions question, offer for your first offer. Leave it out "
              "on every other page.",
        },
      },
      "required": ["title", "sections"],
      "additionalProperties": false,
    },
  ),
  listQuestionPages(
    wireName: "list_question_pages",
    readOnly: true,
    description:
        "List the question pages in your profile. By default the open ones, oldest first, with whether the user has "
        "opened each, and what they sent on one they sent back to refine or answered in part. "
        "With status settled or all, also the pages the user answered or "
        "rejected or you withdrew, most recently settled first, up to 20, with each page's answers: the chosen "
        "options, text answers and notes; the time of a finished page is when the work after it ended, not when the "
        "user answered. Before asking the user something, search their earlier answers with "
        "status all and a query so you don't ask a decision they already made. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "status": {
          "type": "string",
          "enum": ["waiting", "settled", "all"],
          "description": "waiting by default. settled is answered, rejected or withdrawn pages; all is both.",
        },
        "query": {
          "type": "string",
          "description":
              "Lists only pages whose title, questions, chosen options, text answers, notes or withdraw reason "
              "contain this text, ignoring case. Leave it out to list them all.",
        },
      },
      "additionalProperties": false,
    },
  ),
  addToQuestionPage(
    wireName: "add_to_question_page",
    readOnly: false,
    description:
        "Add sections and questions to a waiting question page. Refused once the user has opened the page (use "
        "update_question_page instead) or once it is answered, rejected or withdrawn (file a new page). The "
        "limits count the whole page, and question ids stay unique across it. Find ids with list_question_pages. "
        "Write as for file_question_page: short sections, bullets over paragraphs, one idea per option "
        "description. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "page_id": {"type": "string"},
        "sections": {"type": "array", "items": questionPageSectionSchema},
      },
      "required": ["page_id", "sections"],
      "additionalProperties": false,
    },
  ),
  updateQuestionPage(
    wireName: "update_question_page",
    readOnly: false,
    description:
        "Replace the title, intro and sections of a waiting question page, even after the user opened it: use it "
        "when the page went stale. The user sees it marked updated. Keep a question's id to keep the user's draft "
        "answer to it, and give a question whose meaning changed a new id. It also changes a page the user answered, "
        "also in part, sent back to refine or rejected, until its work item is completed: that gives the page back to "
        "the user, marked updated, and completes the work item. That is refused until Sesori, and the agent it is "
        "for, were told what the user did. Then list only what is still to ask: the answers they gave stay on the "
        "page as sent, and an answered question is refused under its old id. "
        "Refused otherwise once the page is answered, rejected or withdrawn. Same sections, "
        "limits and writing as file_question_page. Find ids with list_question_pages. An agent changes only a page "
        "filed for it, and only to give it back like this; $_wordingRule",
    inputSchema: {
      "type": "object",
      "properties": {
        "page_id": {"type": "string"},
        "title": {"type": "string"},
        "intro": pageIntroSchema,
        "sections": {"type": "array", "items": questionPageSectionSchema},
        "what_changed": {
          "type": "string",
          "maxLength": InboxService.maxWhatChangedLength,
          "description":
              "One short line for the user on what is different, shown on the page. Always give it when the page goes "
              "back to them.",
        },
      },
      "required": ["page_id", "title", "sections"],
      "additionalProperties": false,
    },
  ),
  dismissQuestionPage(
    wireName: "dismiss_question_page",
    readOnly: false,
    description:
        "Withdraw a waiting question page the user no longer needs to answer, for example because it went stale "
        "or the user answered it in chat. It leaves the user's Questions and shows as withdrawn, with your reason, "
        "among the answered pages; one they answered in part shows as answered. Refused once the page is answered or rejected. Find ids with "
        "list_question_pages. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "page_id": {"type": "string"},
        "reason": {
          "type": "string",
          "minLength": 1,
          "maxLength": InboxService.maxWithdrawReasonLength,
          "description": "Shown to the user: one short line on why the page is withdrawn.",
        },
      },
      "required": ["page_id", "reason"],
      "additionalProperties": false,
    },
  ),
  fileTodo(
    wireName: "file_todo",
    readOnly: false,
    description:
        "File a To-do in the user's To-dos in the Sesori app: something only the user can do, such as signing, "
        "paying or logging in. Before filing, check that no agent can do it with the access it has and that it is not "
        "done already, never a test an agent could run. When it asks for account access, ask for the narrowest the "
        "provider enforces. Write the details as step-by-step instructions with links by default, and give a "
        "one-line summary for the list row (without one the app shows the first line of the details). It never "
        "blocks you; the user marks it done, rejects it, or sends it back for you to refine, each with an optional "
        "note, and that comes back to you later as a Sesori notice. Refine it with update_todo. When a To-do goes "
        "stale or is "
        "replaced, withdraw it with withdraw_todo instead of filing a second one. The user picks in settings which "
        "priorities notify their phone; high and urgent by default. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "title": {"type": "string", "minLength": 1, "description": "Up to 200 characters."},
        "details": _detailsSchema,
        "summary": _summarySchema,
        "priority": _prioritySchema,
        "for_agent": _forAgentSchema,
        "mcp_server": {
          "type": "string",
          "minLength": 1,
          "description":
              "Only when the To-do is to sign in to an MCP server: the server's name as the harness lists it. The "
              "app then shows a Sign in button that opens that server in the MCP list of the for_agent agent's "
              "session (yours when for_agent is left out), and the To-do settles as done by itself once the "
              "sign-in succeeds. Older apps show only the details, so still write them as steps.",
        },
      },
      "required": ["title", "details"],
      "additionalProperties": false,
    },
  ),
  listTodos(
    wireName: "list_todos",
    readOnly: true,
    description:
        "List the To-dos waiting for the user or sent back by them to refine, oldest first, with their ids and any "
        "refine request. "
        "Sesori only.",
    inputSchema: {"type": "object", "properties": {}, "additionalProperties": false},
  ),
  updateTodo(
    wireName: "update_todo",
    readOnly: false,
    description:
        "Change a waiting To-do in place, for example to refine it with step-by-step instructions when the user "
        "sent it back. When anything changed, rewrite `details` as the current state: what is still left to do, with "
        "done steps dropped, never an “Update:” paragraph. Use `append_details` only to add a new step. Change its "
        "`title` when it no longer names what is left, its `summary`, and answer the user's refine request with a "
        "short `reply` line. While a refine request is "
        "open, name it with `question_revision` (from its notice or list_todos): the update answers it, and is "
        "refused when the user sent a newer one meanwhile. The user sees the To-do marked updated; no earlier "
        "version is kept. Changing a To-do the user sent back, did or rejected, until its work item is completed, "
        "gives it back to the user and completes the work item. That is refused until Sesori, and the agent it is for, "
        "were told what the user did. Refused otherwise once the To-do is done, rejected "
        "or withdrawn. Find ids with list_todos. An agent changes only a To-do filed for it, and only to give it "
        "back like this; $_wordingRule",
    inputSchema: {
      "type": "object",
      "properties": {
        "todo_id": {"type": "string"},
        "title": {
          "type": "string",
          "minLength": 1,
          "maxLength": InboxService.maxTodoTitleLength,
          "description": "Replaces the title. Up to 200 characters.",
        },
        "details": {
          "type": "string",
          "minLength": 1,
          "maxLength": InboxService.maxTodoDetailsLength,
          "description": "Replaces the details. Markdown, up to 16,000 characters: the steps, with links.",
        },
        "append_details": {
          "type": "string",
          "minLength": 1,
          "maxLength": InboxService.maxTodoDetailsLength,
          "description":
              "Added after the current details, only for a new step. Never for status updates: rewrite `details` "
              "instead. Markdown; the whole stays up to 16,000 characters.",
        },
        "summary": _summarySchema,
        "reply": {
          "type": "string",
          "minLength": 1,
          "maxLength": InboxService.maxTodoReplyLength,
          "description": "Shown under the user's refine request: one short line answering it. Only when they sent one.",
        },
        "question_revision": {
          "type": "integer",
          "description":
              "The revision of the user's open refine request this update answers, from its notice or "
              "list_todos. Required while one is open; omit it when none is.",
        },
      },
      "required": ["todo_id"],
      "additionalProperties": false,
    },
  ),
  withdrawTodo(
    wireName: "withdraw_todo",
    readOnly: false,
    description:
        "Withdraw a waiting To-do the user no longer needs to do, for example because it went stale or a new one "
        "replaces it. It leaves the user's To-dos and shows as withdrawn, with your reason, among the settled ones. "
        "Refused once the To-do is done, rejected or withdrawn. Sesori withdraws any To-do and finds ids with "
        "list_todos. An agent withdraws only an issue report it filed itself, by the id report_issue returned, for "
        "example once its fix merged.",
    inputSchema: {
      "type": "object",
      "properties": {
        "todo_id": {"type": "string"},
        "reason": {
          "type": "string",
          "minLength": 1,
          "maxLength": InboxService.maxWithdrawReasonLength,
          "description": "Shown to the user: one short line on why the To-do is withdrawn.",
        },
      },
      "required": ["todo_id", "reason"],
      "additionalProperties": false,
    },
  ),
  reportIssue(
    wireName: "report_issue",
    readOnly: false,
    description:
        "Report a problem with Sesori itself to the Sesori team: the bridge, the Sesori app, the relay or Sesori's "
        "tools, such as a tool that fails or answers wrongly, or a message that never arrives. Never for a bug in "
        "the user's own project. The bridge removes paths, names, emails and "
        "secrets it recognizes, adds the Sesori and harness versions, and files the draft in the user's To-dos. The "
        "user reviews it, may edit or discard it, and only they send it: nothing leaves without their approval. "
        "It never blocks you; carry on with your work, and whether they sent or discarded it comes back to you as a "
        "Sesori notice. A report can't be changed once filed, but you can withdraw it with withdraw_todo while it "
        "waits. Write it so the team can act on it: what you did, "
        "what you expected and what happened instead. At most 3 reports wait at once, 5 a day, and a title matching "
        "a waiting report, or one the user discarded in the last 7 days, is refused. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "title": {
          "type": "string",
          "minLength": 1,
          "maxLength": IssueReportService.maxTitleLength,
          "description": "One line naming the problem, up to 200 characters.",
        },
        "description": {
          "type": "string",
          "minLength": 1,
          "maxLength": IssueReportService.maxDescriptionLength,
          "description":
              "Markdown, up to 8,000 characters: what you did, what you expected, what happened instead, and how "
              "often.",
        },
        "excerpt": {
          "type": "string",
          "minLength": 1,
          "maxLength": IssueReportService.maxExcerptLength,
          "description":
              "The error output or log lines that show the problem, quoted as they are, up to 16,000 characters. "
              "The user chooses whether to attach it.",
        },
        "priority": _prioritySchema,
      },
      "required": ["title", "description"],
      "additionalProperties": false,
    },
  ),
  notifyUser(
    wireName: "notify_user",
    readOnly: false,
    description:
        "Notify the user's phone. Rare by design: most work never needs it. Use kind `requested` only when the user "
        "asked to be told about exactly this, and name their request in `reason`. Use kind `urgent` only when "
        "something critical can't wait for them to open the app, such as production being down. Never for "
        "progress, done messages, summaries or FYIs: those go in your normal report. Each notification also lands in the "
        "user's To-dos and opens your chat. The result says whether it reached a device and, if not, why. Never "
        "send a notification again because it was not delivered, and never retry in a loop: an undelivered urgent "
        "one waits as an urgent To-do the user sees when they open the app, and an undelivered requested one "
        "belongs in one line of your next report. One urgent notification per sender every 10 minutes. Sesori and "
        "its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "kind": {
          "type": "string",
          "enum": ["requested", "urgent"],
          "description": "requested: the user asked to be told. urgent: critical, and it can't wait.",
        },
        "title": {
          "type": "string",
          "minLength": 1,
          "maxLength": UserNotificationService.maxTitleLength,
          "description": "Shown on the lock screen after your name: what happened, in a few words.",
        },
        "body": {
          "type": "string",
          "minLength": 1,
          "maxLength": UserNotificationService.maxBodyLength,
          "description": "One or two short sentences with the detail the user needs. Plain text.",
        },
        "reason": {
          "type": "string",
          "minLength": 1,
          "maxLength": UserNotificationService.maxReasonLength,
          "description":
              "Shown to the user as why you notified them. For requested, the request they made, such as "
              "\"You asked to hear when a flight to Lisbon is under €500\"; for urgent, why it can't wait.",
        },
      },
      "required": ["kind", "title", "body", "reason"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}

/// The bridge can't tell which items these are, so the tools say it.
const String _wordingRule =
    "ask Sesori with message_sesori to change one that holds public text or asks for approval of exact wording.";

const Map<String, Object?> _detailsSchema = {
  "type": "string",
  "minLength": 1,
  "maxLength": InboxService.maxTodoDetailsLength,
  "description": "Markdown, up to 16,000 characters: the steps, with links.",
};

const Map<String, Object?> _summarySchema = {
  "type": "string",
  "minLength": 1,
  "maxLength": InboxService.maxTodoSummaryLength,
  "description": "One short line for the list row.",
};

const Map<String, Object?> _prioritySchema = {
  "type": "string",
  "enum": ["urgent", "high", "normal", "whenever"],
  "description":
      "normal by default. The user picks in settings which priorities notify their phone; high and urgent by "
      "default. Use urgent only when work is blocked on it.",
};

const Map<String, Object?> _forAgentSchema = {
  "type": "string",
  "description":
      "The id of one of your agents this is for, shown as a tag. The bridge tells the agent the item's id as you "
      "file it, so it can wait on it, and sends it the answer; answers still come to you. Leave it out when the "
      "item is for no agent, such as your own questions. Find ids with list_agents.",
};
