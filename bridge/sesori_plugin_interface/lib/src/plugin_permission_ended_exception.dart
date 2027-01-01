import "plugin_operation_exception.dart";

/// How a permission request ended when its step did not run, or without an
/// answer from Sesori.
///
/// [notRunText] is the error of the step it was for, when that step did not
/// run, written for the user. The bridge passes it on for every kind of step.
enum PluginPermissionEnd({required final String? notRunText}) {
  /// The harness stopped waiting because nobody answered.
  unanswered(notRunText: "Not run: nobody answered in time"),

  /// The harness did not run the step, and does not say whether someone
  /// refused it elsewhere or nobody answered.
  refusedOrUnanswered(notRunText: "Not run: refused or not answered in time"),

  /// The user refused it in Sesori.
  refusedInSesori(notRunText: "You didn't allow this step"),

  /// Someone answered it in another client of the harness.
  answeredElsewhere(notRunText: null),
}

/// A reply came for a permission request that had already ended, so the reply
/// changed nothing.
class const PluginPermissionEndedException({
  required super.operation,
  required final PluginPermissionEnd end,
}) extends PluginOperationException {
  this : super(statusCode: 409, message: "the permission request had already ended");
}
