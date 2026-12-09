import "package:material_ui/material_ui.dart";

/// Opens an agent's page from Sesori's chat, given by the shell that shows the
/// chat. A chat without it, such as an ordinary session's, opens Sesori's talk
/// with its agents in place instead.
class const SesoriAgentLinks({
  super.key,

  /// Opens agent [agentId]'s page on its Messages tab; [agentName] titles it
  /// while it loads.
  required final void Function({required String agentId, required String agentName}) openAgentMessages,
  required super.child,
}) extends InheritedWidget {
  static SesoriAgentLinks? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<SesoriAgentLinks>();

  @override
  bool updateShouldNotify(SesoriAgentLinks oldWidget) => false;
}
