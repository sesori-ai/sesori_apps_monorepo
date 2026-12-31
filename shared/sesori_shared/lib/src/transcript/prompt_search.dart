import "dart:math" as math;

import "../models/sesori/session_prompt_search.dart";

/// How far into a message a match may end for its excerpt to begin where the
/// message does. The narrowest phones fit about 38 characters on a line at the
/// normal text size, so two lines hold these even where words wrap early.
const int _kExcerptFromStart = 60;

/// How far before a match that lies further in its excerpt starts: most of a
/// phone's line, so the match shows early.
const int _kExcerptLead = 34;

/// More than two lines of the widest list hold, so a row ends its text itself.
const int _kExcerptTrail = 240;

final _whitespace = RegExp(r"\s+");

/// Chinese, Japanese and Korean characters, twice as wide as others.
final _wide = RegExp(r"[\u1100-\u115F\u2E80-\uD7AF\uF900-\uFAFF\uFF00-\uFF60]");

/// Finds [query] in a prompt's whole text, ignoring case; null when [query]
/// holds nothing but whitespace, which searches for nothing. Shared so the app
/// and the bridge match alike.
RegExp? promptSearchPattern({required String query}) {
  final trimmed = query.trim();
  return trimmed.isEmpty ? null : RegExp(RegExp.escape(trimmed), caseSensitive: false);
}

/// The window of [text] around [match]. It starts where the text does if the
/// match shows in two lines then, else at a word a little before the match,
/// behind an ellipsis. Without a word to start at, as in a language without
/// spaces, the cut falls anywhere before the match.
SessionPromptExcerpt promptExcerpt({required String text, required Match match}) {
  // Never between the two halves of a surrogate pair, such as an emoji's.
  bool splitsPair(int index) => index > 0 && index < text.length && (text.codeUnitAt(index) & 0xFC00) == 0xDC00;
  final start = _widthOf(text: text, end: match.end) <= _kExcerptFromStart
      ? 0
      : _leadStart(text: text, matchStart: match.start, splitsPair: splitsPair);
  final trail = math.min(text.length, match.end + _kExcerptTrail);
  final end = splitsPair(trail) ? trail + 1 : trail;
  String oneLine(String part) => part.replaceAll(_whitespace, " ");
  return SessionPromptExcerpt(
    before: "${start > 0 ? "…" : ""}${oneLine(text.substring(start, match.start)).trimLeft()}",
    match: oneLine(text.substring(match.start, match.end)),
    after: oneLine(text.substring(match.end, end)),
  );
}

/// How wide [text] is up to [end], in characters of usual width. Stops counting
/// once it is too wide for an excerpt from the start.
int _widthOf({required String text, required int end}) =>
    end > _kExcerptFromStart ? end : end + _wide.allMatches(text.substring(0, end)).length;

int _leadStart({required String text, required int matchStart, required bool Function(int index) splitsPair}) {
  var lead = matchStart;
  for (var width = 0; lead > 0; lead--) {
    width += _wide.hasMatch(text[lead - 1]) ? 2 : 1;
    if (width > _kExcerptLead) break;
  }
  if (lead == 0) return 0;
  // From the character before, so a cut that already falls on a word stays.
  final gap = text.substring(lead - 1, matchStart).trimRight().indexOf(_whitespace);
  if (gap >= 0) return lead + gap;
  return splitsPair(lead) ? lead + 1 : lead;
}
