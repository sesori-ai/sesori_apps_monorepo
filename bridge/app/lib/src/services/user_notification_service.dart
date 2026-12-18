import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show KeyedParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotificationKind;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../push/push_dispatcher.dart";
import "../push/push_send_outcome.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/todo_repository.dart";
import "inbox_service.dart";

/// What [UserNotificationService.notify] did.
sealed class const UserNotificationResult();

/// The notification was kept as a To-do, and its push went out with [outcome].
final class const UserNotificationFiled({required final PushSendOutcome outcome}) extends UserNotificationResult;

final class const UserNotificationRefused({required final UserNotificationRefusal reason})
    extends UserNotificationResult;

/// Why [UserNotificationService.notify] sent nothing.
sealed class const UserNotificationRefusal();

/// The caller is neither Sesori's orchestrator nor one of its agents.
final class const UserNotificationNotSesori() extends UserNotificationRefusal;

final class const UserNotificationTooLong({required final UserNotificationField field, required final int maxLength})
    extends UserNotificationRefusal;

/// The sender sent an urgent notification less than
/// [UserNotificationService.urgentWindow] ago.
final class const UserNotificationUrgentTooSoon() extends UserNotificationRefusal;

enum UserNotificationField() {
  title,
  body,
  reason,
}

/// Sends the notifications Sesori and its agents raise for the user: a push
/// that says whether it reached a device, and a To-do that keeps it in the
/// app. Each sender gets at most one urgent notification per
/// [urgentWindow]; requested ones have no cap.
class UserNotificationService({
  required final SesoriAgentRepository _agents,
  required final TodoRepository _todos,
  required final InboxService _inbox,
  required final PushDispatcher _push,
}) {
  static const int maxTitleLength = 80;
  static const int maxBodyLength = 200;
  static const int maxReasonLength = 200;
  static const Duration urgentWindow = Duration(minutes: 10);

  /// Runs one profile's cap check and filing at a time, so two urgent
  /// notifications at once cannot both pass the cap.
  final KeyedParallelLock<String> _filing = KeyedParallelLock<String>();

  /// Files and pushes the notification [title] and [body] of [kind] that
  /// [caller] sends, for [reason]. Completes once the auth server answered.
  Future<UserNotificationResult> notify({
    required SesoriToolCaller caller,
    required SesoriNotificationKind kind,
    required String title,
    required String body,
    required String reason,
  }) async {
    final sender = await _agents.agentForSession(sessionId: caller.sessionId);
    if (sender == null) return const UserNotificationRefused(reason: UserNotificationNotSesori());
    final tooLong = switch ((title.length, body.length, reason.length)) {
      (> maxTitleLength, _, _) => const UserNotificationTooLong(
        field: UserNotificationField.title,
        maxLength: maxTitleLength,
      ),
      (_, > maxBodyLength, _) => const UserNotificationTooLong(
        field: UserNotificationField.body,
        maxLength: maxBodyLength,
      ),
      (_, _, > maxReasonLength) => const UserNotificationTooLong(
        field: UserNotificationField.reason,
        maxLength: maxReasonLength,
      ),
      _ => null,
    };
    if (tooLong != null) return UserNotificationRefused(reason: tooLong);
    return await _send(sender: sender, kind: kind, title: title, body: body, reason: reason, capUrgent: true);
  }

  /// Files and pushes an urgent notification the bridge itself raises, such
  /// as a disk about to fill, in [sender]'s name. The text is the bridge's
  /// own, and the urgent cap is left out, so the alert neither waits on nor
  /// is refused by the sender's own recent urgent notification.
  Future<UserNotificationResult> notifyFromBridge({
    required SesoriAgent sender,
    required String title,
    required String body,
    required String reason,
  }) => _send(
    sender: sender,
    kind: SesoriNotificationKind.urgent,
    title: title,
    body: body,
    reason: reason,
    capUrgent: false,
  );

  Future<UserNotificationResult> _send({
    required SesoriAgent sender,
    required SesoriNotificationKind kind,
    required String title,
    required String body,
    required String reason,
    required bool capUrgent,
  }) async {
    final agentId = switch (sender.role) {
      SesoriAgentRole.agent => sender.id,
      SesoriAgentRole.orchestrator => null,
    };
    final todo = await _filing.use(
      key: sender.profileId,
      operation: () async {
        if (capUrgent &&
            kind == SesoriNotificationKind.urgent &&
            await _todos.hasUrgentNotificationWithin(
              profileId: sender.profileId,
              forAgentId: agentId,
              window: urgentWindow,
            )) {
          return null;
        }
        return await _inbox.fileNotificationTodo(
          sender: sender,
          kind: kind,
          title: title,
          body: body,
          reason: reason,
        );
      },
    );
    if (todo == null) return const UserNotificationRefused(reason: UserNotificationUrgentTooSoon());

    final outcome = await _push.sendAgentNotification(
      todoId: todo.id,
      kind: kind,
      agentId: agentId,
      senderName: switch (sender.role) {
        SesoriAgentRole.agent => sender.name,
        SesoriAgentRole.orchestrator => "Sesori",
      },
      title: title,
      body: body,
    );
    Log.i(switch (outcome) {
      PushSent(:final devices) => "${sender.name}'s notification ${todo.id} went to $devices devices",
      PushNotDelivered(:final reason) => "${sender.name}'s notification ${todo.id} was not delivered: ${reason.name}",
    });
    return UserNotificationFiled(outcome: outcome);
  }
}
