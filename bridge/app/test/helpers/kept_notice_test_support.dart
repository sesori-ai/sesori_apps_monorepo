import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/kept_notice_repository.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";

import "test_helpers.dart";

/// Keeps notices in [database]. Those of a session it does not know are sent
/// without being stored.
KeptNoticeService testKeptNotices({required SessionNoticeService notices, required AppDatabase database}) =>
    KeptNoticeService(
      notices: notices,
      kept: KeptNoticeRepository(
        dao: SesoriToolRecordDao(database: database),
        clock: const Clock(),
        failureReporter: FakeFailureReporter(),
      ),
    );
