import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginRestartGoesOn, PluginRestartStops;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/command_short_name.dart";
import "../repositories/agent_approval_repository.dart";
import "../repositories/one_off_task_repository.dart";
import "../repositories/permission_repository.dart";
import "../repositories/question_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_interruption_repository.dart";
import "../repositories/session_repository.dart";
import "duty_script_service.dart";
import "secret_run_service.dart";
import "secret_service.dart";

/// What a restart waits for when it must lose nothing. [sessionCount] are the
/// running sessions nobody goes on with afterwards; [silentPluginIds] the
/// harnesses that can't tell about their commands, at work or not.
/// [activityIncomplete] is true when a plugin's activity read failed, so the
/// snapshot may be missing running work and a restart must keep waiting.
/// [turnEndUnrecorded] is true while a session whose turn ended still has its
/// running row, which the next bridge run would take for a cut-off turn.
typedef RestartHold = ({
  RestartImpact impact,
  int sessionCount,
  List<String> silentPluginIds,
  bool activityIncomplete,
  bool turnEndUnrecorded,
});

/// Works out what a restart of the bridge would stop right now.
class RestartImpactService({
  required final SessionRepository _sessions,
  required final SesoriAgentRepository _agents,
  required final OneOffTaskRepository _oneOffTasks,
  required final PermissionRepository _permissions,
  required final QuestionRepository _questions,
  required final AgentApprovalRepository _agentApprovals,
  required final SecretService _secrets,
  required final SecretRunService _secretRuns,
  required final DutyScriptService _dutyScripts,
  required final SessionInterruptionRepository _interruptions,
}) {
  static const ActiveSessionRunningCalculator _runningCalculator = ActiveSessionRunningCalculator();
  static const CommandShortNamer _commandNames = CommandShortNamer();

  /// The most names of one kind the user reads.
  static const int _maxNames = 2;

  /// What a restart would stop, or null when a harness didn't say what it runs,
  /// as the restart might stop more than is known.
  Future<RestartImpact?> impact() async {
    final (:impact, sessionCount: _, silentPluginIds: _, :activityIncomplete, turnEndUnrecorded: _) = await hold();
    return activityIncomplete ? null : impact;
  }

  Future<RestartHold> hold() async {
    final memberSessionIds = {for (final member in await _agents.activeMembers()) member.sessionId};
    final taskSessionIds = {for (final task in await _oneOffTasks.unreported()) task.sessionId};
    // The bridge's own approvals are kept in memory, whatever the harness does.
    final commands = <String?>[..._secretRuns.runningCommands];
    var subAgentCount = 0;
    var subAgentsResumable = true;
    var requestCount = _agentApprovals.pendingCount;
    final unseenPluginIds = <String>[];
    final silentPluginIds = <String>[];
    var sessionCount = 0;
    var cutOffChatCount = 0;
    var agentTurnRunning = false;
    var activityIncomplete = false;
    final workingSessionIds = <String>{};
    for (final work in await _sessions.restartImpacts()) {
      if (work.activityReadFailed) activityIncomplete = true;
      for (final session in work.sessions) {
        if (_runningCalculator.hasWork(session: session)) workingSessionIds.add(session.id);
        workingSessionIds.addAll(session.childSessionIds);
      }
      final running = work.sessions.where((session) => _runningCalculator.isRunning(session: session));
      switch (work.impact) {
        case PluginRestartGoesOn():
          continue;
        case PluginRestartStops(:final backgroundCommands):
          commands.addAll([for (final running in backgroundCommands) running.command]);
        case null:
          // Only while it works: an open session of an idle harness is no
          // sign of a command.
          if (work.sessions.any((session) => _runningCalculator.hasWork(session: session))) {
            unseenPluginIds.add(work.pluginId);
          }
          silentPluginIds.add(work.pluginId);
      }
      final unattended = running.where((session) => !memberSessionIds.contains(session.id));
      sessionCount += unattended.length;
      // One-off tasks are counted as sub-agents below.
      cutOffChatCount += unattended.where((session) => !taskSessionIds.contains(session.id)).length;
      if (running.any((session) => memberSessionIds.contains(session.id))) agentTurnRunning = true;
      // Whoever asked for a one-off task can't go on with it after a restart.
      final taskCount = running.where((session) => taskSessionIds.contains(session.id)).length;
      subAgentCount += taskCount;
      if (taskCount > 0) subAgentsResumable = false;
      for (final session in work.sessions) {
        subAgentCount += session.childSessionIds.length;
        if (session.childSessionIds.isNotEmpty && !work.subAgentsResumable) subAgentsResumable = false;
        if (session.awaitingInput) requestCount += await _requestCount(sessionId: session.id);
      }
    }
    final jobs = _dutyScripts.runningNames;
    final impact = RestartImpact(
      commandCount: commands.length,
      commandNames: [
        for (final command in commands)
          if (command != null) ?_commandNames.shortNameOf(command: command),
      ].take(_maxNames).toList(),
      subAgentCount: subAgentCount,
      subAgentsResumable: subAgentsResumable,
      requestCount: requestCount,
      secretCount: _secrets.memoryOnlyCount,
      scheduledJobCount: jobs.length,
      scheduledJobNames: jobs.take(_maxNames).toList(),
      unseenPluginIds: unseenPluginIds,
      agentTurnRunning: agentTurnRunning,
      cutOffChatCount: cutOffChatCount,
    );
    return (
      impact: impact,
      sessionCount: sessionCount,
      silentPluginIds: silentPluginIds,
      activityIncomplete: activityIncomplete,
      turnEndUnrecorded: (await _interruptions.runningSessionIds()).difference(workingSessionIds).isNotEmpty,
    );
  }

  /// A session that waits for the user has at least one request, also when the
  /// harness can't list it.
  Future<int> _requestCount({required String sessionId}) async {
    try {
      final (permissions, questions) = await (
        _permissions.getPendingPermissions(sessionId: sessionId),
        _questions.getPendingQuestions(sessionId: sessionId),
      ).wait;
      final count = permissions.length + questions.length;
      return count == 0 ? 1 : count;
    } on Object catch (error, stackTrace) {
      Log.w("Could not count the open requests of session $sessionId", error, stackTrace);
      return 1;
    }
  }
}
