import "package:sesori_auth/sesori_auth.dart";

/// How starting an idle session's harness process, without a turn, went.
sealed class const SessionProcessStartResult();

/// The session is ready for reads that need it live, such as its MCP
/// servers. Also answered for a bridge that cannot start sessions on demand,
/// whose reads then say the session must be started, as they did before.
final class const SessionProcessStartReady() extends SessionProcessStartResult;

/// The harness cannot resume the session. [message], when the bridge gave
/// one, is the reason to show the user.
final class const SessionProcessStartRefused({required final String? message}) extends SessionProcessStartResult;

final class const SessionProcessStartFailure({required final ApiError error}) extends SessionProcessStartResult;
