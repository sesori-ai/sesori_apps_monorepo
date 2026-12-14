import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/new_session_defaults_dao.dart";
import "../api/database/database.dart";

class NewSessionDefaultsRepository({required final NewSessionDefaultsDao _dao}) {
  /// The choices last used to start a session on [pluginId], read from one row
  /// so they always belong together. `defaults` is null when no prompt choice
  /// was recorded; `accountId` is null for the computer's own login, which is
  /// also the pick before any.
  Future<({SessionPromptDefaults? defaults, String? accountId})> read({required String pluginId}) async {
    final row = await _dao.getRow(pluginId: pluginId);
    if (row == null) return (defaults: null, accountId: null);
    final hasDefaults = row.agent != null || row.agentModel != null || row.fastMode;
    return (
      defaults: hasDefaults
          ? SessionPromptDefaults(agent: row.agent, model: row.agentModel, fastMode: row.fastMode)
          : null,
      accountId: row.accountId,
    );
  }

  Future<void> write({
    required String pluginId,
    required SessionPromptDefaults defaults,
    required String? accountId,
  }) {
    // An account removed before this write leaves the computer's own login
    // (null) as the pick. One transaction keeps the check and the write together.
    return _dao.attachedDatabase.transaction(() async {
      final stillPresent = accountId != null && await _dao.harnessAccountExists(accountId: accountId);
      await _dao.writeRow(
        row: NewSessionDefaultsTableData(
          pluginId: pluginId,
          agent: defaults.agent,
          agentModel: defaults.model,
          fastMode: defaults.fastMode,
          accountId: stillPresent ? accountId : null,
        ),
      );
    });
  }
}
