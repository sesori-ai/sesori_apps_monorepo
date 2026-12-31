import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/added_mcp_sign_in_outcome.dart";
import "../../services/models/added_mcp_sign_in_phase.dart";

sealed class const McpServerSetupState();

/// The user looks at the request and fills in the fields.
final class const McpServerSetupEditing({
  /// Why the last answer did not go through, or null.
  required final McpServerSetupFailure? failure,
}) extends McpServerSetupState;

/// The computer tries the server the user allowed, for up to a minute.
final class const McpServerSetupTrying({
  /// Names this try to the computer, so that Cancel stops no other device's.
  required final String attemptId,
}) extends McpServerSetupState;

/// The user signs in in the browser, which allows the request.
final class const McpServerSetupSigningIn({
  required final String attemptId,

  /// Null while the computer prepares the page.
  required final AddedMcpSignInPhase? phase,
}) extends McpServerSetupState;

final class const McpServerSetupDeclining() extends McpServerSetupState;

/// The user's answer counts.
final class const McpServerSetupDone() extends McpServerSetupState;

/// The request was answered elsewhere, replaced or withdrawn first.
final class const McpServerSetupClosed() extends McpServerSetupState;

sealed class const McpServerSetupFailure();

/// The try failed, so nothing was added or changed.
final class const McpServerSetupRefused({required final AddedMcpServerProblem problem}) extends McpServerSetupFailure;

/// The computer's answer to Allow was lost, so the server may have been added.
final class const McpServerSetupAllowUnconfirmed() extends McpServerSetupFailure;

/// Signing in in the browser failed.
final class const McpServerSetupSignInFailed({required final AddedMcpSignInFailure failure})
    extends McpServerSetupFailure;

final class const McpServerSetupDeclineFailed() extends McpServerSetupFailure;
