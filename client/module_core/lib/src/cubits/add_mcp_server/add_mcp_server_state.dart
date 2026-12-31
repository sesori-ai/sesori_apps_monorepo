import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/added_mcp_sign_in_outcome.dart";
import "../../services/models/added_mcp_sign_in_phase.dart";

sealed class const AddMcpServerState();

/// The user fills in the fields.
final class const AddMcpServerEditing({
  /// Why the last try added nothing, or null.
  required final AddMcpServerFailure? failure,
}) extends AddMcpServerState;

/// The computer tries the server, which can take up to a minute.
final class const AddMcpServerTrying({required final String attemptId}) extends AddMcpServerState;

/// The user signs in in the browser.
final class const AddMcpServerSigningIn({
  required final String attemptId,

  /// Null while the computer prepares the page.
  required final AddedMcpSignInPhase? phase,
}) extends AddMcpServerState;

final class const AddMcpServerDone() extends AddMcpServerState;

sealed class const AddMcpServerFailure();

final class const AddMcpServerRefused({
  required final AddedMcpServerProblem problem,

  /// The server's name in the try that failed.
  required final String name,
}) extends AddMcpServerFailure;

/// The computer's answer was lost, so the server may have been added.
final class const AddMcpServerUnconfirmed() extends AddMcpServerFailure;

/// Signing in in the browser failed.
final class const AddMcpServerSignInFailed({
  required final AddedMcpSignInFailure failure,

  /// As [AddMcpServerRefused.name].
  required final String name,
}) extends AddMcpServerFailure;
