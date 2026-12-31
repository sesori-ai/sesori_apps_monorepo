import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../session_detail/widgets/transcript_motion.dart";
import "settings_section.dart";

/// The part of the sheet a problem belongs to, which shows it below.
enum _Part() {
  address,
  name,
  signIn,
  key,
  wholeSheet,
}

typedef _Problem = ({_Part part, String text});

/// Adds an MCP server by its web address, with a key or without a sign-in.
/// What was typed stays after a failed or stopped try, and closing the sheet
/// stops one still running. Needs an [AddMcpServerCubit] above it.
class const AddMcpServerSheet({super.key}) extends StatefulWidget {
  @override
  State<AddMcpServerSheet> createState() => _AddMcpServerSheetState();
}

class _AddMcpServerSheetState() extends State<AddMcpServerSheet> {
  final TextEditingController _address = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _key = TextEditingController();
  final Map<_Part, GlobalKey> _parts = {for (final part in _Part.values) part: GlobalKey()};
  final GlobalKey _cancel = GlobalKey();
  bool _withKey = true;
  _Problem? _problem;

  @override
  void dispose() {
    _address.dispose();
    _name.dispose();
    _key.dispose();
    super.dispose();
  }

  void _add() {
    final loc = context.loc;
    final _Problem? missing;
    if (_address.text.trim().isEmpty) {
      missing = (part: _Part.address, text: loc.settingsMcpServersAddressInvalid);
    } else if (_name.text.trim().isEmpty) {
      missing = (part: _Part.name, text: loc.settingsMcpServersNameMissing);
    } else if (_withKey && _key.text.trim().isEmpty) {
      missing = (part: _Part.key, text: loc.settingsMcpServersKeyMissing);
    } else {
      missing = null;
    }
    _show(problem: missing);
    if (missing != null) return;
    context.read<AddMcpServerCubit>().add(
      name: _name.text.trim(),
      address: _address.text.trim(),
      key: _withKey ? _key.text : null,
    );
  }

  /// Shows [problem] below its part.
  void _show({required _Problem? problem}) {
    setState(() => _problem = problem);
    if (problem != null) unawaited(_reveal(target: _parts[problem.part]));
  }

  /// Scrolls [target] into sight once what appears in it has its full height.
  Future<void> _reveal({required GlobalKey? target}) async {
    final duration = context.isReducedMotion ? Duration.zero : transcriptMotionDuration;
    // The growth starts with the next frame, so it ends a little later.
    await Future<void>.delayed(duration + const Duration(milliseconds: 50));
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      final shown = target?.currentContext;
      if (shown == null || !shown.mounted) return;
      await Scrollable.ensureVisible(
        shown,
        duration: duration,
        curve: transcriptMotionCurve,
        alignmentPolicy: policy,
      );
    }
  }

  /// An edit answers the problem shown.
  void _edited() {
    if (_problem != null) setState(() => _problem = null);
  }

  void _onState({required AddMcpServerState state}) {
    switch (state) {
      case AddMcpServerEditing(failure: final failure?):
        _show(
          problem: _problemOf(loc: context.loc, failure: failure),
        );
      case AddMcpServerDone():
        final route = ModalRoute.of(context);
        // The user may have closed the sheet meanwhile; the page behind stays.
        if (route == null || !route.isActive) return;
        // Something may have opened over the sheet, which stays then.
        route.isCurrent ? context.popModal() : route.navigator?.removeRoute(route);
      case AddMcpServerTrying():
        unawaited(_reveal(target: _cancel));
      case AddMcpServerEditing():
        break;
    }
  }

  Widget _part({required _Part part, required Widget? child}) {
    final prego = context.prego;
    return Column(
      key: _parts[part],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?child,
        AnimatedBanner(
          banner: switch (_problem) {
            (part: final shown, :final text) when shown == part => Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    text,
                    key: Key("add-mcp-server-problem-${part.name}"),
                    style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                  ),
                ),
              ),
            ),
            _ => null,
          },
        ),
      ],
    );
  }

  Widget _signInRow({required bool withKey, required String title, required bool enabled}) {
    final prego = context.prego;
    final isSelected = _withKey == withKey;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: PregoGroupedRow(
        key: Key(withKey ? "add-mcp-server-with-key" : "add-mcp-server-no-sign-in"),
        iconDot: null,
        title: Text(title),
        trailing: Icon(
          isSelected ? TablerRegular.circle_check : TablerRegular.circle,
          color: isSelected ? prego.colors.textBrandPrimary : prego.colors.textTertiary,
        ),
        onTap: enabled
            ? () => setState(() {
                _withKey = withKey;
                _problem = null;
              })
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final note = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final isTrying = switch (context.watch<AddMcpServerCubit>().state) {
      AddMcpServerTrying() => true,
      AddMcpServerEditing() || AddMcpServerDone() => false,
    };
    return BlocListener<AddMcpServerCubit, AddMcpServerState>(
      listener: (_, state) => _onState(state: state),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _part(
            part: _Part.address,
            child: PregoInputField(
              key: const Key("add-mcp-server-address"),
              controller: _address,
              label: loc.settingsMcpServersAddress,
              enabled: !isTrying,
              autocorrect: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _edited(),
            ),
          ),
          const SizedBox(height: PregoSpacing.xl),
          _part(
            part: _Part.name,
            child: PregoInputField(
              key: const Key("add-mcp-server-name"),
              controller: _name,
              label: loc.settingsMcpServersName,
              enabled: !isTrying,
              autocorrect: false,
              textCapitalization: TextCapitalization.words,
              textInputAction: _withKey ? TextInputAction.next : TextInputAction.done,
              onChanged: (_) => _edited(),
            ),
          ),
          const SizedBox(height: PregoSpacing.xl),
          _part(
            part: _Part.signIn,
            child: SettingsSection(
              title: loc.settingsMcpServersSignIn,
              child: PregoGroupedRows(
                children: [
                  _signInRow(withKey: true, title: loc.settingsMcpServersSignInKey, enabled: !isTrying),
                  _signInRow(withKey: false, title: loc.settingsMcpServersSignInNone, enabled: !isTrying),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
            curve: transcriptMotionCurve,
            alignment: Alignment.topCenter,
            child: _withKey
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xl),
                    child: _part(
                      part: _Part.key,
                      child: PregoInputField(
                        key: const Key("add-mcp-server-key"),
                        controller: _key,
                        label: loc.settingsMcpServersKey,
                        enabled: !isTrying,
                        obscureText: true,
                        autocorrect: false,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => _edited(),
                        onSubmitted: (_) => _add(),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: PregoSpacing.xl),
          SettingsSection(
            title: loc.settingsMcpServersAccess,
            child: PregoGroupedRows(
              children: [
                PregoGroupedRow(
                  iconDot: null,
                  icon: TablerRegular.users,
                  title: Text(loc.settingsMcpServersAllAgents),
                ),
              ],
            ),
          ),
          const SizedBox(height: PregoSpacing.xl),
          Text(_withKey ? loc.settingsMcpServersPrivacyKey : loc.settingsMcpServersPrivacyNone, style: note),
          _part(part: _Part.wholeSheet, child: null),
          const SizedBox(height: PregoSpacing.xl),
          PregoButtonsSolid(
            key: const Key("add-mcp-server-add"),
            label: loc.settingsMcpServersAdd,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            isLoading: isTrying,
            onPressed: isTrying ? null : _add,
          ),
          Padding(
            key: _cancel,
            padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
            child: AnimatedBanner(
              banner: isTrying
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: PregoSpacing.lg,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(loc.settingsMcpServersTrying, textAlign: TextAlign.center, style: note),
                          ),
                          PregoButtonsSolid(
                            key: const Key("add-mcp-server-cancel"),
                            label: loc.settingsMcpServersCancel,
                            hierarchy: PregoButtonsSolidHierarchy.secondary,
                            size: PregoButtonsSolidSize.lg,
                            fullWidth: true,
                            onPressed: context.read<AddMcpServerCubit>().cancel,
                          ),
                        ],
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

_Problem _problemOf({required AppLocalizations loc, required AddMcpServerFailure failure}) => switch (failure) {
  AddMcpServerUnconfirmed() => (part: _Part.wholeSheet, text: loc.settingsMcpServersUnconfirmed),
  AddMcpServerRefused(:final problem, :final name) => switch (problem) {
    AddedMcpServerProblem.invalidName => (part: _Part.name, text: loc.settingsMcpServersNameMissing),
    AddedMcpServerProblem.nameTaken => (part: _Part.name, text: loc.settingsMcpServersNameTaken),
    AddedMcpServerProblem.invalidAddress => (part: _Part.address, text: loc.settingsMcpServersAddressInvalid),
    AddedMcpServerProblem.invalidKey => (part: _Part.key, text: loc.settingsMcpServersKeyInvalid),
    AddedMcpServerProblem.keyTooLong => (part: _Part.key, text: loc.settingsMcpServersKeyTooLong),
    AddedMcpServerProblem.noSecretStore => (part: _Part.key, text: loc.settingsMcpServersNoSecretStore),
    AddedMcpServerProblem.keyRefused => (part: _Part.key, text: loc.settingsMcpServersKeyNotAccepted(name)),
    AddedMcpServerProblem.keyNeeded => (part: _Part.signIn, text: loc.settingsMcpServersKeyNeeded(name)),
    AddedMcpServerProblem.accessRefused => (part: _Part.address, text: loc.settingsMcpServersAccessRefused(name)),
    AddedMcpServerProblem.unreachable => (part: _Part.address, text: loc.settingsMcpServersUnreachable),
    AddedMcpServerProblem.timeout => (part: _Part.address, text: loc.settingsMcpServersTimedOut),
    AddedMcpServerProblem.redirect => (part: _Part.address, text: loc.settingsMcpServersRedirect),
    AddedMcpServerProblem.notAnMcpServer => (part: _Part.address, text: loc.settingsMcpServersNotAServer),
    AddedMcpServerProblem.serverError => (part: _Part.address, text: loc.settingsMcpServersServerError),
    AddedMcpServerProblem.tooLarge => (part: _Part.address, text: loc.settingsMcpServersTooLarge),
    AddedMcpServerProblem.compressed => (part: _Part.address, text: loc.settingsMcpServersCompressed),
    AddedMcpServerProblem.cancelled => (part: _Part.wholeSheet, text: loc.settingsMcpServersStopped),
    // Only a sign-in in the browser answers these, which this sheet has not yet.
    AddedMcpServerProblem.browserSignInUnavailable ||
    AddedMcpServerProblem.signInAddressRefused ||
    AddedMcpServerProblem.signInDeclined ||
    AddedMcpServerProblem.signInExpired ||
    AddedMcpServerProblem.signInReturnRefused ||
    AddedMcpServerProblem.signInRefused ||
    AddedMcpServerProblem.signInTooLong ||
    AddedMcpServerProblem.serverChanged ||
    AddedMcpServerProblem.unknown => (part: _Part.wholeSheet, text: loc.settingsMcpServersNotAdded),
  },
};
