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
import "added_mcp_server_try.dart";
import "settings_section.dart";

/// The part of the sheet a problem belongs to, which shows it below.
enum _Part() {
  address,
  key,
  name,
  wholeSheet,
}

typedef _Problem = ({_Part part, String text});

/// Whether the server is tried with a key, and why.
enum _KeyUse() {
  /// The server shows whether it needs a sign-in.
  none,

  /// The server left only a key, which holds for its address alone.
  asked,
  chosen,
}

/// Adds an MCP server by its web address. Tries it without a sign-in, has the
/// user sign in in the browser when the server asks for that, and asks for a key
/// when only that is left or the user chose it.
/// What was typed stays after a failed or stopped try, and closing the sheet
/// stops one still running. Needs an [AddMcpServerCubit] above it.
class const AddMcpServerSheet({
  super.key,

  /// Whether the computer can sign in to a server in the browser.
  required final bool canSignInInBrowser,
}) extends StatefulWidget {
  @override
  State<AddMcpServerSheet> createState() => _AddMcpServerSheetState();
}

class _AddMcpServerSheetState() extends State<AddMcpServerSheet> {
  final TextEditingController _address = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _key = TextEditingController();
  final Map<_Part, GlobalKey> _parts = {for (final part in _Part.values) part: GlobalKey()};
  final GlobalKey _cancel = GlobalKey();
  final GlobalKey _hosts = GlobalKey();
  _KeyUse _keyUse = _KeyUse.none;

  /// Whether the name is the user's own, not the address's host.
  bool _isNameTyped = false;

  /// Runs while a try has only just ended.
  Timer? _tryEnded;

  /// What is wrong. It keeps its room, unseen, during the next try, so that
  /// nothing moves under the user's finger.
  _Problem? _problem;

  @override
  void dispose() {
    _address.dispose();
    _name.dispose();
    _key.dispose();
    _tryEnded?.cancel();
    super.dispose();
  }

  void _add() {
    final loc = context.loc;
    final _Problem? missing;
    if (_address.text.trim().isEmpty) {
      missing = (part: _Part.address, text: loc.settingsMcpServersAddressInvalid);
    } else if (_name.text.trim().isEmpty) {
      missing = (part: _Part.name, text: loc.settingsMcpServersNameMissing);
    } else if (_keyUse != _KeyUse.none && _key.text.trim().isEmpty) {
      missing = (part: _Part.key, text: loc.settingsMcpServersKeyMissing);
    } else {
      missing = null;
    }
    if (missing != null) return _show(problem: missing);
    unawaited(
      context.read<AddMcpServerCubit>().add(
        name: _name.text.trim(),
        address: _address.text.trim(),
        key: _keyUse == _KeyUse.none ? null : _key.text,
        canSignInInBrowser: widget.canSignInInBrowser,
      ),
    );
  }

  /// Shows [problem] below its part.
  void _show({required _Problem problem}) {
    setState(() {
      _problem = problem;
      if (problem.part == _Part.key && _keyUse == _KeyUse.none) _keyUse = _KeyUse.asked;
    });
    unawaited(revealGrown(context: context, target: _parts[problem.part]));
  }

  /// An edit answers the problem shown.
  void _edited() {
    if (_problem != null) setState(() => _problem = null);
  }

  /// Another address may be another server, which gets a try of its own.
  void _addressEdited() {
    _edited();
    if (_keyUse == _KeyUse.asked) setState(() => _keyUse = _KeyUse.none);
    if (!_isNameTyped) _name.text = Uri.tryParse(_address.text.trim())?.host ?? "";
  }

  void _toggleKey() => setState(() {
    _keyUse = _keyUse == _KeyUse.none ? _KeyUse.chosen : _KeyUse.none;
    _problem = null;
  });

  /// A tap meant for a try that ends just then must not drop what was typed.
  void _close() {
    if (!(_tryEnded?.isActive ?? false)) context.popModal();
  }

  void _onState({required AddMcpServerState state}) {
    if (state is AddMcpServerEditing) {
      _tryEnded?.cancel();
      _tryEnded = Timer(const Duration(seconds: 1), () {});
    }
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
      case AddMcpServerSigningIn(phase: AddedMcpSignInElsewhere()):
        unawaited(revealGrown(context: context, target: _hosts));
      case AddMcpServerTrying() || AddMcpServerSigningIn():
        unawaited(revealGrown(context: context, target: _cancel));
      case AddMcpServerEditing():
        break;
    }
  }

  Widget _part({required _Part part, required bool isTrying, required Widget? child}) {
    return Column(
      key: _parts[part],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?child,
        AnimatedBanner(
          banner: switch (_problem) {
            (part: final shown, :final text) when shown == part => Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
              child: FadedInPlace(
                isShown: !isTrying,
                child: AddedMcpServerProblemText(textKey: Key("add-mcp-server-problem-${part.name}"), text: text),
              ),
            ),
            _ => null,
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final withKey = _keyUse != _KeyUse.none;
    final state = context.watch<AddMcpServerCubit>().state;
    final isTrying = switch (state) {
      AddMcpServerTrying() || AddMcpServerSigningIn() => true,
      AddMcpServerEditing() || AddMcpServerDone() => false,
    };
    final signIn = switch (state) {
      AddMcpServerSigningIn(:final phase) => (phase: phase),
      AddMcpServerEditing() || AddMcpServerTrying() || AddMcpServerDone() => null,
    };
    final tryingText = isTrying ? addedMcpServerTryingText(loc: loc, signIn: signIn) : null;
    final cubit = context.read<AddMcpServerCubit>();
    return BlocListener<AddMcpServerCubit, AddMcpServerState>(
      listener: (_, state) => _onState(state: state),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _part(
            part: _Part.address,
            isTrying: isTrying,
            child: PregoInputField(
              key: const Key("add-mcp-server-address"),
              controller: _address,
              label: loc.settingsMcpServersAddress,
              enabled: !isTrying,
              autocorrect: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _addressEdited(),
            ),
          ),
          const SizedBox(height: PregoSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AnimatedSwitcher(
              duration: addedMcpServerFadeDuration(context: context),
              child: PregoButtonsSolid(
                key: Key(withKey ? "add-mcp-server-no-key" : "add-mcp-server-use-key"),
                label: withKey ? loc.settingsMcpServersNoKey : loc.settingsMcpServersUseKey,
                hierarchy: PregoButtonsSolidHierarchy.link,
                size: PregoButtonsSolidSize.sm,
                onPressed: isTrying ? null : _toggleKey,
              ),
            ),
          ),
          AnimatedSize(
            duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
            curve: transcriptMotionCurve,
            alignment: Alignment.topCenter,
            child: withKey
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.xl),
                    child: _part(
                      part: _Part.key,
                      isTrying: isTrying,
                      child: PregoInputField(
                        key: const Key("add-mcp-server-key"),
                        controller: _key,
                        label: loc.settingsMcpServersKey,
                        enabled: !isTrying,
                        obscureText: true,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _edited(),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: PregoSpacing.xl),
          _part(
            part: _Part.name,
            isTrying: isTrying,
            child: PregoInputField(
              key: const Key("add-mcp-server-name"),
              controller: _name,
              label: loc.settingsMcpServersName,
              enabled: !isTrying,
              autocorrect: false,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                _isNameTyped = true;
                _edited();
              },
              onSubmitted: (_) => _add(),
            ),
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
          Stack(
            children: [
              FadedInPlace(
                isShown: tryingText == null,
                child: Text(
                  withKey ? loc.settingsMcpServersPrivacyKey : loc.settingsMcpServersPrivacyBrowser,
                  style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
                ),
              ),
              AddedMcpServerTryingLine(text: tryingText, textAlign: TextAlign.start),
            ],
          ),
          _part(part: _Part.wholeSheet, isTrying: isTrying, child: null),
          const SizedBox(height: PregoSpacing.xl),
          AddedMcpSignInHostsBanner(key: _hosts, signIn: signIn),
          AddedMcpServerStartButton(
            key: const Key("add-mcp-server-add"),
            label: loc.settingsMcpServersContinue,
            isRunning: isTrying,
            signIn: signIn,
            onStart: _add,
            onOpenPage: cubit.openPage,
          ),
          const SizedBox(height: PregoSpacing.xl),
          Padding(
            key: _cancel,
            padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
            child: AddedMcpServerCancelButton(
              key: const Key("add-mcp-server-cancel"),
              onCancel: isTrying ? cubit.cancel : _close,
            ),
          ),
        ],
      ),
    );
  }
}

_Problem _problemOf({required AppLocalizations loc, required AddMcpServerFailure failure}) => switch (failure) {
  AddMcpServerUnconfirmed() => (part: _Part.wholeSheet, text: loc.settingsMcpServersUnconfirmed),
  AddMcpServerRefused(:final problem, :final name) => (
    part: _partOf(problem: problem),
    text: addedMcpServerProblemText(loc: loc, problem: problem, name: name),
  ),
  AddMcpServerSignInFailed(:final failure, :final name) => (
    part: switch (failure) {
      AddedMcpSignInRefused(:final problem) => _partOf(problem: problem),
      AddedMcpSignInUnconfirmed() || AddedMcpSignInBrowserBusy() || AddedMcpSignInPageNotOpened() => _Part.wholeSheet,
    },
    text: addedMcpSignInFailureText(
      loc: loc,
      failure: failure,
      name: name,
      unconfirmed: loc.settingsMcpServersUnconfirmed,
    ),
  ),
};

_Part _partOf({required AddedMcpServerProblem problem}) => switch (problem) {
  AddedMcpServerProblem.invalidName || AddedMcpServerProblem.nameTaken => _Part.name,
  AddedMcpServerProblem.invalidKey ||
  AddedMcpServerProblem.keyTooLong ||
  AddedMcpServerProblem.keyRefused ||
  AddedMcpServerProblem.keyNeeded ||
  AddedMcpServerProblem.accessRefused ||
  AddedMcpServerProblem.browserSignInUnavailable => _Part.key,
  AddedMcpServerProblem.invalidAddress ||
  AddedMcpServerProblem.unreachable ||
  AddedMcpServerProblem.timeout ||
  AddedMcpServerProblem.redirect ||
  AddedMcpServerProblem.notAnMcpServer ||
  AddedMcpServerProblem.serverError ||
  AddedMcpServerProblem.tooLarge ||
  AddedMcpServerProblem.compressed => _Part.address,
  AddedMcpServerProblem.noSecretStore ||
  AddedMcpServerProblem.signInAddressRefused ||
  AddedMcpServerProblem.signInDeclined ||
  AddedMcpServerProblem.signInExpired ||
  AddedMcpServerProblem.signInReturnRefused ||
  AddedMcpServerProblem.signInRefused ||
  AddedMcpServerProblem.signInTooLong ||
  AddedMcpServerProblem.serverChanged ||
  AddedMcpServerProblem.setupClosed ||
  AddedMcpServerProblem.cancelled ||
  AddedMcpServerProblem.unknown => _Part.wholeSheet,
};
