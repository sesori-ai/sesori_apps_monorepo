import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart" show TaskSchedule;

part "sesori_duty.freezed.dart";
part "sesori_duty.g.dart";

/// A reminder of a Sesori profile: each fire adds a work item made from
/// [template] to its owner's list.
final class const SesoriDuty({
  required final String id,
  required final String profileId,

  /// The agent that owns the duty, or null when the profile's orchestrator
  /// does. The list a fire adds to is the owner's at the time it fires.
  required final String? ownerAgentId,
  required final String name,

  /// The generic kind of work the duty is, such as Maintenance or SEO.
  required final String? category,

  /// The project folders the duty targets, from its profile's known
  /// projects; possibly empty.
  required final List<String> projects,
  required final DutyCadence cadence,
  required final WorkTemplate template,
  required final bool enabled,

  /// When the duty fires next; null while disabled, or once a one-off duty
  /// has fired.
  required final DateTime? nextDueAt,
  required final bool needsReassignment,

  /// The persistent secret a script duty's script runs with, by id; only
  /// the id is stored. Null for no secret, and always for a scheduled duty.
  required final String? secretId,

  /// Where the user stands on runs with [secretId] while it is not always
  /// allowed.
  required final DutySecretApproval secretApproval,
  required final DateTime createdAt,
  required final DateTime updatedAt,
}) {
  /// This duty given to the agent [ownerAgentId], or with null to its
  /// profile's orchestrator, with the secret binding [secret] and [command]
  /// (in the new owner's folder), edited at [updatedAt].
  SesoriDuty handedTo({
    required String? ownerAgentId,
    required DutySecretBinding secret,
    required WorkCommand? command,
    required DateTime updatedAt,
  }) => SesoriDuty(
    id: id,
    profileId: profileId,
    ownerAgentId: ownerAgentId,
    name: name,
    category: category,
    projects: projects,
    cadence: cadence,
    template: template.copyWith(command: command),
    enabled: enabled,
    nextDueAt: nextDueAt,
    needsReassignment: needsReassignment,
    secretId: secret.secretId,
    secretApproval: secret.approval,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

/// A duty's secret and where the user stands on runs with it.
typedef DutySecretBinding = ({String? secretId, DutySecretApproval approval});

/// When a duty fires. Rows saved while `scheduled` was the only kind carry no
/// `kind`, hence the fallback.
@Freezed(unionKey: "kind", fallbackUnion: "scheduled", fromJson: true, toJson: true, copyWith: false)
sealed class DutyCadence with _$DutyCadence {
  /// On [schedule], whose wall-clock times are in [timeZone], as a scheduled
  /// task's.
  const factory scheduled({required TaskSchedule schedule, required String timeZone}) = DutyCadenceScheduled;

  /// Whenever the shell command [script], run every [everyMinutes] minutes,
  /// exits 0 and prints something; what it prints is the fire's details.
  const factory script({required String script, required int everyMinutes}) = DutyCadenceScript;

  factory fromJson(Map<String, dynamic> json) => _$DutyCadenceFromJson(json);
}

/// Where the user stands on a script duty's runs with its secret.
sealed class const DutySecretApproval();

/// Nothing is asked: the next run that needs the user's approval asks.
final class const DutySecretApprovalNone() extends DutySecretApproval;

/// The approval To-do [todoId] is open; runs that come due meanwhile are
/// skipped.
final class const DutySecretApprovalWaiting({required final String todoId}) extends DutySecretApproval;

/// The user denied a run: none asks or runs until the script or the secret
/// changes.
final class const DutySecretApprovalDenied() extends DutySecretApproval;

/// The work item each fire of a duty adds.
@Freezed(fromJson: true, toJson: true)
sealed class WorkTemplate with _$WorkTemplate {
  const factory({
    required String name,
    required String? summary,
    required String? details,
    required List<String> subtasks,

    /// A shell command each fire of a scheduled duty runs first, whose result
    /// is appended to the item's details.
    required WorkCommand? command,
  }) = _WorkTemplate;

  factory fromJson(Map<String, dynamic> json) => _$WorkTemplateFromJson(json);
}

/// A shell command a duty runs before each fire, in the folder it was written
/// for.
@Freezed(fromJson: true, toJson: true)
sealed class WorkCommand with _$WorkCommand {
  const factory({required String command, required String workingDirectory}) = _WorkCommand;

  factory fromJson(Map<String, dynamic> json) => _$WorkCommandFromJson(json);
}

/// Who a duty is given to: Sesori, the profile's orchestrator, or one of its
/// agents.
sealed class const DutyOwner();

/// Sesori itself, whichever session is the profile's orchestrator when the
/// duty fires; stored as a null owner.
final class const DutyOwnerSesori() extends DutyOwner;

final class const DutyOwnerAgent({required final String agentId}) extends DutyOwner;

/// What an edit of a duty changes; a null field keeps its value.
final class const DutyEdit({
  required final String? name,
  required final String? category,
  required final List<String>? projects,
  required final DutyOwner? owner,
  required final DutyCadenceEdit? cadence,
  required final String? itemName,
  required final String? itemSummary,
  required final String? itemDetails,
  required final List<String>? itemSubtasks,
  required final bool? enabled,
  required final DutySecretEdit? secret,
  required final DutyCommandEdit? command,
});

/// How an edit changes a scheduled duty's pre-run command.
sealed class const DutyCommandEdit();

final class const DutyCommandSet({required final String command}) extends DutyCommandEdit;

final class const DutyCommandCleared() extends DutyCommandEdit;

/// The cadence a new duty is created with.
sealed class const DutyCadenceRequest();

final class const DutyCadenceRequestFixed({required final DutyCadence cadence}) extends DutyCadenceRequest;

/// A one-off [minutes] from now, shown in [timeZone], or this computer's
/// zone when null.
final class const DutyCadenceRequestRelative({required final int minutes, required final String? timeZone})
    extends DutyCadenceRequest;

/// How an edit changes a script duty's secret.
sealed class const DutySecretEdit();

final class const DutySecretSet({required final String secretId}) extends DutySecretEdit;

final class const DutySecretCleared() extends DutySecretEdit;

/// How an edit changes a duty's cadence; a null field keeps its value. A
/// duty turned from one kind to the other needs every field of the new kind.
sealed class const DutyCadenceEdit();

final class const DutyCadenceEditScheduled({
  required final TaskSchedule? schedule,
  required final String? timeZone,
}) extends DutyCadenceEdit;

final class const DutyCadenceEditScript({
  required final String? script,
  required final int? everyMinutes,
}) extends DutyCadenceEdit;

/// Makes the duty a one-off [minutes] from now, shown in [timeZone], or this
/// computer's zone when null.
final class const DutyCadenceEditRelative({required final int minutes, required final String? timeZone})
    extends DutyCadenceEdit;
