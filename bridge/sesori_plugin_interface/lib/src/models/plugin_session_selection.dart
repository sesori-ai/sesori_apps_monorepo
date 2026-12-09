import "plugin_agent.dart";

/// The agent and model a backend has selected for one session. A user can
/// change them in the harness's own UI, outside Sesori.
///
/// [agent] is the display name the plugin reports agents with. Either is null
/// when the backend has not recorded one for the session.
final class const PluginSessionSelection({required final String? agent, required final PluginAgentModel? model});
