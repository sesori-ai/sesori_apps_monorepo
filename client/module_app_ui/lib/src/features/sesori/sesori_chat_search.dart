import "package:material_ui/material_ui.dart";

/// Opens the search over Sesori's chat, growing it from [origin], in global
/// coordinates.
typedef SesoriChatSearchOpener = void Function({required Offset origin});

/// Joins Sesori's chat to the header above it, whose button or menu opens the
/// chat's search. The chat offers it while it is loaded and its search is
/// closed, so the header never shows a way in that does nothing.
class const SesoriChatSearchHost({super.key, required final Widget child}) extends StatefulWidget {
  /// What the chat under the nearest host offers; null where there is no host.
  static ValueNotifier<SesoriChatSearchOpener?>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Scope>()?.opener;

  @override
  State<SesoriChatSearchHost> createState() => _SesoriChatSearchHostState();
}

class _SesoriChatSearchHostState() extends State<SesoriChatSearchHost> {
  final _opener = ValueNotifier<SesoriChatSearchOpener?>(null);

  @override
  void dispose() {
    // A chat that goes with its host withdraws its offer a frame later, and
    // then finds nothing left to withdraw.
    _opener
      ..value = null
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Scope(opener: _opener, child: widget.child);
}

class const _Scope({
  required final ValueNotifier<SesoriChatSearchOpener?> opener,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_Scope oldWidget) => false;
}

/// The middle of [context]'s box, in global coordinates, where a search opened
/// from it grows from.
Offset sesoriChatSearchOriginOf({required BuildContext context}) => switch (context.findRenderObject()) {
  final RenderBox box => box.localToGlobal(box.size.center(Offset.zero)),
  _ => Offset.zero,
};
