import "dart:math";
import "dart:typed_data";

/// One replaced text of a file edit. The lines of a change with a [path] stand
/// below it.
typedef ApprovalChange = ({String? path, String before, String after});

/// What an approval of a file edit says about its [changes]: the lines each
/// takes out of its old text (`-`), then the ones it puts in their place (`+`).
/// With [onlyChanged], the two texts are compared, for an old text that is the
/// whole file or holds lines around the change: only the lines that differ
/// show, with a few equal ones around them, and `@@` between separate places.
///
/// A long change is cut, and says where and by how much. The lines belong in
/// one Markdown code block.
List<String> approvalChangeLines({required List<ApprovalChange> changes, required bool onlyChanged}) {
  final writer = _ApprovalChangeWriter();
  for (final change in changes) {
    writer.add(change: change, onlyChanged: onlyChanged);
  }
  return writer.finish();
}

/// Lines `removedFrom` to `removedTo` of the old text, replaced by lines
/// `addedFrom` to `addedTo` of the new one; the ends are exclusive.
typedef _Block = ({int removedFrom, int removedTo, int addedFrom, int addedTo});

class _ApprovalChangeWriter() {
  /// Equal lines shown before and after a changed place.
  static const _context = 2;

  /// The most removed lines, and the most added ones, that one approval shows.
  /// Each has its own limit, so a long removal can't hide what replaces it.
  static const _maxLines = 200;

  /// The most characters shown of one line, for files such as minified ones.
  static const _maxLineLength = 1000;

  /// The most changed lines [_compare] looks for: its time and memory grow with
  /// the square of it.
  static const _maxEdits = 2000;

  final _lines = <String>[];
  var _removed = 0;
  var _added = 0;

  /// Whether every change was compared to its end; otherwise the counts also
  /// hold equal lines.
  var _exact = true;

  /// Changed lines left out since the last line written.
  var _hidden = 0;
  var _shortened = false;

  void add({required ApprovalChange change, required bool onlyChanged}) {
    final (:path, :before, :after) = change;
    // A line break that ends both texts starts no further line.
    final sameEnd = before.isEmpty || after.isEmpty || before.endsWith("\n") == after.endsWith("\n");
    List<String> linesOf(String text) => text.isEmpty
        ? const []
        : (sameEnd && text.endsWith("\n") ? text.substring(0, text.length - 1) : text).split("\n");
    final old = linesOf(before);
    final updated = linesOf(after);
    final blocks = onlyChanged
        ? _compare(before: old, after: updated)
        : [(removedFrom: 0, removedTo: old.length, addedFrom: 0, addedTo: updated.length)];

    if (path != null && blocks.isNotEmpty) {
      _writeHidden();
      _lines.add(path);
    }
    var started = false;
    var writtenTo = 0;
    for (final (index, block) in blocks.indexed) {
      final removed = old.getRange(block.removedFrom, block.removedTo);
      final added = updated.getRange(block.addedFrom, block.addedTo);
      final shownRemoved = removed.take(max(0, _maxLines - _removed));
      final shownAdded = added.take(max(0, _maxLines - _added));
      _removed += removed.length;
      _added += added.length;
      if (shownRemoved.isEmpty && shownAdded.isEmpty) {
        _hidden += removed.length + added.length;
        continue;
      }

      final contextFrom = max(writtenTo, block.removedFrom - _context);
      final skipped = started ? contextFrom > writtenTo : path == null && _lines.isNotEmpty;
      if (skipped && _hidden == 0) _lines.add("@@");
      _writeHidden();
      started = true;
      _write(marker: " ", lines: old.getRange(contextFrom, block.removedFrom));
      _write(marker: "-", lines: shownRemoved);
      _hidden += removed.length - shownRemoved.length;
      if (shownAdded.isNotEmpty) _writeHidden();
      _write(marker: "+", lines: shownAdded);
      _hidden += added.length - shownAdded.length;

      final nextFrom = index + 1 < blocks.length ? blocks[index + 1].removedFrom : old.length;
      writtenTo = min(nextFrom, block.removedTo + _context);
      if (writtenTo > block.removedTo) _writeHidden();
      _write(marker: " ", lines: old.getRange(block.removedTo, writtenTo));
    }
  }

  List<String> finish() {
    _writeHidden();
    if (_shortened) {
      _lines.add("In all: $_upTo${_grouped(_removed)} removed, $_upTo${_grouped(_added)} added.");
    }
    return _lines;
  }

  void _write({required String marker, required Iterable<String> lines}) {
    for (final line in lines) {
      final left = line.length - _maxLineLength;
      _lines.add(
        left > 0
            ? "$marker ${line.substring(0, _maxLineLength)}… ${_grouped(left)} more characters not shown"
            : "$marker $line",
      );
    }
  }

  void _writeHidden() {
    if (_hidden == 0) return;
    _lines.add("… $_upTo${_grouped(_hidden)} more changed ${_hidden == 1 ? "line" : "lines"} not shown");
    _hidden = 0;
    _shortened = true;
  }

  String get _upTo => _exact ? "" : "up to ";

  /// 1240 as `1,240`.
  static String _grouped(int count) => "$count".replaceAllMapped(RegExp(r"\B(?=(\d{3})+$)"), (_) => ",");

  /// Where [before] and [after] differ, found with Myers' greedy diff: step by
  /// step, the furthest place each diagonal reaches with that many changed
  /// lines. Past [_maxEdits], all that follows the furthest one counts as
  /// changed.
  List<_Block> _compare({required List<String> before, required List<String> after}) {
    final shorter = min(before.length, after.length);
    var start = 0;
    while (start < shorter && before[start] == after[start]) {
      start++;
    }
    var end = 0;
    while (end < shorter - start && before[before.length - 1 - end] == after[after.length - 1 - end]) {
      end++;
    }
    final oldLength = before.length - start - end;
    final newLength = after.length - start - end;
    if (oldLength == 0 && newLength == 0) return const [];

    // reached[_maxEdits + 1 + k]: the old lines passed on diagonal k, where k
    // is the old lines passed minus the new ones. steps[d] keeps diagonals -d
    // to d as they were after d changed lines.
    final reached = Int32List(2 * _maxEdits + 3);
    final steps = <Int32List>[];
    var x = 0;
    var y = 0;
    // With one side empty there is nothing to compare.
    var done = oldLength == 0 || newLength == 0;
    for (var d = 0; !done && d <= _maxEdits; d++) {
      for (var k = -d; !done && k <= d; k += 2) {
        final at = _maxEdits + 1 + k;
        var i = k == -d || (k != d && reached[at - 1] < reached[at + 1]) ? reached[at + 1] : reached[at - 1] + 1;
        while (i < oldLength && i - k < newLength && before[start + i] == after[start + i - k]) {
          i++;
        }
        reached[at] = i;
        done = i == oldLength && i - k == newLength;
        if (done || (d == _maxEdits && i <= oldLength && i - k <= newLength && 2 * i - k > x + y)) {
          x = i;
          y = i - k;
        }
      }
      steps.add(reached.sublist(_maxEdits + 1 - d, _maxEdits + 2 + d));
    }
    if (!done) _exact = false;

    // Back from there to the start: the equal lines on the way split the blocks.
    final blocks = <_Block>[];
    var removedTo = oldLength;
    var addedTo = newLength;
    void addBlock({required int removedFrom, required int addedFrom}) {
      if (removedFrom == removedTo && addedFrom == addedTo) return;
      blocks.add((
        removedFrom: start + removedFrom,
        removedTo: start + removedTo,
        addedFrom: start + addedFrom,
        addedTo: start + addedTo,
      ));
    }

    for (var d = x + y == 0 ? 0 : steps.length - 1; d > 0; d--) {
      final k = x - y;
      final previous = steps[d - 1];
      final at = d - 1 + k;
      final isAdded = k == -d || (k != d && previous[at - 1] < previous[at + 1]);
      final previousX = isAdded ? previous[at + 1] : previous[at - 1];
      final previousY = previousX - (isAdded ? k + 1 : k - 1);
      final equal = x - (isAdded ? previousX : previousX + 1);
      if (equal > 0) {
        addBlock(removedFrom: x, addedFrom: y);
        removedTo = x - equal;
        addedTo = y - equal;
      }
      x = previousX;
      y = previousY;
    }
    addBlock(removedFrom: 0, addedFrom: 0);
    return blocks.reversed.toList();
  }
}
