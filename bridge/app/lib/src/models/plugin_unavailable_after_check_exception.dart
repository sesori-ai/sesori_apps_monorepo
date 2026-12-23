import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// An operation waited for its harness's first setup check, and the harness
/// can't be used after it: the check failed, or the user turned the harness off
/// or restarted it meanwhile. The harness got nothing. Whoever asked may be gone
/// by now, so a prompt that waited must not be left to its client.
class const PluginUnavailableAfterCheckException({required super.operation, required super.message})
    extends PluginOperationException {
  this : super(statusCode: 503);
}
