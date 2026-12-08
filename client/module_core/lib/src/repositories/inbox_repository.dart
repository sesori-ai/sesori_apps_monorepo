import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/inbox_api.dart";
import "../capabilities/server_connection/connection_service.dart";
import "models/inbox_counts.dart";

/// The question pages and To-dos Sesori filed for the user on the connected
/// computer, and how many of them wait, per profile.
@lazySingleton
class InboxRepository({required final InboxApi _api, required final ConnectionService _connectionService}) {
  /// The waiting counts of every profile whose inbox changes on the connected
  /// computer, as the bridge sends them. Changes made while disconnected are
  /// not replayed, so a reconnect calls [loadCounts] again.
  Stream<InboxCounts> get countChanges => _connectionService.events.expand(
    (event) => switch (event.data) {
      SesoriInboxCounts(:final profileId, :final questions, :final todos) => [
        InboxCounts(profileId: profileId, questions: questions, todos: todos),
      ],
      _ => const <InboxCounts>[],
    },
  );

  /// [profileId]'s question pages and To-dos.
  Future<ApiResponse<SesoriInbox>> loadInbox({required String profileId}) => _api.getInbox(profileId: profileId);

  /// How many of [profileId]'s question pages and To-dos wait for the user.
  Future<ApiResponse<InboxCounts>> loadCounts({required String profileId}) async {
    return switch (await loadInbox(profileId: profileId)) {
      SuccessResponse(:final data) => ApiResponse.success(
        InboxCounts(
          profileId: profileId,
          questions: data.pages.where((page) => page.state is SesoriInboxPagePending).length,
          todos: data.todos.where((todo) => todo.state is SesoriInboxTodoOpen).length,
        ),
      ),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }
}
