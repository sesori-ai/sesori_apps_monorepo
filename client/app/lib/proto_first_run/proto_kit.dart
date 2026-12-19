// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Shared fixtures, motion helpers and the proposed motion tokens for the
// round-2 first-run prototypes. Every value on screen is fixture data.
import "dart:math" as math;

import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

// ---------------------------------------------------------------- motion

/// The motion tokens the round-2 proposal adds to Prego, in one place so the
/// prototypes and the write-up agree.
abstract final class ProtoMotion {
  /// Entrances: fast start, long soft landing.
  static const emphasized = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Moves between two resting places.
  static const standard = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Exits: leave quickly, don't linger.
  static const exit = Cubic(0.3, 0.0, 0.8, 0.15);

  static const quick = 0.2;
  static const standardS = 0.36;
  static const gentle = 0.6;
  static const slow = 0.9;

  /// Halo breathes slowly, Bloom a little faster.
  static const breathHalo = 4.2;
  static const breathBloom = 2.6;
}

/// 0..1 progress of [t] through [start, start + length], eased.
double prog(double t, double start, double length, {Curve curve = ProtoMotion.emphasized}) =>
    curve.transform(((t - start) / length).clamp(0.0, 1.0));

/// Under-damped spring from 0 to 1 over [length] seconds, for Bloom.
double spring(double t, double start, double length, {double damping = 5.5, double wobbles = 1.6}) {
  final x = ((t - start) / length).clamp(0.0, 1.0);
  if (x >= 1) return 1;
  return 1 - math.exp(-damping * x) * math.cos(2 * math.pi * wobbles * x);
}

/// A decaying pulse that starts at [start]: 1 at the start, ~0 after [length].
double pulse(double t, double start, {double length = 0.8}) {
  if (t < start) return 0;
  return math.exp(-(t - start) * 4.6 / length);
}

/// Opacity envelope for something that is on screen from [start] to [end].
double window(double t, double start, double end, {double fadeIn = 0.5, double fadeOut = 0.35}) =>
    prog(t, start, fadeIn) * (1 - prog(t, end - fadeOut, fadeOut, curve: ProtoMotion.exit));

/// Fades and lifts [child] in at [start].
Widget rise({
  required double t,
  required double start,
  required Widget child,
  double dy = 12,
  double length = ProtoMotion.gentle,
  bool bouncy = false,
}) {
  final p = bouncy ? spring(t, start, length * 1.4) : prog(t, start, length);
  return Opacity(
    opacity: prog(t, start, length * 0.7).clamp(0.0, 1.0),
    child: Transform.translate(
      offset: Offset(0, dy * (1 - p)),
      child: bouncy ? Transform.scale(scale: 0.9 + 0.1 * p, child: child) : child,
    ),
  );
}

/// [text] revealed word by word from [start].
String streamed({required String text, required double t, required double start, double wordsPerSecond = 13}) {
  final words = text.split(" ");
  final shown = ((t - start) * wordsPerSecond).floor().clamp(0, words.length);
  return words.take(shown).join(" ");
}

/// How "loud" Sesori's voice is while [text] streams: one soft pulse per word.
double voice({required String text, required double t, required double start, double wordsPerSecond = 13}) {
  final words = text.split(" ").length;
  final pos = (t - start) * wordsPerSecond;
  if (pos < 0 || pos > words) return 0;
  final s = math.sin(math.pi * (pos - pos.floor()));
  return s * s;
}

/// The smoother proposal for Sesori's voice while [text] streams: no pulse per
/// word. The level rises over 0.4 s as the line starts, holds with a slow,
/// shallow sway (about one swell a second), and settles over 0.7 s after the
/// last word, like a damped envelope rather than a flicker.
double calmVoice({required String text, required double t, required double start, double wordsPerSecond = 13}) {
  final end = start + text.split(" ").length / wordsPerSecond;
  final level = prog(t, start, 0.4, curve: Curves.easeInOut) * (1 - prog(t, end, 0.7, curve: Curves.easeInOut));
  if (level <= 0) return 0;
  return level * (0.85 + 0.15 * math.sin(2 * math.pi * 1.1 * (t - start)));
}

// ---------------------------------------------------------------- fixtures

enum ProtoTone { plain, warn, good }

class ProtoFact {
  const ProtoFact({required this.icon, required this.text, this.tone = ProtoTone.plain});
  final IconData icon;
  final String text;
  final ProtoTone tone;
}

class ProtoPersona {
  const ProtoPersona({
    required this.id,
    required this.computer,
    required this.harnessIds,
    required this.greeting,
    required this.facts,
    required this.scanTitle,
    required this.scanBody,
    required this.scanTotal,
    required this.afterScan,
    required this.starters,
    required this.agentName,
    required this.agentWhere,
    required this.agentTask,
    required this.agentCreated,
    required this.agentSteps,
    required this.firstOutput,
    required this.outputActions,
    required this.findingsTitle,
    required this.findingsBody,
    required this.suggestions,
    required this.findingsActions,
    required this.scanFoundSoFar,
  });

  final String id;
  final String computer;
  final List<String> harnessIds;
  final String greeting;
  final List<ProtoFact> facts;
  final String scanTitle;
  final String scanBody;
  final int scanTotal;
  final String afterScan;
  final List<String> starters;
  final String agentName;
  final String agentWhere;
  final String agentTask;
  final String agentCreated;
  final List<String> agentSteps;
  final String firstOutput;
  final List<String> outputActions;
  final String findingsTitle;
  final String findingsBody;
  final List<String> suggestions;
  final List<String> findingsActions;
  final List<String> scanFoundSoFar;
}

const scanYes = "Yes, learn in the background";
const scanNo = "Start fresh";

const developer = ProtoPersona(
  id: "dev",
  computer: "Studio Mac",
  harnessIds: ["claude", "codex"],
  greeting: "Hi, I'm Sesori. I run AI agents on Studio Mac for you, and I bring you only what needs you.",
  facts: [
    ProtoFact(icon: TablerRegular.robot, text: "Claude Code and Codex are ready"),
    ProtoFact(icon: TablerRegular.folder, text: "3 projects: api-server, web, mobile-app"),
    ProtoFact(
      icon: TablerRegular.alert_triangle,
      text: "api-server: CI failing on main since yesterday",
      tone: ProtoTone.warn,
    ),
    ProtoFact(icon: TablerRegular.git_pull_request, text: "web: 3 pull requests waiting for review"),
  ],
  scanTitle: "First, may I learn from your past sessions?",
  scanBody:
      "I'd read the first message of each Claude Code and Codex session from the last 35 days. "
      "It runs in the background and stays on this computer.",
  scanTotal: 41,
  afterScan: "Thanks. I'll read them in the background and tell you what I learn. Meanwhile, here's where I can start:",
  starters: ["Fix the failing CI on api-server", "Review the 3 open PRs on web", "Catch me up on mobile-app"],
  agentName: "CI Fixer",
  agentWhere: "api-server",
  agentTask: "Find why CI fails on main and fix it. Report back before opening a PR.",
  agentCreated:
      "On it. I've created your first agent, CI Fixer, on api-server. An agent is a helper that works "
      "on its own while you do other things. I'll keep an eye on it and tell you when it needs you.",
  agentSteps: [
    "Read the failing run: 2 tests in payments.spec.ts",
    "Traced it to yesterday's commit a41f2c: fixtures now default to EUR",
    "Tried a one-line fix on a new branch: 214 of 214 tests pass",
  ],
  firstOutput:
      "CI Fixer found the cause. Two payment tests expect USD, but yesterday's fixture change made EUR the "
      "default. A one-line fix to the fixture makes all 214 tests pass.",
  outputActions: ["Open a pull request", "Show me the change"],
  findingsTitle: "What I learned from 41 past sessions",
  findingsBody:
      "You spend most of your time on api-server and web. You review PRs on Monday mornings, and you often "
      "ask for release notes after a merge.",
  suggestions: [
    "Morning brief: every weekday at 9:00, five lines on CI, PRs and what changed",
    "Reviewer agent for web: a first pass on every new pull request",
  ],
  findingsActions: ["Set up both", "Just the brief", "Not now"],
  scanFoundSoFar: ["api-server", "web", "release notes"],
);

const writer = ProtoPersona(
  id: "writer",
  computer: "Home MacBook",
  harnessIds: ["claude"],
  greeting: "Hi, I'm Sesori. I run AI helpers on your computer for you, and I bring you only what needs you.",
  facts: [
    ProtoFact(icon: TablerRegular.sparkles, text: "Claude is ready to work for you"),
    ProtoFact(icon: TablerRegular.folder, text: "You work in Newsletter, Invoices and Recipes"),
    ProtoFact(
      icon: TablerRegular.pencil,
      text: "Newsletter: the \"Winter menu\" draft isn't finished",
      tone: ProtoTone.warn,
    ),
    ProtoFact(icon: TablerRegular.receipt, text: "Invoices: 6 new files from November"),
  ],
  scanTitle: "First, may I learn from your past chats?",
  scanBody:
      "I'd read the first message of each Claude chat from the last 35 days, so I know what you work on. "
      "It runs in the background and stays on this computer.",
  scanTotal: 23,
  afterScan: "Thanks. I'll read them in the background and tell you what I learn. Meanwhile, here's where I can start:",
  starters: ["Finish the Winter menu newsletter", "Total up November's invoices", "Show me what you can do"],
  agentName: "Newsletter Helper",
  agentWhere: "Documents/Newsletter",
  agentTask: "Finish the Winter menu issue in the tone of past issues. Save a copy; never change the original.",
  agentCreated:
      "On it. I've created your first agent, Newsletter Helper, in your Newsletter folder. An agent is a "
      "helper that works on its own while you do other things. It writes a new copy and never changes your original.",
  agentSteps: [
    "Read the Winter menu draft and your last 4 issues",
    "Matched the warm, short tone of past issues",
    "Saved \"Winter menu (Sesori draft)\" next to your original",
  ],
  firstOutput:
      "Your Winter menu issue is ready: 320 words, in the same warm tone as your past issues. It's saved as "
      "\"Winter menu (Sesori draft)\" next to your original. Two prices are marked for you to fill in.",
  outputActions: ["Read the draft", "Make it shorter"],
  findingsTitle: "What I learned from 23 past chats",
  findingsBody:
      "You send the newsletter every other Thursday, and at each month's end you ask Claude to total up your "
      "invoices.",
  suggestions: [
    "Newsletter duty: every other Wednesday evening, draft the next issue from your notes",
    "Month-end duty: on the 1st, total last month's invoices into one summary",
  ],
  findingsActions: ["Set up both", "Pick one", "Not now"],
  scanFoundSoFar: ["Newsletter", "Invoices", "Recipes"],
);
