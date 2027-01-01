import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";

/// The search field above a list. It reports every edit; the list owns the
/// query and narrows what it has already loaded.
class const ListSearchField({
  super.key,

  /// The list's current query. The field starts from it, so a field that
  /// remounts (after a reconnect, say) still shows the filter in force.
  required final String query,
  required final String hintText,

  /// Whether the field takes the keyboard focus when it first shows, and again
  /// once it is cleared. False on the phone, where that opens the keyboard.
  required final bool autofocus,
  required final EdgeInsetsGeometry padding,
  required final ValueChanged<String> onChanged,
}) extends StatefulWidget {
  @override
  State<ListSearchField> createState() => _ListSearchFieldState();
}

class _ListSearchFieldState() extends State<ListSearchField> {
  late final _controller = TextEditingController(text: widget.query);
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    // The search icon's own room, which already sets the field's least height.
    final iconExtent = Theme.of(
      context,
    ).visualDensity.effectiveConstraints(const BoxConstraints(minHeight: kMinInteractiveDimension)).minHeight;
    return Padding(
      padding: widget.padding,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        onChanged: widget.onChanged,
        // Hands the focus to the enclosing scope, so the keys the screen
        // around the field handles keep reaching it.
        onTapOutside: (_) => _focusNode.unfocus(),
        decoration: InputDecoration(
          hintText: widget.hintText,
          prefixIcon: const Icon(TablerRegular.search, size: PregoIconSize.md),
          // Capped, so the field never grows as the button comes.
          suffixIconConstraints: BoxConstraints(maxHeight: iconExtent),
          suffixIcon: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _controller.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: context.loc.listSearchClear,
                    icon: const Icon(TablerRegular.x, size: PregoIconSize.md),
                    onPressed: () {
                      _controller.clear();
                      widget.onChanged("");
                      if (widget.autofocus) _focusNode.requestFocus();
                    },
                  ),
          ),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(PregoRadius.x4l),
            borderSide: BorderSide.none,
          ),
          filled: true,
          // A tint over whatever surface holds the field, so it reads on the
          // near-white panels and the greyer pages alike. It is the
          // hover's tint, so a hover adds nothing.
          fillColor: prego.colors.bgGrayHover,
          hoverColor: Colors.transparent,
        ),
      ),
    );
  }
}
