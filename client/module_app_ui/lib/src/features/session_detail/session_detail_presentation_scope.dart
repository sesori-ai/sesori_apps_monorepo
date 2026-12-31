import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../../platform/external_link_opener.dart";
import "question_page/question_page_screen.dart";
import "widgets/external_action_modal.dart";
import "widgets/pending_form_modal.dart";

export "question_page/question_page_screen.dart" show PendingPageCubitFactory;
export "widgets/external_action_modal.dart" show SessionExternalActionCubitFactory;
export "widgets/pending_form_modal.dart" show PendingFormCubitFactory;

/// Product-owned capabilities used by the shared session-detail presentation.
///
/// The mobile and desktop shells provide their own DI-resolved repositories,
/// platform adapters, outbound-link policy, and navigation callback. Shared UI
/// never resolves product dependencies from a service locator.
class const SessionDetailPresentationScope({
  super.key,
  required final SessionDetailCapabilityProvider<MessageImageRepository> messageImageRepository,

  /// Searches the session's whole history from the Prompts screen.
  required final SessionDetailCapabilityProvider<SessionRepository> sessionRepository,
  required final SessionExternalActionCubitFactory createExternalActionCubit,
  required final PendingFormCubitFactory createPendingFormCubit,

  /// Opens an agent's question page, for editing or read-only.
  required final PendingPageCubitFactory createPendingPageCubit,

  /// Loads one file's preview from the connected bridge.
  required final FilePreviewCubitFactory createFilePreviewCubit,
  required final ExternalLinkOpener openExternalLink,
  required final SessionDetailSessionOpener openSession,

  /// Goes back to a session the reader came from, such as a fork's origin:
  /// back when it is the page or selection below, otherwise opened.
  required final SessionDetailSessionReturner returnToSession,
  required final VoidCallback openHarnessSettings,

  /// Opens the settings that hold the connected bridge's YOLO toggle.
  required final VoidCallback openBridgeSettings,

  /// Shows a session's side chats over its page; null on a shell with no
  /// side-chat surface yet, which then offers no side-question entry.
  required final SideChatOpener? openSideChat,
  required super.child,
}) extends InheritedWidget {
  static SessionDetailPresentationScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionDetailPresentationScope>();
    return scope ?? (throw StateError("SessionDetailPresentationScope was not found in the widget tree"));
  }

  /// Null where a session's text shows outside its page, as in Sesori's
  /// first-run opening.
  static SessionDetailPresentationScope? maybeRead(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SessionDetailPresentationScope>();

  static SessionDetailPresentationScope read(BuildContext context) {
    final scope = maybeRead(context);
    return scope ?? (throw StateError("SessionDetailPresentationScope was not found in the widget tree"));
  }

  /// Slides the agent's question page [requestId] up over the session at
  /// [context], under this scope. The page's lookup decides whether it opens
  /// for editing or read-only, or says it no longer exists.
  Future<void> openPage({
    required BuildContext context,
    required String requestId,
    required String sessionId,
    required String? title,
  }) => showQuestionPage(context: context, scope: this, requestId: requestId, sessionId: sessionId, title: title);

  /// This scope again around [child], for a route pushed from below it: the
  /// route's content does not inherit the session page's scope. [openSession]
  /// lets the route close itself before it navigates away.
  SessionDetailPresentationScope around({
    required SessionDetailSessionOpener openSession,
    required Widget child,
  }) => SessionDetailPresentationScope(
    messageImageRepository: messageImageRepository,
    sessionRepository: sessionRepository,
    createExternalActionCubit: createExternalActionCubit,
    createPendingFormCubit: createPendingFormCubit,
    createPendingPageCubit: createPendingPageCubit,
    createFilePreviewCubit: createFilePreviewCubit,
    openExternalLink: openExternalLink,
    openSession: openSession,
    returnToSession: returnToSession,
    openHarnessSettings: openHarnessSettings,
    openBridgeSettings: openBridgeSettings,
    openSideChat: openSideChat,
    child: child,
  );

  @override
  bool updateShouldNotify(SessionDetailPresentationScope oldWidget) =>
      messageImageRepository != oldWidget.messageImageRepository ||
      sessionRepository != oldWidget.sessionRepository ||
      createExternalActionCubit != oldWidget.createExternalActionCubit ||
      createPendingFormCubit != oldWidget.createPendingFormCubit ||
      createPendingPageCubit != oldWidget.createPendingPageCubit ||
      createFilePreviewCubit != oldWidget.createFilePreviewCubit ||
      openExternalLink != oldWidget.openExternalLink ||
      openSession != oldWidget.openSession ||
      returnToSession != oldWidget.returnToSession ||
      openHarnessSettings != oldWidget.openHarnessSettings ||
      openBridgeSettings != oldWidget.openBridgeSettings ||
      openSideChat != oldWidget.openSideChat;
}

typedef SessionDetailCapabilityProvider<T> = T Function();

/// Makes the preview of a file on the chat's computer.
typedef FilePreviewCubitFactory = FilePreviewCubit Function({required FileReference reference});

/// Makes the preview of a file outside a chat, on [computer].
typedef PageFilePreviewCubitFactory = FilePreviewCubit Function({
  required FileReference reference,
  required OnlyComputer computer,
});

typedef SessionDetailSessionOpener = void Function({
  required String projectId,
  required String sessionId,
  required String? sessionTitle,
  required bool readOnly,
});

typedef SessionDetailSessionReturner = void Function({
  required String projectId,
  required String sessionId,
  required String? sessionTitle,
  required bool readOnly,
});

/// Shows the side chats of [sessionId], read-only when [isArchived]. [context]
/// is the entry's, under this scope.
typedef SideChatOpener = void Function({
  required BuildContext context,
  required String sessionId,
  required String pluginId,
  required SideQuestionAvailability availability,
  required bool isArchived,

  /// Asked in a new side chat as it opens, as Send in `/btw` mode does; null
  /// to open the side chats for the user to type or read.
  required String? initialQuestion,
});
