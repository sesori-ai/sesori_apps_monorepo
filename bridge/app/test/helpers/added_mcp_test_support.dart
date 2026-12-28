import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/added_mcp_server_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/os_secret_storage_api.dart";
import "package:sesori_bridge/src/repositories/added_mcp_server_repository.dart";

import "secret_test_support.dart";

/// The added MCP servers in [database], with their keys in [storage]; by
/// default a store that does not open.
Future<AddedMcpServerRepository> loadTestAddedMcpServers({
  required AppDatabase database,
  OsSecretStorageApi? storage,
}) => AddedMcpServerRepository.load(
  storage: storage ?? FakeOsSecretStorageApi(available: false),
  dao: AddedMcpServerDao(database: database),
  clock: clock,
);
