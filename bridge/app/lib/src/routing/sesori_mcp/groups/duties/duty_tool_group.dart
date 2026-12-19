import "dart:convert";

import "package:sesori_shared/sesori_shared.dart" show SesoriToolDetail;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/mappers/plugin_to_shared_mapping.dart";
import "../../../../repositories/models/sesori_duty.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/duty_service.dart";
import "../../../../services/work_list_service.dart";
import "../../models/duty_tool_arguments.dart";
import "../schedule_tool_schema.dart";
import "../secrets/secret_tool_group.dart";
import "duty_tool.dart";

/// The duties of a Sesori profile: recurring or one-off work the
/// orchestrator gives to itself or an agent, and an agent gives itself.
class DutyToolGroup({required final DutyService _duties}) implements SesoriToolGroup {
  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(
    nestedPlaces: {"_RelativeScheduleArguments": "schedule."},
    kindFields: {
      "schedule": dutyScheduleKindFields,
    },
  );

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.duties;

  @override
  String get title => "Duties";

  @override
  String get summary => "Sesori and its agents schedule recurring or one-off work.";

  @override
  String get instructions =>
      "A duty is recurring or one-off work: each time it is due, it adds one item to its owner's work list and tells "
      "the owner right away, into its running turn when its harness allows it. While a script duty's item is not "
      "completed, its new output is added to that item instead. Use a one-off duty for a reminder or to check back "
      "later, instead of a harness timer, a sleep or a polling loop. Sesori creates duties for anyone; an agent "
      "creates and changes its own.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in DutyTool.values) tool.definition];

  /// None: the tool descriptions say enough.
  @override
  SesoriToolGuide? get guide => null;

  @override
  Future<void> start() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    try {
      return SesoriToolSuccess(
        text: await _call(tool: tool, caller: caller, arguments: arguments),
      );
    } on DutyRefusedException catch (error) {
      return SesoriToolFailure(text: _refusal(reason: error.reason));
    } on UnknownDutyProjectException catch (error) {
      return SesoriToolFailure(
        text:
            "${error.project} is not a known project. Known projects: "
            "${error.knownProjects.isEmpty ? "none yet, as no agent works in a project folder" : error.knownProjects.join(", ")}.",
      );
    }
  }

  Future<String> _call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (DutyTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case DutyTool.listDuties:
        if (arguments.keys.firstOrNull case final unknown?) {
          throw InvalidToolArguments(reason: "list_duties takes no arguments, but got $unknown.");
        }
        final duties = await _duties.listDuties(caller: caller);
        final projects = await _duties.knownProjects(caller: caller);
        final categories = {for (final duty in duties) ?duty.category};
        return [
          if (duties.isEmpty) "No duties." else ...[for (final duty in duties) _dutyText(duty: duty)],
          "Categories in use: ${categories.isEmpty ? "none" : categories.join(", ")}.",
          "Known projects: ${projects.isEmpty ? "none" : projects.join(", ")}.",
        ].join("\n");
      case DutyTool.createDuty:
        final args = _arguments.parse(json: arguments, fromJson: CreateDutyArguments.fromJson);
        final name = requiredToolText(value: args.name, field: "name");
        final script = _givenScript(script: args.script);
        final created = await _duties.createDuty(
          caller: caller,
          name: name,
          category: optionalToolText(value: args.category),
          projects: _projects(given: args.projects),
          owner: switch (optionalToolText(value: args.owner)) {
            final owner? => _owner(value: owner),
            null => null,
          },
          // every_minutes belongs to a script, so it is unused without one.
          cadence: switch ((
            args.schedule,
            optionalToolText(value: args.timeZone),
            script,
            script == null ? null : args.everyMinutes,
          )) {
            (DutyScheduleRelative(:final minutes), final timeZone, null, null) => DutyCadenceRequestRelative(
              minutes: minutes,
              timeZone: timeZone,
            ),
            (DutyScheduleFixed(:final schedule), final timeZone, null, null) => DutyCadenceRequestFixed(
              cadence: DutyCadence.scheduled(
                schedule: schedule,
                timeZone: timeZone ?? (throw const InvalidToolArguments(reason: "schedule needs time_zone.")),
              ),
            ),
            (null, null, final script?, final everyMinutes) => DutyCadenceRequestFixed(
              cadence: DutyCadence.script(
                script: script,
                everyMinutes: everyMinutes ?? (throw const InvalidToolArguments(reason: "script needs every_minutes.")),
              ),
            ),
            _ => throw const InvalidToolArguments(
              reason: "Give either schedule with time_zone, or script with every_minutes, not both.",
            ),
          },
          template: WorkTemplate(
            name: optionalToolText(value: args.itemName) ?? name,
            summary: optionalToolText(value: args.itemSummary),
            details: optionalToolText(value: args.itemDetails),
            subtasks: _subtasks(texts: args.itemSubtasks ?? const []),
            command: null,
          ),
          secretId: optionalToolText(value: args.secretId),
          command: optionalToolText(value: args.command),
        );
        return SesoriToolDetail.createdDuty(name: created.name).leading(
          text: "Created duty “${created.name}” (id: ${created.id}). ${_next(duty: created)}",
        );
      case DutyTool.updateDuty:
        final args = _arguments.parse(json: arguments, fromJson: UpdateDutyArguments.fromJson);
        final script = _givenScript(script: args.script);
        final timeZone = optionalToolText(value: args.timeZone);
        final updated = await _duties.updateDuty(
          caller: caller,
          dutyId: args.dutyId,
          edit: DutyEdit(
            name: optionalToolText(value: args.name),
            category: optionalToolText(value: args.category),
            projects: _projects(given: args.projects),
            owner: switch (optionalToolText(value: args.owner)) {
              final owner? => _owner(value: owner),
              null => null,
            },
            cadence: switch ((
              schedule: args.schedule,
              timeZone: timeZone,
              script: script,
              // Alone, every_minutes changes a script duty's interval; beside a
              // schedule and no script, it is unused.
              everyMinutes: script == null && (args.schedule != null || timeZone != null) ? null : args.everyMinutes,
            )) {
              (schedule: null, timeZone: null, script: null, everyMinutes: null) => null,
              (schedule: DutyScheduleRelative(:final minutes), :final timeZone, script: null, everyMinutes: null) =>
                DutyCadenceEditRelative(minutes: minutes, timeZone: timeZone),
              (:final schedule, :final timeZone, script: null, everyMinutes: null) => DutyCadenceEditScheduled(
                schedule: switch (schedule) {
                  DutyScheduleFixed(:final schedule) => schedule,
                  DutyScheduleRelative() || null => null,
                },
                timeZone: timeZone,
              ),
              (schedule: null, timeZone: null, :final script, :final everyMinutes) => DutyCadenceEditScript(
                script: script,
                everyMinutes: everyMinutes,
              ),
              _ => throw const InvalidToolArguments(
                reason: "Give either schedule and time_zone, or script and every_minutes, not both.",
              ),
            },
            itemName: optionalToolText(value: args.itemName),
            itemSummary: optionalToolText(value: args.itemSummary),
            itemDetails: optionalToolText(value: args.itemDetails),
            itemSubtasks: switch (args.itemSubtasks) {
              final texts? => _subtasks(texts: texts),
              null => null,
            },
            enabled: args.enabled,
            secret: switch (optionalToolText(value: args.secretId)) {
              null => null,
              noSecret => const DutySecretCleared(),
              final secretId => DutySecretSet(secretId: secretId),
            },
            command: switch (optionalToolText(value: args.command)) {
              null => null,
              noCommand => const DutyCommandCleared(),
              final command => DutyCommandSet(command: command),
            },
          ),
        );
        return "Updated duty “${updated.name}”. ${_next(duty: updated)}";
      case DutyTool.deleteDuty:
        final args = _arguments.parse(json: arguments, fromJson: DutyIdArguments.fromJson);
        final deleted = await _duties.deleteDuty(caller: caller, dutyId: args.dutyId);
        return "Deleted duty “${deleted.name}”.";
    }
  }

  /// [script], or null when it is left out or blank: callers that fill every
  /// field send an empty script with a schedule.
  static String? _givenScript({required String? script}) => switch (script) {
    final given? when given.trim().isNotEmpty => given,
    _ => null,
  };

  static DutyOwner _owner({required String value}) =>
      value == sesoriOwner ? const DutyOwnerSesori() : DutyOwnerAgent(agentId: value);

  /// [given], or null when absent or empty: a caller that fills every field
  /// sends an empty list for one it means to leave out, as it sends blank
  /// text.
  static List<String>? _projects({required List<String>? given}) => given == null || given.isEmpty ? null : given;

  static List<String> _subtasks({required List<String> texts}) => [
    for (final text in texts) requiredToolText(value: text, field: "item_subtasks"),
  ];

  static String _next({required SesoriDuty duty}) => switch (duty.nextDueAt) {
    final next? => "Next fire: ${next.toIso8601String()}.",
    null when !duty.enabled => "It is off.",
    null => "It has no fire left.",
  };

  static String _dutyText({required SesoriDuty duty}) {
    final template = duty.template;
    return [
      "- ${duty.name} (id: ${duty.id})",
      if (duty.category case final category?) "  category: $category",
      "  projects: ${duty.projects.isEmpty ? "none" : duty.projects.join(", ")}",
      "  owner: ${duty.ownerAgentId ?? "Sesori"}",
      switch (duty.cadence) {
        DutyCadenceScheduled(:final schedule, :final timeZone) =>
          "  schedule: ${jsonEncode(schedule.toJson())} in $timeZone",
        DutyCadenceScript(:final script, :final everyMinutes) =>
          "  runs every $everyMinutes min, firing when it prints something: $script",
      },
      if (duty.secretId case final secretId?)
        "  runs with secret $secretId${duty.secretApproval is DutySecretApprovalDenied ? " (the user denied it; edit the script or secret to ask again)" : ""}",
      "  ${_next(duty: duty)}",
      "  item: ${template.name}${template.subtasks.isEmpty ? "" : " (${template.subtasks.length} subtasks)"}",
      if (template.command case final command?)
        "  runs a command first, in ${command.workingDirectory}: ${command.command}",
    ].join("\n");
  }

  String _refusal({required DutyRefusal reason}) {
    return switch (reason) {
      DutyRefusal.notSesori => "Only Sesori and its agents use these tools.",
      DutyRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can do that.",
      DutyRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      DutyRefusal.unknownDuty => "No duty of that id is yours to change. Find ids with list_duties.",
      DutyRefusal.blankName => "name is empty.",
      DutyRefusal.nameTooLong => "name is longer than ${DutyService.maxNameLength} characters.",
      DutyRefusal.categoryTooLong => "category is longer than ${DutyService.maxCategoryLength} characters.",
      DutyRefusal.blankItemName => "item_name is empty.",
      DutyRefusal.itemNameTooLong => "item_name is longer than ${WorkListService.maxNameLength} characters.",
      DutyRefusal.summaryTooLong => "item_summary is longer than ${WorkListService.maxSummaryLength} characters.",
      DutyRefusal.detailsTooLong => "item_details is longer than ${WorkListService.maxDetailsLength} characters.",
      DutyRefusal.subtaskTooLong => "A subtask is longer than ${WorkListService.maxSubtaskLength} characters.",
      DutyRefusal.noticeMarker =>
        "A name or subtask cannot contain [SESORI NOTICE], [FOR THE AGENT] or [END SESORI NOTICE]; reword it "
            "without them.",
      DutyRefusal.invalidSchedule => "schedule has a time or date that does not exist.",
      DutyRefusal.hoursOutOfRange => "everyHours takes 1 to 12 hours.",
      DutyRefusal.unsupportedSchedule => "This bridge does not know that schedule kind.",
      DutyRefusal.unknownTimeZone => "time_zone is not an IANA time zone this bridge knows.",
      DutyRefusal.onceTimeInPast => "A once schedule's time has already passed.",
      DutyRefusal.minutesOutOfRange =>
        "schedule.minutes takes 1 to ${DutyService.maxRelativeMinutes} minutes (a week); for later, use "
            "once with at.",
      DutyRefusal.blankScript => "script is empty.",
      DutyRefusal.scriptTooLong => "script is longer than ${DutyService.maxScriptLength} characters.",
      DutyRefusal.everyMinutesOutOfRange => "every_minutes takes 1 to 10080 minutes (a week).",
      DutyRefusal.incompleteCadence =>
        "To turn a duty from a schedule to a script, give script and every_minutes; to turn it back, give schedule "
            "and time_zone.",
      DutyRefusal.scriptNeedsApproveEverything =>
        "Only a session set to approve everything can write a duty's script, as Sesori runs it without asking.",
      DutyRefusal.commandNeedsSchedule =>
        "command is only for a scheduled duty: a script duty runs its script instead.",
      DutyRefusal.blankCommand => "command is empty.",
      DutyRefusal.commandTooLong => "command is longer than ${DutyService.maxScriptLength} characters.",
      DutyRefusal.secretNeedsScript => "secret_id is only for a script duty: its script is what runs with the secret.",
      DutyRefusal.unknownSecret =>
        "The duty owner's session received no secret of that id. A duty can use only a secret its owner received "
            "on a secret question.",
      DutyRefusal.secretNotPersistent =>
        "That secret is kept only until the bridge restarts, so a duty can't keep using it. Ask the user for it "
            "again on a secret question with retention persistent.",
      DutyRefusal.hiddenCharacters => SecretToolGroup.hiddenCharactersText(field: "script"),
      DutyRefusal.secretStoreLocked =>
        "That secret is saved, but this computer's secret store wasn't available when Sesori started; it becomes "
            "usable after Sesori restarts with the store unlocked (normally after logging in to this computer).",
    };
  }
}
