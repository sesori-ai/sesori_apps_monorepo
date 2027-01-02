import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/src/features/settings/widgets/restart_impact_lines.dart";
import "package:sesori_app_ui/src/l10n/app_localizations.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

const _none = RestartImpact(
  commandCount: 0,
  commandNames: [],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

const _goOn = "Sesori's agents go on by themselves.";

void main() {
  Future<List<String>> lines(
    WidgetTester tester,
    RestartImpact? impact, {
    int unsentFileCount = 0,
    bool impactIncomplete = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RestartImpactLines(
              impact: impact,
              impactIncomplete: impactIncomplete,
              unsentFileCount: unsentFileCount,
            ),
          ),
        ),
      ),
    );
    return [
      for (final line in tester.widgetList<PregoIconTextLine>(find.byType(PregoIconTextLine))) line.text,
    ];
  }

  testWidgets("names the files unsent messages lose, also when the bridge can't say", (tester) async {
    const one = "1 file you attached but haven't sent is removed. The text stays.";
    const two = "2 files you attached but haven't sent are removed. The text stays.";
    expect(await lines(tester, _none, unsentFileCount: 1), [one, _goOn]);
    expect(await lines(tester, null, unsentFileCount: 2), [isNot(two), two]);
  });

  for (final (count, names, line) in [
    (1, ["npm run dev"], "Restarting stops 1 command: npm run dev. It doesn't start again by itself."),
    (
      2,
      ["flutter test", "npm run dev"],
      "Restarting stops 2 commands: flutter test and npm run dev. They don't start again by themselves.",
    ),
    (
      5,
      ["flutter test", "npm run dev"],
      "Restarting stops 5 commands: flutter test, npm run dev and 3 more. They don't start again by themselves.",
    ),
    (1, <String>[], "Restarting stops 1 command. It doesn't start again by itself."),
    (2, <String>[], "Restarting stops 2 commands. They don't start again by themselves."),
  ]) {
    testWidgets("names at most two of $count commands, $names", (tester) async {
      expect(await lines(tester, _none.copyWith(commandCount: count, commandNames: names)), [line, _goOn]);
    });
  }

  testWidgets("lists everything a restart stops, in order", (tester) async {
    expect(
      await lines(
        tester,
        const RestartImpact(
          commandCount: 1,
          commandNames: ["npm run dev"],
          subAgentCount: 3,
          subAgentsResumable: false,
          requestCount: 1,
          secretCount: 1,
          scheduledJobCount: 1,
          scheduledJobNames: ["Nightly backup"],
          unseenPluginIds: ["cursor", "copilot", "grok"],
          agentTurnRunning: true,
          cutOffChatCount: 2,
        ),
      ),
      [
        "Restarting stops 1 command: npm run dev. It doesn't start again by itself.",
        "3 sub-agents stop. Their agents may have to start them again.",
        "2 older chats stop before they have finished.",
        "1 request waiting for your answer goes away. The agent has to ask again.",
        "1 secret kept only until a restart: you'll have to enter it again.",
        "1 scheduled job stops: Nightly backup.",
        "Commands running in Cursor, GitHub Copilot or Grok Build may stop too. Sesori can't see them.",
        "Agents go on after the restart and repeat the step they were in.",
      ],
    );
  });

  testWidgets("tools Sesori can't see into stand alone without other commands", (tester) async {
    expect(await lines(tester, _none.copyWith(unseenPluginIds: ["cursor"])), [
      "Commands running in Cursor may stop. Sesori can't see them.",
      _goOn,
    ]);
  });

  testWidgets("sub-agents that can all be resumed say so", (tester) async {
    expect(
      (await lines(tester, _none.copyWith(subAgentCount: 1))).first,
      "1 sub-agent stops. Its agent may be able to pick it up again.",
    );
  });

  testWidgets("a chat nobody goes on with is listed", (tester) async {
    expect(await lines(tester, _none.copyWith(cutOffChatCount: 1)), [
      "1 older chat stops before it has finished.",
      _goOn,
    ]);
  });

  testWidgets("a harness that didn't say what it runs adds the careful line to what is known", (tester) async {
    const careful = "Commands that are still running may stop.";
    expect(await lines(tester, _none, impactIncomplete: true), [careful]);
    expect(
      await lines(
        tester,
        _none.copyWith(commandCount: 1, commandNames: ["npm run dev"]),
        unsentFileCount: 1,
        impactIncomplete: true,
      ),
      [
        "Restarting stops 1 command: npm run dev. It doesn't start again by itself.",
        "1 file you attached but haven't sent is removed. The text stays.",
        careful,
      ],
    );
  });

  testWidgets("a computer that can't say what stops gets the careful line", (tester) async {
    expect(await lines(tester, null), ["Commands that are still running may stop."]);
  });
}
