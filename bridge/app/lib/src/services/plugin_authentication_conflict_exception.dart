import "package:sesori_shared/sesori_shared.dart";

/// Thrown when a harness sign-in can't start or an account can't be
/// forgotten right now; [conflict] says why.
class const PluginAuthenticationConflictException({required final PluginAuthenticationConflict conflict})
    implements Exception;
