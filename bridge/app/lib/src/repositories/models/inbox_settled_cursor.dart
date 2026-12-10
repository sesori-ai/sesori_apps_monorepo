import "dart:convert";

import "../../api/database/daos/settled_key.dart";

/// Where an inbox's settled pages or To-dos continue: when the previous
/// slice's last item settled, and its id. Clients hold it as an opaque
/// string.
class const InboxSettledCursor({required final int settledAt, required final String id}) {
  /// The cursor [encoded] holds, or null when it is not one this bridge wrote.
  static InboxSettledCursor? tryParse({required String encoded}) {
    final String decoded;
    try {
      decoded = utf8.decode(base64Url.decode(encoded));
    } on FormatException {
      return null;
    }
    // The id comes last, so it may itself hold the separator.
    final settledAtEnd = decoded.indexOf(":");
    if (settledAtEnd < 0) return null;
    final settledAt = int.tryParse(decoded.substring(0, settledAtEnd));
    final id = decoded.substring(settledAtEnd + 1);
    if (settledAt == null || id.isEmpty) return null;
    return InboxSettledCursor(settledAt: settledAt, id: id);
  }

  SettledKey get key => (settledAt: settledAt, id: id);

  String encode() => base64Url.encode(utf8.encode("$settledAt:$id"));
}

/// Up to a limit of settled items, newest first, and where the older ones
/// continue; null after the oldest.
typedef SettledSlice<T> = ({List<T> items, InboxSettledCursor? older});

/// The first [limit] of [rows], read one past the limit, each turned into an
/// item, with the cursor after the last one kept when a row past it came back.
SettledSlice<T> settledSlice<R extends Object, T>({
  required List<R> rows,
  required int limit,
  required T Function(R row) item,
  required int? Function(R row) settledAt,
  required String Function(R row) id,
}) {
  final last = rows.length > limit && limit > 0 ? rows[limit - 1] : null;
  return (
    items: [for (final row in rows.take(limit)) item(row)],
    older: switch ((last, last == null ? null : settledAt(last))) {
      (final row?, final settled?) => InboxSettledCursor(settledAt: settled, id: id(row)),
      _ => null,
    },
  );
}
