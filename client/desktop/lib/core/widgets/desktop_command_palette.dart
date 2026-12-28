import "package:flutter/foundation.dart";
import "package:flutter/services.dart" show LogicalKeyboardKey;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

/// Where the palette lists a command, under its heading. With no query, the
/// headings follow this order.
enum DesktopCommandSection() {
  commands,
  panel,
  agents,
  profiles,
}

/// One palette entry: an app-wide command, whose shortcut the cockpit binds
/// when it has one, or a place on the page to jump to.
class const DesktopCommand({
  required final DesktopCommandSection section,
  required final String label,

  /// Quiet words after the label, which the palette does not search.
  final String? detail,
  required final IconData icon,
  required final SingleActivator? shortcut,
  required final VoidCallback run,
});

/// The commands of the page under the cockpit, such as Sesori's agents,
/// profiles and panel tabs, which the palette lists after the shell's own.
/// The page provides them while it is up, and they are read as the palette
/// opens.
class DesktopPageCommands() {
  /// Who provided [_commands], so another page's leaving keeps them.
  State<StatefulWidget>? _providedBy;
  List<DesktopCommand> Function()? _commands;

  List<DesktopCommand> get current => _commands?.call() ?? const [];

  /// Who provides the current commands, so a pick made after that page left
  /// can tell its commands are stale.
  State<StatefulWidget>? get providedBy => _providedBy;

  void provide({required State<StatefulWidget> by, required List<DesktopCommand> Function() commands}) {
    _providedBy = by;
    _commands = commands;
  }

  /// Clears the commands when [by] provided them last.
  void release({required State<StatefulWidget> by}) {
    if (_providedBy != by) return;
    _providedBy = null;
    _commands = null;
  }
}

/// A cockpit shortcut: Cmd+[key] on macOS, Ctrl+[key] elsewhere, with Shift
/// held too when [shift] is set.
SingleActivator desktopShortcut({required LogicalKeyboardKey key, bool shift = false}) => SingleActivator(
  key,
  meta: defaultTargetPlatform == TargetPlatform.macOS,
  control: defaultTargetPlatform != TargetPlatform.macOS,
  shift: shift,
  includeRepeats: false,
);

/// How a [desktopShortcut] reads: "⌘N" on macOS, "Ctrl+N" elsewhere.
String desktopShortcutLabel({required SingleActivator shortcut}) {
  final key = shortcut.trigger.keyLabel;
  return defaultTargetPlatform == TargetPlatform.macOS ? "⌘$key" : "Ctrl+$key";
}

/// Opens the palette over [commands], those that stand now. A pick closes the
/// palette, then acts.
Future<void> showDesktopCommandPalette({
  required BuildContext context,
  required List<DesktopCommand> commands,
}) {
  // The dialog's route doesn't inherit the shell's providers, so the auth gate is read here.
  final authGate = context.read<AuthGateCubit>();
  // ignore: no_slop_linter/avoid_raw_modal_presenters, a desktop-only Spotlight-style command palette overlay, not a sheet or dialog
  return showDialog<void>(
    context: context,
    // Summoned by keyboard many times a day, so it is simply there, and barely dims.
    animationStyle: AnimationStyle.noAnimation,
    barrierColor: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.28 : 0.08),
    builder: (dialogContext) {
      // The dialog's own route, which the router's typed pop does not own.
      void close() => ModalRoute.of(dialogContext)?.navigator?.pop();
      void pick(VoidCallback action) {
        close();
        action();
      }

      // Signing out disposes the cockpit under this root dialog; it leaves too.
      return BlocListener<AuthGateCubit, AuthGateState>(
        bloc: authGate,
        listenWhen: (_, state) => state is AuthGateSignedOut,
        listener: (_, _) => close(),
        child: _CommandPalette(
          commands: commands,
          onClose: close,
          onPickCommand: (command) => pick(command.run),
        ),
      );
    },
  );
}

class const _CommandPalette({
  required final List<DesktopCommand> commands,
  required final VoidCallback onClose,
  required final ValueChanged<DesktopCommand> onPickCommand,
}) extends StatefulWidget {
  @override
  State<_CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState() extends State<_CommandPalette> {
  String _query = "";

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final sections = _rankedSections(commands: widget.commands, query: _query);
    return Align(
      alignment: AlignmentDirectional.topCenter,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: 96, start: PregoSpacing.lg, end: PregoSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 440),
          // The composer popovers' surface, which the search list is built for.
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PregoRadius.lg),
              boxShadow: [
                ...prego.shadows.xl,
                const BoxShadow(color: Color(0x66000000), offset: Offset(0, 16), blurRadius: 48),
              ],
            ),
            child: Material(
              key: const Key("desktop-command-palette"),
              color: prego.colors.bgSurface3,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(PregoRadius.lg),
                side: BorderSide(color: prego.colors.borderSecondary, width: 0.5),
              ),
              child: PregoPickerSearchList(
                searchHint: loc.desktopCommandPaletteHint,
                onQueryChanged: (query) => setState(() => _query = query),
                rows: [
                  for (final MapEntry(key: section, value: commands) in sections.entries) ...[
                    PregoPickerSearchHeading(
                      text: switch (section) {
                        DesktopCommandSection.commands => loc.desktopCommandPaletteCommands,
                        DesktopCommandSection.panel => loc.desktopCommandPalettePanel,
                        DesktopCommandSection.agents => loc.sesoriAgents,
                        DesktopCommandSection.profiles => loc.sesoriProfilesTitle,
                      },
                    ),
                    for (final command in commands)
                      PregoPickerSearchOption(
                        isSelected: false,
                        onPick: () => widget.onPickCommand(command),
                        child: _PaletteRow(
                          icon: command.icon,
                          title: command.label,
                          detail: command.detail,
                          trailing: switch (command.shortcut) {
                            final shortcut? => desktopShortcutLabel(shortcut: shortcut),
                            null => null,
                          },
                          query: _query,
                        ),
                      ),
                  ],
                ],
                emptyText: loc.listSearchNoMatches,
                onClose: widget.onClose,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The [commands] matching [query] by section, best match first: a label that
/// starts with the query, then one with a word starting with it, then the
/// rest, each in the order given. A section shows where its best match falls,
/// so with no query the sections keep the given order.
Map<DesktopCommandSection, List<DesktopCommand>> _rankedSections({
  required List<DesktopCommand> commands,
  required String query,
}) {
  final words = searchWords(query: query);
  final phrase = words.join(" ");
  int rankOf({required DesktopCommand command}) {
    final label = command.label.toLowerCase();
    // Every label starts with a blank query's empty phrase.
    if (label.startsWith(phrase)) return 0;
    if (label.split(RegExp(r"\s+")).any((word) => word.startsWith(words.first))) return 1;
    return 2;
  }

  final matches = matchTitles(items: commands, titleOf: (command) => command.label, query: query);
  final ranked = [for (final (index, command) in matches.indexed) (command, rankOf(command: command), index)]
    ..sort((a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$3.compareTo(b.$3));
  final sections = <DesktopCommandSection, List<DesktopCommand>>{};
  for (final (command, _, _) in ranked) {
    (sections[command.section] ??= []).add(command);
  }
  return sections;
}

class const _PaletteRow({
  required final IconData icon,
  required final String title,
  required final String? detail,
  required final String? trailing,
  required final String query,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final style = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary);
    final quiet = prego.textTheme.textXs.regular.copyWith(color: prego.colors.textSecondary);
    final matches = titleMatchRanges(title: title, query: query);
    // The title from [from] to [to], its query matches highlighted.
    TextSpan titleSpan({required int from, required int to}) {
      final spans = <TextSpan>[];
      var at = from;
      for (final range in matches) {
        final start = range.start.clamp(from, to);
        final end = range.end.clamp(from, to);
        if (start >= end) continue;
        spans
          ..add(TextSpan(text: title.substring(at, start)))
          ..add(
            TextSpan(
              text: title.substring(start, end),
              style: TextStyle(fontWeight: FontWeight.w500, color: prego.colors.textBrandSecondary),
            ),
          );
        at = end;
      }
      spans.add(TextSpan(text: title.substring(at, to)));
      return TextSpan(style: style, children: spans);
    }

    final trailing = this.trailing;
    return Row(
      children: [
        Icon(icon, size: PregoIconSize.sm, color: prego.colors.textSecondary),
        const SizedBox(width: PregoSpacing.sm),
        Expanded(
          child: Text.rich(titleSpan(from: 0, to: title.length), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (detail case final detail?)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: PregoSpacing.lg),
              child: Text(detail, style: quiet, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        if (trailing != null) ...[const SizedBox(width: PregoSpacing.sm), Text(trailing, style: quiet)],
      ],
    );
  }
}
