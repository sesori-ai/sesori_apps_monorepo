import "dart:math" as math;

import "../models/sesori/session_prompt_search.dart";

/// How many characters a search excerpt keeps before its match; the rest of
/// the line is the text after it, as far as the row's width allows.
const int _kExcerptLead = 24;
const int _kExcerptTrail = 80;

final _whitespace = RegExp(r"\s+");

/// Finds [query] in a prompt's whole text, ignoring case; null when [query]
/// holds nothing but whitespace, which searches for nothing. Shared so the app
/// and the bridge match alike.
RegExp? promptSearchPattern({required String query}) {
  final trimmed = query.trim();
  return trimmed.isEmpty ? null : RegExp(RegExp.escape(trimmed), caseSensitive: false);
}

/// The window of [text] around [match], clipped at the text's ends; an
/// ellipsis marks text cut before it. The cut moves on to the next word, unless
/// the match comes first, as in a language without spaces.
SessionPromptExcerpt promptExcerpt({required String text, required Match match}) {
  // Never between the two halves of a surrogate pair, such as an emoji's.
  bool splitsPair(int index) => index > 0 && index < text.length && (text.codeUnitAt(index) & 0xFC00) == 0xDC00;
  final lead = math.max(0, match.start - _kExcerptLead);
  // From the character before, so a cut that already falls on a word stays.
  final gap = lead == 0 ? -1 : text.substring(lead - 1, match.start).trimRight().indexOf(_whitespace);
  final start = switch (gap) {
    >= 0 => lead + gap,
    _ => splitsPair(lead) ? lead + 1 : lead,
  };
  final trail = math.min(text.length, match.end + _kExcerptTrail);
  final end = splitsPair(trail) ? trail + 1 : trail;
  String oneLine(String part) => part.replaceAll(_whitespace, " ");
  return SessionPromptExcerpt(
    before: "${start > 0 ? "…" : ""}${oneLine(text.substring(start, match.start)).trimLeft()}",
    match: oneLine(text.substring(match.start, match.end)),
    after: oneLine(text.substring(match.end, end)),
  );
}
