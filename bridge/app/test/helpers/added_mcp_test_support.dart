import "dart:io";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/added_mcp_sign_in_api.dart";
import "package:sesori_bridge/src/api/database/daos/added_mcp_server_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/added_mcp_server_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/added_mcp_server_service.dart";
import "package:sesori_bridge/src/services/added_mcp_setup_service.dart";
import "package:sesori_bridge/src/services/added_mcp_setup_text_builder.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/page_answer_text_builder.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/repositories/added_mcp_sign_in_repository.dart";
import "package:sesori_bridge/src/services/added_mcp_token_service.dart";

import "secret_test_support.dart";

/// The added MCP servers in [database], with their keys in [storage]; by
/// default a store that does not open.
Future<AddedMcpServerRepository> loadTestAddedMcpServers({
  required AppDatabase database,
  OsSecretStorageApi? storage,
}) => AddedMcpServerRepository.load(
  storage: storage ?? FakeOsSecretStorageApi(available: false),
  dao: AddedMcpServerDao(database: database),
  todos: SesoriTodoDao(database: database),
  clock: clock,
);

/// Sesori's requests for added MCP servers, over [inbox] and [servers].
AddedMcpSetupService buildTestAddedMcpSetup({
  required SesoriAgentRepository agents,
  required AddedMcpServerService servers,
  required InboxService inbox,
  required SessionNoticeService notices,
}) => AddedMcpSetupService(
  agents: agents,
  servers: servers,
  inbox: inbox,
  notices: notices,
  texts: const AddedMcpSetupTextBuilder(text: PageAnswerTextBuilder()),
);

/// Renews the sign-ins of [servers] at sign-in servers of the test's own.
AddedMcpTokenService testAddedMcpTokens({
  required AddedMcpServerRepository servers,
  required Clock clock,
}) => AddedMcpTokenService(
  servers: servers,
  signIns: testAddedMcpSignIns(clock: clock),
  clock: clock,
);

/// Signs in only at addresses of this computer.
AddedMcpSignInRepository testAddedMcpSignIns({required Clock clock}) => AddedMcpSignInRepository(
  api: AddedMcpSignInApi(
    limit: AddedMcpSignInApi.defaultLimit,
    lookup: (host) async => [InternetAddress(host)],
  ),
  clock: clock,
);
