import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/database/daos/agent_pages_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/repositories/agent_page_repository.dart";
import "package:sesori_bridge/src/repositories/attachment_thumbnail_builder.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/repositories/mappers/plugin_message_mapper.dart" show SesoriNoticeFrameMapper;
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/agent_page_answer_notice_builder.dart";
import "package:sesori_bridge/src/services/agent_page_service.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/page_draft_service.dart";
import "package:sesori_bridge/src/services/page_submission_validator.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show buildSessionNotice;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show BridgePluginApi;

import "kept_notice_test_support.dart";
import "opening_notice_gate.dart";
import "secret_test_support.dart";
import "single_plugin_repository_test_support.dart";
import "stored_as_plain_notices.dart";
import "test_drive_roots_api.dart";

/// Records the notices instead of prompting sessions. The build runs as it
/// would right before the send, and one with nothing records nothing.
class RecordingSessionNotices() with StoredAsPlainNotices implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> delivered = [];

  /// When set, a delivery waits for it after building its notice, as a real
  /// one waits for the session's turn to end.
  Future<void>? hold;

  /// Sessions whose deliveries never complete, as one waiting on the user.
  final Set<String> stuckSessionIds = {};

  /// When set, a delivery waits for it before building its notice, as a
  /// real one waits while its session's agent is paused.
  Future<void>? holdBeforeBuild;

  /// When set, every notice but an agent's opening one waits while that
  /// agent's opening notice does, and goes out after it, as the real
  /// service holds them.
  SesoriAgentRepository? agents;

  final OpeningNoticeGate _openingGate = OpeningNoticeGate();

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    if (holdBeforeBuild case final held?) await held;
    Future<SessionNoticeOutcome> deliverNow() =>
        _deliverNow(sessionId: sessionId, timing: timing, build: build, onSent: onSent);
    return await switch (agents) {
      final agents? => _openingGate.run(
        agents: agents,
        sessionId: sessionId,
        isOpeningNotice: false,
        deliver: deliverNow,
      ),
      null => deliverNow(),
    };
  }

  Future<SessionNoticeOutcome> _deliverNow({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    // A plain notice is recorded before the first await, as callers that
    // do not await the delivery expect.
    final built = build();
    final notice = built is Future<SessionNotice?> ? await built : built;
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    if (stuckSessionIds.contains(sessionId)) await Completer<void>().future;
    if (hold case final hold?) await hold;
    if (droppedSessionIds.contains(sessionId)) return SessionNoticeOutcome.dropped;
    if (dropNextDelivers > 0) {
      dropNextDelivers--;
      return SessionNoticeOutcome.dropped;
    }
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    await onSent?.call();
    _openingGate.sent();
    return SessionNoticeOutcome.sent;
  }

  /// Sessions whose built notices end dropped, after [hold], as when the
  /// bridge loses the send while it waits for the turn to end.
  final Set<String> droppedSessionIds = {};

  /// How many of the next [deliver]s with a notice to send end dropped, after
  /// [hold], as when the bridge loses one send.
  int dropNextDelivers = 0;

  /// Each wait a [deliverDraft] build asked for, in order.
  final List<Duration?> waitedFor = [];

  /// When set, a [deliverDraft] ends dropped once this many waits were
  /// asked for in all, as when the bridge loses the send while it waits.
  int? dropAfterWaits;

  /// When set, a [deliverDraft] send skips its onSent, as when recording it
  /// failed after the send.
  bool skipOnSent = false;

  /// How many of the next deliveries end dropped, before they build.
  int dropNext = 0;

  /// Builds again right away on a [SessionNoticeWait], as at the session's
  /// next idle.
  @override
  Future<SessionNoticeOutcome> deliverDraft({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNoticeDraft> Function() build,
    required Future<void> Function()? onSent,
    required bool isOpeningNotice,
  }) async {
    if (dropNext > 0) {
      dropNext--;
      return SessionNoticeOutcome.dropped;
    }
    if (holdBeforeBuild case final held?) await held;
    Future<SessionNoticeOutcome> deliverNow() =>
        _deliverDraftNow(sessionId: sessionId, timing: timing, build: build, onSent: onSent);
    return await switch (agents) {
      final agents? => _openingGate.run(
        agents: agents,
        sessionId: sessionId,
        isOpeningNotice: isOpeningNotice,
        deliver: deliverNow,
      ),
      null => deliverNow(),
    };
  }

  Future<SessionNoticeOutcome> _deliverDraftNow({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNoticeDraft> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    while (true) {
      switch (await build()) {
        case SessionNoticeSend(:final notice):
          if (hold case final hold?) await hold;
          delivered.add((sessionId: sessionId, notice: notice, timing: timing));
          if (!skipOnSent) await onSent?.call();
          _openingGate.sent();
          return SessionNoticeOutcome.sent;
        case SessionNoticeNothing():
          return SessionNoticeOutcome.nothingToSend;
        case SessionNoticeWait(:final atMost):
          waitedFor.add(atMost);
          if (waitedFor.length == dropAfterWaits) return SessionNoticeOutcome.dropped;
      }
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A real [PageDraftService], copying page images under [imagesRoot].
PageDraftService buildTestPageDraftService({required String imagesRoot, required SecretService secrets}) =>
    PageDraftService(
      filesystem: FilesystemRepository(
        filesystemApi: const FilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      ),
      images: PromptUploadRepository(filesystemApi: const FilesystemApi(), uploadsRoot: imagesRoot),
      imageReader: const AttachmentThumbnailBuilder(),
      secrets: secrets,
    );

/// A real [AgentPageService] on [database], copying page images under
/// [imagesRoot].
Future<({AgentPageService service, AgentPageRepository pages, SecretService secrets})> buildTestAgentPageService({
  required AppDatabase database,
  required SessionRepository sessions,
  required SessionNoticeService notices,
  required String imagesRoot,
  OsSecretStorageApi? secretStorage,
}) async {
  final pages = AgentPageRepository(dao: AgentPagesDao(database: database));
  final secrets = await loadTestSecretService(database: database, storage: secretStorage);
  return (
    pages: pages,
    secrets: secrets,
    service: AgentPageService(
      pages: pages,
      sessions: sessions,
      pageDrafts: buildTestPageDraftService(imagesRoot: imagesRoot, secrets: secrets),
      validator: const PageSubmissionValidator(),
      archive: ArchivedSessionValidator(sessionRepository: sessions),
      notices: testKeptNotices(notices: notices, database: database),
      secrets: secrets,
      noticeBuilder: const AgentPageAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
    ),
  );
}

/// [buildTestAgentPageService] for handler tests that never send images.
Future<
  ({
    AgentPageService service,
    AgentPageRepository pages,
    RecordingSessionNotices notices,
    SecretService secrets,
  })
>
buildTestAgentPages({
  required AppDatabase database,
  required BridgePluginApi plugin,
  OsSecretStorageApi? secretStorage,
}) async {
  final notices = RecordingSessionNotices();
  final built = await buildTestAgentPageService(
    database: database,
    sessions: singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: database.sessionDao,
      projectsDao: database.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
    ),
    notices: notices,
    imagesRoot: "${Directory.systemTemp.path}/unused-page-images",
    secretStorage: secretStorage,
  );
  return (service: built.service, pages: built.pages, notices: notices, secrets: built.secrets);
}

/// Stores a pending page from [sessionId] and returns its id.
Future<String> addTestPage({required AgentPageRepository pages, required String sessionId}) async {
  final page = await pages.add(
    sessionId: sessionId,
    displaySessionId: null,
    title: "Release plan",
    intro: null,
    sections: const [],
  );
  return page.id;
}

/// [notice] as its session reads it, then the detail the app shows.
String noticeText(SessionNotice notice) => [
  buildSessionNotice(
    summary: notice.summary,
    guidance: notice.guidance,
    reference: notice.reference,
    frame: notice.detail?.toFrame(),
  ),
  jsonEncode(notice.detail?.toJson()),
].join("\n");
