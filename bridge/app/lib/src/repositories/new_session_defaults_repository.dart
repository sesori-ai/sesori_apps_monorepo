import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/new_session_defaults_dao.dart";
import "../api/database/database.dart";

class NewSessionDefaultsRepository({required final NewSessionDefaultsDao _dao}) {
  Future<SessionPromptDefaults?> read({required String pluginId}) async {
    final row = await _dao.getRow(pluginId: pluginId);
    if (row == null || (row.agent == null && row.agentModel == null && !row.fastMode)) return null;
    return SessionPromptDefaults(agent: row.agent, model: row.agentModel, fastMode: row.fastMode);
  }

  /// The harness account last picked for [pluginId], or null for the
  /// computer's own login, which is also the pick before any.
  Future<String?> readAccountId({required String pluginId}) async {
    final row = await _dao.getRow(pluginId: pluginId);
    return row?.accountId;
  }

  Future<void> write({
    required String pluginId,
    required SessionPromptDefaults defaults,
    required String? accountId,
  }) {
    return _dao.writeRow(
      row: NewSessionDefaultsTableData(
        pluginId: pluginId,
        agent: defaults.agent,
        agentModel: defaults.model,
        fastMode: defaults.fastMode,
        accountId: accountId,
      ),
    );
  }
}
