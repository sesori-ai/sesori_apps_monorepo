/// One group's rows, as a list shows them.
typedef HeldSection<G, T> = ({G group, List<T> rows});

/// [rows] under their groups, in [groups]' order, leaving out empty ones.
///
/// While a list stays open it passes the sections it [shown] last: a row
/// keeps its group and place and only its content changes, so nothing moves
/// under the user's finger until the list regroups. A row that ended leaves;
/// new ones join the end of their [groupOf] group in [order]. With nothing
/// shown, every row joins its group in [order].
List<HeldSection<G, T>> arrangeHeldSections<G, K, T>({
  required List<G> groups,
  required Iterable<T> rows,
  required List<HeldSection<G, T>>? shown,
  required K Function(T row) keyOf,
  required G Function(T row) groupOf,
  required Comparator<T> order,
}) {
  final current = {for (final row in rows) keyOf(row): row};
  final placed = {for (final group in groups) group: <K>[]};
  for (final section in shown ?? <HeldSection<G, T>>[]) {
    for (final row in section.rows) {
      final key = keyOf(row);
      if (current.containsKey(key)) placed[section.group]?.add(key);
    }
  }
  final placedKeys = {for (final keys in placed.values) ...keys};
  final arrivals = [
    for (final MapEntry(:key, value: row) in current.entries)
      if (!placedKeys.contains(key)) row,
  ]..sort(order);
  for (final row in arrivals) {
    placed[groupOf(row)]?.add(keyOf(row));
  }
  return [
    for (final MapEntry(key: group, value: keys) in placed.entries)
      if (keys.isNotEmpty)
        (
          group: group,
          rows: [
            for (final key in keys) ?current[key],
          ],
        ),
  ];
}

/// Whether [sections] differ from a fresh arrangement: a row sits under
/// another group than its [groupOf] one, as one whose state changed while the
/// list stayed open, or a group's rows are out of [order], as when a new row
/// joined its group's end.
bool heldSectionsOutOfPlace<G, T>({
  required List<HeldSection<G, T>> sections,
  required G Function(T row) groupOf,
  required Comparator<T> order,
}) {
  for (final (:group, :rows) in sections) {
    for (final (index, row) in rows.indexed) {
      if (groupOf(row) != group) return true;
      if (index > 0 && order(rows[index - 1], row) > 0) return true;
    }
  }
  return false;
}
