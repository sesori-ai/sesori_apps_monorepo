import "package:injectable/injectable.dart";

import "../auth_manager.dart";
import "../interfaces/auth_session.dart";
import "../interfaces/auth_token_provider.dart";
import "../interfaces/bridge_identity_key_registrar.dart";
import "../interfaces/device_key_enrollment.dart";
import "../interfaces/oauth_flow_provider.dart";
import "../key_directory_service.dart";

/// Registers [AuthManager] under its three interface types, and
/// [KeyDirectoryService] under its two, so consumers can inject whichever
/// interface they need while sharing the same singletons.
@module
abstract class AuthModule() {
  @lazySingleton
  AuthTokenProvider authTokenProvider(AuthManager m) => m;

  @lazySingleton
  OAuthFlowProvider oAuthFlowProvider(AuthManager m) => m;

  @lazySingleton
  AuthSession authSession(AuthManager m) => m;

  @lazySingleton
  DeviceKeyEnrollment deviceKeyEnrollment(KeyDirectoryService s) => s;

  @lazySingleton
  BridgeIdentityKeyRegistrar bridgeIdentityKeyRegistrar(KeyDirectoryService s) => s;
}
