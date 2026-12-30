import "dart:async";
import "dart:io";
import "dart:math";
import "dart:typed_data";

import "package:http/http.dart" as http;
import "package:meta/meta.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show isSshSession;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Console, Log, PluginStartAbortedException, StartAbortSignal;
import "package:sesori_shared/sesori_shared.dart";

import "auth_api.dart";
import "token.dart";

const int _perRequestTimeoutSeconds = 35; // Slightly longer than server's 30s long poll
const Duration _defaultPollInterval = Duration(milliseconds: 250);
const Duration _failedPollRetryDelay = Duration(seconds: 2);
const Duration _longestSignIn = Duration(minutes: 30); // Whatever the server says
const Duration _defaultPerRequestTimeout = Duration(seconds: _perRequestTimeoutSeconds);

/// Opens the default browser to [url].
///
/// Platform-specific:
/// - macOS: `open`
/// - Linux: `xdg-open`
/// - Windows: `rundll32 url.dll,FileProtocolHandler`
Future<void> openOAuthBrowser({required String url}) async {
  late final ProcessResult result;
  if (Platform.isMacOS) {
    result = await Process.run("open", [url]);
  } else if (Platform.isLinux) {
    result = await Process.run("xdg-open", [url]);
  } else if (Platform.isWindows) {
    // Hand the URL straight to the shell's protocol handler via rundll32
    // instead of `cmd /c start`. cmd.exe treats the `&` query-string
    // separators in an OAuth URL as command separators — it runs the first
    // segment and then tries to execute each remaining "name=value" fragment
    // as its own command — and `start` would additionally misread the URL as a
    // window title. rundll32 is launched without a shell, so the URL (every
    // `&` included) reaches the default browser verbatim.
    result = await Process.run("rundll32", ["url.dll,FileProtocolHandler", url]);
  } else {
    throw UnsupportedError("Unsupported platform: ${Platform.operatingSystem}");
  }

  if (result.exitCode != 0) {
    throw Exception("Browser launcher exited with code ${result.exitCode}: ${result.stderr}");
  }
}

/// Confidence that a URL can be opened in a graphical browser on this host.
enum BrowserOpenability() {
  /// A graphical browser is almost certainly reachable — open it confidently.
  yes,

  /// No graphical browser is reachable (headless host, or an SSH session on a
  /// platform where SSH cannot reach the desktop). Don't attempt a launch.
  no,

  /// Cannot be decided from the environment alone — attempt a best-effort open
  /// and rely on the always-printed URL when it turns out to be a no-op.
  unknown,
}

/// Detects whether a graphical browser can be launched on this host from the
/// environment and platform. Injected into [LoginOAuthService] so tests can
/// force a specific outcome; the decision table itself lives in the pure
/// [resolveBrowserOpenability] for direct testing.
BrowserOpenability detectBrowserOpenability() {
  final env = Platform.environment;
  final isLinux = Platform.isLinux;
  return resolveBrowserOpenability(
    isLinux: isLinux,
    isMacOS: Platform.isMacOS,
    isWindows: Platform.isWindows,
    hasDisplay: (env["DISPLAY"] ?? "").isNotEmpty || (env["WAYLAND_DISPLAY"] ?? "").isNotEmpty,
    isWsl: isLinux && _isWindowsSubsystemForLinux(env),
    isSsh: isSshSession(environment: env),
  );
}

/// Pure decision table for [detectBrowserOpenability], split out so the
/// per-platform reasoning is unit-testable without touching the real host.
///
/// Mirrors CPython's `webbrowser` gating on Linux (a GUI browser is only
/// reachable when `DISPLAY`/`WAYLAND_DISPLAY` is set, which also covers SSH X11
/// forwarding and WSLg). WSL without a display may still reach the Windows
/// browser via `wslview`, so it is `unknown` rather than `no`. SSH into Windows
/// cannot reach the interactive desktop, so it is `no`; a local Windows or
/// SSH-on-macOS session can't be proven either way without platform APIs, so it
/// stays `unknown`.
@visibleForTesting
BrowserOpenability resolveBrowserOpenability({
  required bool isLinux,
  required bool isMacOS,
  required bool isWindows,
  required bool hasDisplay,
  required bool isWsl,
  required bool isSsh,
}) {
  if (isLinux) {
    if (hasDisplay) {
      return BrowserOpenability.yes;
    }
    if (isWsl) {
      return BrowserOpenability.unknown;
    }
    return BrowserOpenability.no;
  }
  if (isMacOS) {
    return isSsh ? BrowserOpenability.unknown : BrowserOpenability.yes;
  }
  if (isWindows) {
    return isSsh ? BrowserOpenability.no : BrowserOpenability.unknown;
  }
  return BrowserOpenability.no;
}

bool _isWindowsSubsystemForLinux(Map<String, String> env) {
  if ((env["WSL_DISTRO_NAME"] ?? "").isNotEmpty || (env["WSL_INTEROP"] ?? "").isNotEmpty) {
    return true;
  }
  // Fallback for shells that drop the WSL_* vars (e.g. after sudo): the WSL
  // kernel advertises itself in /proc/version.
  try {
    return File("/proc/version").readAsStringSync().toLowerCase().contains("microsoft");
  } on IOException {
    return false;
  }
}

enum OAuthLoginFailure() {
  denied,
  expired,
  failed,
}

/// A browser sign-in that ended without an account.
class const OAuthLoginException({required final OAuthLoginFailure failure, required final String message})
    implements Exception {
  @override
  String toString() => "OAuthLoginException: $message";
}

class LoginOAuthService({
  required final AuthApi _api,
  required final AuthClientType _clientType,
  required final DeviceInfo _device,
  required final Future<void> Function({required String url}) _browserLauncher,
  required final BrowserOpenability Function() _browserOpenability,
  required final StartAbortSignal _startAborted,
  @visibleForTesting final Duration _pollInterval = _defaultPollInterval,
  @visibleForTesting final Duration? _pollTimeout,
  @visibleForTesting final Duration _perRequestTimeout = _defaultPerRequestTimeout,
  @visibleForTesting Future<void> Function(Duration duration)? delay,
}) {
  final Future<void> Function(Duration duration) _delay = delay ?? Future<void>.delayed;

  /// Starts the OAuth login flow through the auth backend's pending-session API.
  ///
  /// The temporary session token is generated in memory, sent only through the
  /// `X-Sesori-Session-Token` header, and never persisted or placed in URLs.
  Future<({TokenData tokens, String sessionToken})> performOAuthLogin({required OAuthProvider provider}) async {
    final sessionToken = _generateSessionToken();
    final initResp = await _api.initOAuthSession(
      provider: provider,
      sessionToken: sessionToken,
      clientType: _clientType,
      device: _device,
    );
    // One deadline for everything from here on, opening the browser included.
    final sinceStart = Stopwatch()..start();
    final serverLimit = Duration(seconds: initResp.expiresIn);
    final timeLimit = _pollTimeout ?? (serverLimit < _longestSignIn ? serverLimit : _longestSignIn);
    Duration remaining() => timeLimit - sinceStart.elapsed;

    // The URL is ALWAYS printed, on its own line, so login works even when no
    // browser can be opened: the bridge frequently runs headless (servers, SSH
    // sessions, containers), and a launcher exit code of 0 only means the OS
    // accepted the request, not that a browser actually appeared. We attempt an
    // automatic open unless we're confident none is reachable, and soften the
    // wording from "Opening" to "Attempting to open" when it's uncertain. The
    // messaging is identical across platforms — only the environment differs.
    final openability = _browserOpenability();
    switch (openability) {
      case BrowserOpenability.yes:
        Console.message("Opening your browser to complete ${provider.label} login...");
        Console.message("If it doesn't open automatically, open this URL manually to continue:");
      case BrowserOpenability.unknown:
        Console.message("Attempting to open your browser to complete ${provider.label} login...");
        Console.message("If it doesn't open, open this URL manually to continue:");
      case BrowserOpenability.no:
        Console.message("No graphical browser detected (e.g. a headless or SSH session).");
        Console.message("Open this URL to complete ${provider.label} login:");
    }
    Console.message(initResp.authUrl);
    if (openability != BrowserOpenability.no) {
      try {
        await _orAborted(_browserLauncher(url: initResp.authUrl)).timeout(remaining());
      } on PluginStartAbortedException {
        rethrow;
      } catch (e) {
        Console.message("Could not open a browser automatically; open the URL above manually: $e");
      }
    }

    Console.message("Waiting for authorization...");
    final tokens = await _pollForCompletion(
      provider: provider,
      sessionToken: sessionToken,
      remaining: remaining,
    );
    return (tokens: tokens, sessionToken: sessionToken);
  }

  Future<void> ackOAuthSessionCompletion({required String sessionToken}) {
    return _api.ackOAuthSessionCompletion(sessionToken: sessionToken);
  }

  /// Ends the wait for [work] as soon as the user stops the start (Ctrl+C).
  Future<T> _orAborted<T>(Future<T> work) => Future.any([
    work,
    _startAborted.whenAborted.then<T>((_) => throw const PluginStartAbortedException()),
  ]);

  /// Asks until the sign-in ends or no time is [remaining]. A failed request is
  /// tried again: the user may still be in the browser when the network drops.
  Future<TokenData> _pollForCompletion({
    required OAuthProvider provider,
    required String sessionToken,
    required Duration Function() remaining,
  }) async {
    Future<void> wait(Duration delay) async {
      final left = remaining();
      final capped = delay < left ? delay : left;
      if (capped > Duration.zero) await _orAborted(_delay(capped));
    }

    while (true) {
      if (_startAborted.isAborted) throw const PluginStartAbortedException();
      final left = remaining();
      if (left <= Duration.zero) break;
      final requestTimeout = left < _perRequestTimeout ? left : _perRequestTimeout;
      final AuthSessionStatusResponse status;
      try {
        status = await _orAborted(_api.getOAuthSessionStatus(sessionToken: sessionToken)).timeout(requestTimeout);
      } on TimeoutException catch (error, stackTrace) {
        // The server holds each request, so the sign-in's own time usually ends inside one.
        if (requestTimeout == left) break;
        Log.w("Sign-in status request timed out; trying again", error, stackTrace);
        await wait(_failedPollRetryDelay);
        continue;
      } on http.ClientException catch (error, stackTrace) {
        Log.w("Sign-in status request failed; trying again", error, stackTrace);
        await wait(_failedPollRetryDelay);
        continue;
      } on AuthApiException catch (error, stackTrace) {
        if (error.statusCode < 500) rethrow;
        Log.w("Sign-in status request failed; trying again", error, stackTrace);
        await wait(_failedPollRetryDelay);
        continue;
      }
      if (_startAborted.isAborted) throw const PluginStartAbortedException();

      switch (status) {
        case AuthSessionStatusResponsePending():
          await wait(_pollInterval);
        case AuthSessionStatusResponseComplete(:final accessToken, :final refreshToken, :final user):
          if (accessToken.isEmpty || refreshToken.isEmpty) {
            throw Exception("auth session response missing tokens");
          }
          final username = user.providerUsername ?? "";
          if (username.isNotEmpty) {
            Console.message("Login successful! Welcome, $username");
          } else {
            Console.message("Login successful!");
          }
          return TokenData(
            accessToken: accessToken,
            refreshToken: refreshToken,
            lastProvider: provider,
          );
        case AuthSessionStatusResponseDenied():
          throw const OAuthLoginException(failure: OAuthLoginFailure.denied, message: "authorization denied");
        case AuthSessionStatusResponseExpired():
          throw const OAuthLoginException(failure: OAuthLoginFailure.expired, message: "authorization expired");
        case AuthSessionStatusResponseError(:final message):
          throw OAuthLoginException(failure: OAuthLoginFailure.failed, message: "authorization failed: $message");
      }
    }

    throw const OAuthLoginException(
      failure: OAuthLoginFailure.expired,
      message: "timed out waiting for authorization",
    );
  }

  String _generateSessionToken() {
    final random = Random.secure();
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }

    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, "0")).join();
  }
}
