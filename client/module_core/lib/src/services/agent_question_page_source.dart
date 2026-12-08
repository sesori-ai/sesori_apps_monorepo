import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../foundation/models/page_draft.dart";
import "pending_page_service.dart";
import "question_page_source.dart";

/// An agent's question page [requestId], asked in session [sessionId] through
/// the question pipeline.
@injectable
class AgentQuestionPageSource({
  required final PendingPageService _service,
  required final ConnectionService _connectionService,
  @factoryParam required final String requestId,
  @factoryParam required final String sessionId,
}) implements DismissibleQuestionPageSource {
  @override
  String get pageId => requestId;

  @override
  bool get requiresAnswers => true;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => _connectionService.events.expand(
    (event) => switch (event.data) {
      SesoriQuestionReplied(requestID: final id) when id == requestId => const [PageSettledElsewhere.answered],
      SesoriQuestionRejected(requestID: final id) when id == requestId => const [PageSettledElsewhere.dismissed],
      _ => const <PageSettledElsewhere>[],
    },
  );

  @override
  Future<PageLookupResponse> lookup() => _service.lookup(requestId: requestId, sessionId: sessionId);

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) =>
      _service.submit(page: page, draft: draft);

  @override
  Future<void> dismiss({required PendingPage page}) => _service.dismiss(page: page);
}
