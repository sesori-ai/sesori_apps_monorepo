import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginSesoriPromptReach;

/// A harness accepted a prompt.
///
/// For a Sesori prompt, [reachesAgent] is the harness's answer on whether its
/// agent reads it (`BridgePluginApi.sesoriPromptReachesAgent`). It is taken
/// as soon as the harness accepts, because a harness that fails fast settles
/// the answer, and forgets it, before the bridge has finished recording the
/// send. Null when the harness gives no answer, or for anyone else's prompt.
final class const PromptAcceptance({required final Future<PluginSesoriPromptReach>? reachesAgent});
