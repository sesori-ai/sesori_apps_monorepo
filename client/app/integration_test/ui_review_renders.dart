// Fixture renders of sheets a dev bridge cannot reach on demand (a live
// permission or question request, the founder call, an outdated bridge, edit
// refusals). Presented on the live app so theme and fonts match the real app.
import "dart:async";

import "package:flutter/widgets.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/edit_message_dialogs.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

Future<bool> _noLink({required Uri url, required UrlLaunchMode mode}) async => true;

void showRendered({required BuildContext context, required String name}) {
  final Future<Object?> shown = switch (name) {
    "permission" => PermissionModal.show(
      context,
      permission: const SesoriPermissionAsked(
        requestID: "uir-permission",
        sessionID: "ses_uir_agent_web",
        displaySessionId: "ses_uir_agent_web",
        tool: "bash",
        description: "npm run build && npm test -- --watch=false",
        allowAlways: true,
      ),
      requestedBy: "Web",
      harnessName: "Claude Code",
      onReply: ({required requestId, required sessionId, required reply}) {},
      isPendingStream: const Stream<bool>.empty(),
      isPending: () => true,
      openExternalLink: _noLink,
    ),
    "question" => QuestionModal.show(
      context,
      question: const SesoriQuestionAsked(
        id: "uir-question",
        sessionID: "ses_uir_agent_web",
        displaySessionId: null,
        questions: [
          QuestionInfo(
            header: "Checkout layout",
            question: "Should the order summary sit beside the form or above it on tablets?",
            options: [
              QuestionOption(label: "Beside the form", description: "Two columns from 768 px up."),
              QuestionOption(label: "Above the form", description: "One column everywhere, summary collapsible."),
            ],
            multiple: false,
            custom: true,
          ),
        ],
      ),
      onReply: (requestId, answers) {},
      onReject: (requestId) {},
      isPendingStream: const Stream<bool>.empty(),
      isPending: () => true,
      openExternalLink: _noLink,
    ),
    "founder-call" => showFounderCallSheet(
      context: context,
      copy: const FounderCallCopy(title: null, message: null, buttonLabel: null),
    ),
    "bridge-update" => showBridgeUpdateSheet(context: context),
    "edit-unavailable" => showEditUnavailableDialog(context: context, refusal: MessageEditRefusal.sentMidTurn),
    "edit-busy" => showEditBusyDialog(context: context),
    _ => throw ArgumentError("unknown render $name"),
  };
  unawaited(shown);
}
