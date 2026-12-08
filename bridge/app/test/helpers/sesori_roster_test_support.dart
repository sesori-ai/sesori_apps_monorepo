import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_agent_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";

/// The Sesori profiles stored in [database].
Future<SesoriProfileRepository> loadTestSesoriProfiles({required AppDatabase database}) => SesoriProfileRepository.load(
  dao: SesoriProfileDao(database: database),
  clock: clock,
);

/// The Sesori orchestrators and agents stored in [database].
Future<SesoriAgentRepository> loadTestSesoriAgents({required AppDatabase database}) => SesoriAgentRepository.load(
  dao: SesoriAgentDao(database: database),
  clock: clock,
);
