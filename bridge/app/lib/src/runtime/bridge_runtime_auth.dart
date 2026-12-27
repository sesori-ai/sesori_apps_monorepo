import 'dart:io';

import 'package:sesori_plugin_interface/sesori_plugin_interface.dart' show Console, Log;
import 'package:sesori_shared/sesori_shared.dart';

import '../auth/auth_repository.dart';
import '../auth/login_email_repository.dart';
import '../auth/login_oauth_service.dart';
import '../auth/token.dart';
import '../server/repositories/terminal_prompt_repository.dart';
import '../services/bridge_startup_retry_service.dart';
import 'bridge_cli_options.dart';

const Duration _oAuthAckTimeout = Duration(seconds: 5);

class const BridgeRuntimeAuthService({
  required final LoginEmailRepository _loginEmailRepository,
  required final LoginOAuthService _loginOAuthService,
  required final TerminalPromptRepository _terminalPromptRepository,
  required final AuthRepository _authRepository,
  required final BridgeStartupRetryService _startupRetryService,
  required final Future<TokenData> Function() _loadTokens,
  required final Future<void> Function(TokenData tokens) _saveTokens,
  required final Future<void> Function() _clearTokens,
}) {
  Future<AuthProvider> promptForProvider() async {
    while (true) {
      final input = (await _terminalPromptRepository.askLoginMethod())?.trim();

      if (input == null) {
        throw Exception('EOF reached while reading login provider choice');
      }

      switch (input) {
        case '1':
          return AuthProvider.github;
        case '2':
          return AuthProvider.google;
        case '3':
          return AuthProvider.apple;
        case '4':
          return AuthProvider.email;
        default:
          _terminalPromptRepository.showLine(message: 'Invalid choice. Please enter 1, 2, 3, or 4.');
      }
    }
  }

  /// Returns valid tokens, and whether they came from an interactive login in
  /// this call (provider picked on stdin or reused, then the browser or email
  /// login the user completed) rather than from stored or refreshed tokens.
  Future<({TokenData tokens, bool interactiveLogin})> ensureAuthenticated({required BridgeCliOptions options}) async {
    TokenData? storedTokens;
    try {
      storedTokens = await _loadTokens();
    } on PathNotFoundException {
      // Token file or its parent directory does not exist — fall through to
      // login below. PathNotFoundException is the portable "missing path"
      // signal: POSIX ENOENT, Windows ERROR_FILE_NOT_FOUND (errno 2), and
      // Windows ERROR_PATH_NOT_FOUND (errno 3, e.g. the %LOCALAPPDATA%\sesori
      // directory missing on first run) all surface as this type.
    } on FormatException {
      // Invalid token data (e.g., missing/invalid lastProvider) — treat as no valid tokens
      await _clearTokens();
      storedTokens = null;
      // Fall through to login below
    }

    final tokens = storedTokens;
    if (tokens != null) {
      final validated = await _startupRetryService.run(operation: () => _validateStoredTokens(tokens: tokens));
      if (validated != null) return (tokens: validated, interactiveLogin: false);
    }

    final provider = storedTokens?.lastProvider ?? await promptForProvider();

    final loggedInTokens = await _loginAndPersist(
      authBackendUrl: options.authBackendUrl,
      provider: provider,
    );
    return (tokens: loggedInTokens, interactiveLogin: true);
  }

  Future<TokenData?> _validateStoredTokens({required TokenData tokens}) async {
    final lookup = await _authRepository.lookupCurrentUser(accessToken: tokens.accessToken);
    switch (lookup) {
      case AuthUserFound():
        final tokensToSave = TokenData(
          accessToken: tokens.accessToken,
          refreshToken: tokens.refreshToken,
          lastProvider: tokens.lastProvider,
        );
        await _saveTokens(tokensToSave);
        return tokensToSave;
      case AuthUserRejected(statusCode: 401):
        final refresh = await _authRepository.refreshToken(refreshToken: tokens.refreshToken);
        switch (refresh) {
          case AuthTokenRefreshed(:final response):
            final tokensToSave = TokenData(
              accessToken: response.accessToken,
              refreshToken: response.refreshToken,
              lastProvider: tokens.lastProvider,
            );
            await _saveTokens(tokensToSave);
            return tokensToSave;
          case AuthTokenRefreshRejected():
            break;
        }
      case AuthUserRejected():
        break;
    }
    return null;
  }

  Future<void> logAuthenticatedUser({
    required String accessToken,
  }) async {
    try {
      final username = await _authRepository.fetchUsername(accessToken: accessToken);
      Console.status('Authenticated as $username');
    } catch (error) {
      Log.w('Authenticated (unable to fetch profile username: $error)');
    }
  }

  Future<TokenData> _loginAndPersist({
    required String authBackendUrl,
    required AuthProvider provider,
  }) async {
    final TokenData tokens;
    final String? oAuthSessionToken;
    switch (provider) {
      case OAuthProvider():
        final result = await _loginOAuthService.performOAuthLogin(provider: provider);
        tokens = result.tokens;
        oAuthSessionToken = result.sessionToken;
      case EmailAuthProvider():
        tokens = await _loginEmailRepository.performEmailLogin();
        oAuthSessionToken = null;
    }

    final tokensToSave = TokenData(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      lastProvider: provider,
    );
    await _saveTokens(tokensToSave);
    if (oAuthSessionToken != null) {
      try {
        await _loginOAuthService.ackOAuthSessionCompletion(sessionToken: oAuthSessionToken).timeout(_oAuthAckTimeout);
      } catch (error) {
        Log.w('Failed to acknowledge OAuth session completion; server will expire it: $error');
      }
    }
    return tokensToSave;
  }
}
