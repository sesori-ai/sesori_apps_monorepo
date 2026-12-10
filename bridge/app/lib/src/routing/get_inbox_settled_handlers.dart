import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/inbox_settled_cursor.dart";
import "../services/inbox_service.dart";
import "inbox_settled_limit.dart";
import "request_handler.dart";

/// A `GET ...?profile=<id>&before=<cursor>&limit=<n>` route for one kind of
/// settled inbox item older than a cursor from `GET /inbox` or an earlier
/// call, newest first.
abstract class _GetInboxSettledHandler<RES extends Object>({required super.path}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get);

  Future<RES> fetch({required String profileId, required InboxSettledCursor before, required int limit});

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final params = targetParams.queryParams;
    final profileId = params["profile"];
    if (profileId == null || profileId.isEmpty) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: missing profile");
    }
    final before = switch (params["before"]) {
      final encoded? => InboxSettledCursor.tryParse(encoded: encoded),
      null => null,
    };
    if (before == null) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: invalid cursor");
    }
    final limit = parseInboxSettledLimit(raw: params["limit"]);
    if (limit == null) return buildErrorResponse(request: request, status: 400, message: inboxLimitError);
    return buildOkJsonResponse(
      request: request,
      body: await fetch(profileId: profileId, before: before, limit: limit),
    );
  }
}

/// Handles `GET /inbox/pages/settled`: older settled question pages.
class GetInboxSettledPagesHandler({required final InboxService _inbox})
    extends _GetInboxSettledHandler<SesoriInboxSettledPages> {
  this : super(path: "/inbox/pages/settled");

  @override
  Future<SesoriInboxSettledPages> fetch({
    required String profileId,
    required InboxSettledCursor before,
    required int limit,
  }) => _inbox.olderSettledPages(profileId: profileId, before: before, limit: limit);
}

/// Handles `GET /inbox/todos/settled`: older settled To-dos.
class GetInboxSettledTodosHandler({required final InboxService _inbox})
    extends _GetInboxSettledHandler<SesoriInboxSettledTodos> {
  this : super(path: "/inbox/todos/settled");

  @override
  Future<SesoriInboxSettledTodos> fetch({
    required String profileId,
    required InboxSettledCursor before,
    required int limit,
  }) => _inbox.olderSettledTodos(profileId: profileId, before: before, limit: limit);
}
