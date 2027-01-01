import "dart:math";

/// What an approval of a file edit says about the change: the lines it takes
/// out of [before], then the ones of [after] it puts in their place. With
/// [onlyChanged], the equal lines at the start and end are left out, for a
/// [before] that is the whole file or holds lines around the change. The lines
/// belong in one Markdown code block.
List<String> approvalChangeLines({required String before, required String after, required bool onlyChanged}) {
  final removed = before.split("\n");
  final added = after.split("\n");
  var start = 0;
  var end = 0;
  if (onlyChanged) {
    final shorter = min(removed.length, added.length);
    while (start < shorter && removed[start] == added[start]) {
      start++;
    }
    while (end < shorter - start && removed[removed.length - 1 - end] == added[added.length - 1 - end]) {
      end++;
    }
  }
  return [
    if (before.isNotEmpty)
      for (final line in removed.sublist(start, removed.length - end)) "- $line",
    if (after.isNotEmpty)
      for (final line in added.sublist(start, added.length - end)) "+ $line",
  ];
}
