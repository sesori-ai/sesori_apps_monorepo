import "package:sesori_shared/sesori_shared.dart";

/// How a sign-in to an MCP server in the browser ended.
sealed class const AddedMcpSignInOutcome();

final class const AddedMcpSignInDone() extends AddedMcpSignInOutcome;

/// The user stopped it or closed its page.
final class const AddedMcpSignInCancelled() extends AddedMcpSignInOutcome;

sealed class const AddedMcpSignInFailure() extends AddedMcpSignInOutcome;

/// Nothing was saved.
final class const AddedMcpSignInRefused({required final AddedMcpServerProblem problem}) extends AddedMcpSignInFailure;

/// The computer's last answer was lost, so the sign-in may have worked.
final class const AddedMcpSignInUnconfirmed() extends AddedMcpSignInFailure;

/// Another sign-in of this app has its page open.
final class const AddedMcpSignInBrowserBusy() extends AddedMcpSignInFailure;

/// This device could not open the page.
final class const AddedMcpSignInPageNotOpened() extends AddedMcpSignInFailure;
