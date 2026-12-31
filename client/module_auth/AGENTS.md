# sesori_auth — Authentication Package

Standalone pure Dart package encapsulating all authentication concerns: token lifecycle, OAuth flow, and authenticated HTTP. Zero Flutter dependency.

See [`../AGENTS.md`](../AGENTS.md) for shared conventions (architecture layering, DI, testing, error handling).

## Error Handling

**Never silently swallow** (see the repo-root `AGENTS.md`): a `catch` that swallows and continues (no-op/best-effort) must log, and a catch-all especially. But don't double-log when the catch already surfaces the failure (rethrows, or returns/yields an explicit failure the caller renders). Pass the error as the logger argument (`Log.w("msg", error, st)`), don't string-interpolate it.

## Public API (exported from barrel file)

Only these types are exported. Everything else is internal (`lib/src/`).

### Interfaces

- `AuthTokenProvider` — read-only access to a fresh token (`getFreshAccessToken()`). Injected by consumers that need a raw token string (e.g. relay WebSocket auth).
- `OAuthFlowProvider` — drives OAuth login: PKCE generation, auth URL fetch, code exchange. Injected by `LoginCubit`.
- `AuthSession` — auth state stream, getCurrentUser, logout. Used by consumers such as `ConnectionService`, `LoginCubit`, `SplashCubit` and `SettingsCubit`.
- `accountEnded` on `AuthSession` — fires when what the user wrote or said must go with their account: they signed out, or another account took its place. Each owner of such data clears its own.
- `BridgeIdentityKeyRegistrar` — writes a bridge's identity key to the auth server's key directory with the refresh token (`KeyDirectoryService`). Injected by the desktop app's `HostedBridgeIdentityKeyService`, since its hosted bridge holds only an access token.
- `DeviceKeyEnrollment` — enrolls the device public key with the current login (refresh token), once per login per process (`KeyDirectoryService`). Throws on failure; the next call retries. module_core's relay signer owns the device key and calls it before signing; logout deletes the enrollment.

### Classes

- `AuthenticatedHttpApiClient` — HTTP decorator that auto-injects Bearer token and retries on 401. Returns `http.Response`. Injected by authenticated API classes (e.g. `VoiceApi`).

### Types

- `AuthState` (freezed sealed class) — `unauthenticated`, `authenticating`, `authenticated`, `failed`
- `AuthProvider` enum — `github`, `google`, `email`
- `AuthSecretKey` enum — canonical typed secret identities with stable persisted spellings, consumed by auth storage and the temporary mobile importer.
- `authBaseUrl` constant — auth server base URL

## Internal Architecture

```
lib/src/
├── account_ended.dart      AuthSession.accountEnded
├── auth_config.dart        authBaseUrl, AuthProvider enum
├── auth_manager.dart       AuthManager — single owner of auth lifecycle (NOT exported)
├── client/
│   └── authenticated_http_api_client.dart
├── di/
│   ├── auth_module.dart    Interface bindings (AuthManager → 3 interfaces)
│   ├── injection.dart      configureAuthDependencies()
│   └── injection.config.dart (generated)
├── key_directory_service.dart  DeviceKeyEnrollment + BridgeIdentityKeyRegistrar (refresh-token key directory writes)
├── interfaces/
│   ├── auth_session.dart
│   ├── auth_token_provider.dart
│   ├── bridge_identity_key_registrar.dart
│   ├── device_key_enrollment.dart
│   └── oauth_flow_provider.dart
├── models/
│   └── auth_state.dart     (+ .freezed.dart)
├── platform/
│   └── oauth_device_descriptor_provider.dart
└── storage/
    ├── last_sign_in_storage.dart    (NOT exported; survives logout)
    ├── oauth_storage_service.dart   (NOT exported)
    └── token_storage_service.dart   (NOT exported)
```

## Key Design Decisions

- **Runtime single writer**: `AuthManager` owns token mutations. The isolated deprecated mobile importer only copies prior values before any runtime consumer starts.
- **Package boundary enforcement**: Internal types (`AuthManager`, storage services) are NOT exported. The `implementation_imports` lint prevents cross-package `src/` imports.
- **No relay knowledge**: Auth package knows nothing about relay, WebSocket, or room keys. Logout emits `AuthState.unauthenticated` — `ConnectionService` reacts by disconnecting.
- **Singleflight refresh**: Concurrent token refresh requests are coalesced (`_activeRefresh ??= ...`). Only one refresh HTTP call per expiry window.
- **Proactive refresh**: Tokens refreshed before expiry (30s hard threshold, 90s background soft threshold).
- **Logout deletes the device key first (exception to interface-only deps)**: `AuthManager` depends on the concrete, internal `KeyDirectoryService` and calls `deleteDeviceKeyEnrollment()` before `/auth/logout` and before clearing tokens, because the deletion needs the still-valid refresh token. Keep that order. When `/auth/logout` fails and the session stays, it calls `reopenDeviceKeyEnrollment()` so the deleted key is enrolled again. `KeyDirectoryService` owns `AuthSecretKey.enrolledDeviceKey` and deletes it itself; `clearTokens()` does not touch it.

## Conventions

- Pure Dart only — NO `package:flutter*` imports
- Uses `package:http` directly for auth HTTP calls (NOT core's `HttpApiClient`)
- `@lazySingleton` for `AuthManager` and storage classes
- Required named parameters for new/touched dependency wiring
- Double quotes for all strings

## DI Registration

`configureAuthDependencies(getIt)` registers:
- `AuthManager` (concrete, internal)
- `AuthTokenProvider` → `AuthManager`
- `OAuthFlowProvider` → `AuthManager`
- `AuthSession` → `AuthManager`
- `AuthenticatedHttpApiClient`
- `TokenStorageService` (internal)
- `OAuthStorageService` (internal)
- `LastSignInStorage` (internal)

**Prerequisite**: both shells configure `sesori_persistence` before auth DI.
Storage services consume its shared `SecureStorageRepository` using `AuthSecretKey`;
auth owns serialization and mutation fencing, never native-key caching or a
platform storage backend. The defining repository/key contracts remain in the
persistence public barrel.

## Testing

- Use `package:test`, NOT `package:flutter_test`
- Use `mocktail` for mocks
- Mock `http.Client`, `TokenStorageService`, `OAuthStorageService` in AuthManager tests
- Consumers mock the interfaces: `MockAuthTokenProvider`, `MockOAuthFlowProvider`, `MockAuthSession`
