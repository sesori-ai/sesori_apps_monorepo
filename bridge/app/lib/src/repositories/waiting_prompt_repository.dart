import "../api/database/daos/waiting_prompts_dao.dart";
import "../api/database/database.dart";
import "models/waiting_prompt.dart";

class WaitingPromptRepository({required final WaitingPromptsDao _dao}) {
  /// Every kept prompt, in the order the bridge accepted them.
  Future<List<WaitingPrompt>> getAll() async => [
    for (final row in await _dao.getAll()) _fromRow(row: row),
  ];

  Future<WaitingPrompt?> get({required String sessionId, required String promptId}) async =>
      switch (await _dao.getRow(sessionId: sessionId, promptId: promptId)) {
        final row? => _fromRow(row: row),
        null => null,
      };

  WaitingPrompt _fromRow({required WaitingPromptDto row}) =>
      WaitingPrompt(promptId: row.promptId, createdAt: row.createdAt, state: row.state, request: row.requestJson);

  Future<void> add({required WaitingPrompt prompt}) => _dao.insertRow(
    row: WaitingPromptDto(
      sessionId: prompt.sessionId,
      promptId: prompt.promptId,
      createdAt: prompt.createdAt,
      state: prompt.state,
      requestJson: prompt.request,
    ),
  );

  Future<void> setState({
    required String sessionId,
    required String promptId,
    required WaitingPromptState state,
  }) => _dao.setState(sessionId: sessionId, promptId: promptId, state: state);

  Future<void> remove({required String sessionId, required String promptId}) =>
      _dao.deleteRow(sessionId: sessionId, promptId: promptId);

  Future<void> removeSession({required String sessionId}) => _dao.deleteSessionRows(sessionId: sessionId);
}
