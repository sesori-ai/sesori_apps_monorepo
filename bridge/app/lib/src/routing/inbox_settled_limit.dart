import "../services/inbox_service.dart";

const String inboxLimitError = "Bad Request: limit must be between 1 and ${InboxService.maxSettledLimit}";

/// A settled-item limit from a query parameter: [InboxService.maxSettledLimit]
/// when it is omitted, null when it is not a number from 1 to that maximum.
int? parseInboxSettledLimit({required String? raw}) {
  if (raw == null) return InboxService.maxSettledLimit;
  return switch (int.tryParse(raw)) {
    final limit? when limit >= 1 && limit <= InboxService.maxSettledLimit => limit,
    _ => null,
  };
}
