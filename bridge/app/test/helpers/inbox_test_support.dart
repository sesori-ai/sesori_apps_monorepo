import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/inbox_relay_repository.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/inbox_answer_notice_builder.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:test/test.dart";

import "agent_page_test_support.dart";
import "fake_mcp_repository.dart";
import "fake_pull_request_watch_service.dart";
import "secret_test_support.dart";
import "sesori_roster_test_support.dart";

/// A bridge's inbox over [database], which sends its notices to [notices].
Future<InboxService> loadTestInbox({
  required AppDatabase database,
  required SesoriAgentRepository agents,
  required SessionNoticeService notices,
}) async {
  final imagesRoot = Directory.systemTemp.createTempSync("inbox_test_");
  addTearDown(() => imagesRoot.deleteSync(recursive: true));
  final pages = QuestionPageRepository(
    dao: SesoriQuestionPageDao(database: database),
    clock: clock,
  );
  final todos = TodoRepository(
    dao: SesoriTodoDao(database: database),
    clock: clock,
  );
  final records = SesoriToolRecordDao(database: database);
  final work = WorkListService(
    agents: agents,
    work: WorkListRepository(dao: records),
    pages: pages,
    todos: todos,
    pullRequests: FakePullRequestWatchService(),
    notices: notices,
    clock: clock,
  );
  final secrets = await loadTestSecretService(database: database);
  final inbox = InboxService(
    agents: agents,
    profiles: await loadTestSesoriProfiles(database: database),
    pages: pages,
    todos: todos,
    pageDrafts: buildTestPageDraftService(imagesRoot: imagesRoot.path, secrets: secrets),
    validator: const PageSubmissionValidator(),
    notices: notices,
    answerNotices: const InboxAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
    work: work,
    messages: SesoriMessageService(
      agents: agents,
      messages: SesoriMessageRepository(dao: records, clock: clock),
      notices: notices,
      work: work,
      holds: SesoriMessageHoldTracker(),
    ),
    secrets: secrets,
    mcp: FakeMcpRepository(),
    relays: InboxRelayRepository(dao: records, clock: clock),
  );
  addTearDown(inbox.dispose);
  return inbox;
}
