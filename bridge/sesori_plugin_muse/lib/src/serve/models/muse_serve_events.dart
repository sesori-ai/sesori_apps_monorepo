import "muse_serve_protocol.dart";

/// A notification from `muse serve`, parsed. Methods the plugin doesn't map
/// arrive as [MuseUnknownNotification]. [sessionId] is empty when the
/// notification names no session.
sealed class const MuseServeNotification({required final String sessionId});

enum MuseItemPhase() {
  started,
  updated,
  completed,
}

/// `item/started`, `item/updated` or `item/completed`.
final class const MuseItemNotification({
  required super.sessionId,
  required final MuseItemPhase phase,
  required final MuseItem item,
}) extends MuseServeNotification;

final class const MuseItemDeltaNotification({required super.sessionId, required final MuseItemDeltaParams params})
    extends MuseServeNotification;

final class const MuseTurnCompletedNotification({
  required super.sessionId,
  required final MuseTurnCompletedParams params,
}) extends MuseServeNotification;

final class const MuseSessionNameChangedNotification({required super.sessionId, required final String name})
    extends MuseServeNotification;

final class const MuseApprovalResolvedNotification({required super.sessionId, required final String approvalId})
    extends MuseServeNotification;

final class const MuseUnknownNotification({required super.sessionId, required final String method})
    extends MuseServeNotification;

/// A request `muse serve` sent the client, parsed. Every one must be answered.
sealed class const MuseServeServerRequest({required final Object id});

final class const MuseApprovalServerRequest({required super.id, required final MuseApprovalRequestParams params})
    extends MuseServeServerRequest;

/// A request the plugin doesn't handle (for example `userInput/request`); it
/// is refused with a JSON-RPC error.
final class const MuseUnsupportedServerRequest({required super.id, required final String method})
    extends MuseServeServerRequest;
