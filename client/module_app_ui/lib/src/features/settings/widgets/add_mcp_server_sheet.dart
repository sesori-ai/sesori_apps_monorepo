import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../session_detail/widgets/transcript_motion.dart";
import "added_mcp_server_try.dart";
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

/// Adds an MCP server by its web address, with a sign-in in the browser, with a
/// key or without a sign-in.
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
  late AddedMcpServerSignIn _signIn = widget.canSignInInBrowser
      ? AddedMcpServerSignIn.browser
      : AddedMcpServerSignIn.key;

  /// What is wrong. It keeps its room, unseen, during the next try, so that
  /// nothing moves under the user's finger.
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
    } else if (_signIn == AddedMcpServerSignIn.key && _key.text.trim().isEmpty) {
      missing = (part: _Part.key, text: loc.settingsMcpServersKeyMissing);
    } else {
      missing = null;
    }
    if (missing != null) return _show(problem: missing);
    final cubit = context.read<AddMcpServerCubit>();
    final name = _name.text.trim();
    final address = _address.text.trim();
    switch (_signIn) {
      case AddedMcpServerSignIn.browser:
        unawaited(cubit.signIn(name: name, address: address));
      case AddedMcpServerSignIn.key:
        unawaited(cubit.add(name: name, address: address, key: _key.text));
      case AddedMcpServerSignIn.none || AddedMcpServerSignIn.unknown:
        unawaited(cubit.add(name: name, address: address, key: null));
    }
  }

  /// Shows [problem] below its part.
  void _show({required _Problem problem}) {
    setState(() => _problem = problem);
    unawaited(revealGrown(context: context, target: _parts[problem.part]));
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

  Widget _signInRow({
    required String id,
    required AddedMcpServerSignIn signIn,
    required String title,
    required bool enabled,
  }) {
    final prego = context.prego;
    final isSelected = _signIn == signIn;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: PregoGroupedRow(
        key: Key("add-mcp-server-$id"),
        iconDot: null,
        title: Text(title),
        trailing: Icon(
          isSelected ? TablerRegular.circle_check : TablerRegular.circle,
          color: isSelected ? prego.colors.textBrandPrimary : prego.colors.textTertiary,
        ),
        onTap: enabled
            ? () => setState(() {
                _signIn = signIn;
                _problem = null;
              })
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final withKey = _signIn == AddedMcpServerSignIn.key;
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
              onChanged: (_) => _edited(),
            ),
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
              textInputAction: withKey ? TextInputAction.next : TextInputAction.done,
              onChanged: (_) => _edited(),
            ),
          ),
          const SizedBox(height: PregoSpacing.xl),
          _part(
            part: _Part.signIn,
            isTrying: isTrying,
            child: SettingsSection(
              title: loc.settingsMcpServersSignIn,
              child: PregoGroupedRows(
                children: [
                  if (widget.canSignInInBrowser)
                    _signInRow(
                      id: "browser",
                      signIn: AddedMcpServerSignIn.browser,
                      title: loc.settingsMcpServersSignInBrowser,
                      enabled: !isTrying,
                    ),
                  _signInRow(
                    id: "with-key",
                    signIn: AddedMcpServerSignIn.key,
                    title: loc.settingsMcpServersSignInKey,
                    enabled: !isTrying,
                  ),
                  _signInRow(
                    id: "no-sign-in",
                    signIn: AddedMcpServerSignIn.none,
                    title: loc.settingsMcpServersSignInNone,
                    enabled: !isTrying,
                  ),
                ],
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
          Stack(
            children: [
              FadedInPlace(
                isShown: tryingText == null,
                child: Text(
                  switch (_signIn) {
                    AddedMcpServerSignIn.browser => loc.settingsMcpServersPrivacyBrowser,
                    AddedMcpServerSignIn.key => loc.settingsMcpServersPrivacyKey,
                    AddedMcpServerSignIn.none || AddedMcpServerSignIn.unknown => loc.settingsMcpServersPrivacyNone,
                  },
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
            label: _signIn == AddedMcpServerSignIn.browser ? loc.settingsMcpServersContinue : loc.settingsMcpServersAdd,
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
              onCancel: isTrying ? cubit.cancel : context.popModal,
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
  AddedMcpServerProblem.noSecretStore ||
  AddedMcpServerProblem.keyRefused => _Part.key,
  AddedMcpServerProblem.keyNeeded || AddedMcpServerProblem.browserSignInUnavailable => _Part.signIn,
  AddedMcpServerProblem.invalidAddress ||
  AddedMcpServerProblem.accessRefused ||
  AddedMcpServerProblem.unreachable ||
  AddedMcpServerProblem.timeout ||
  AddedMcpServerProblem.redirect ||
  AddedMcpServerProblem.notAnMcpServer ||
  AddedMcpServerProblem.serverError ||
  AddedMcpServerProblem.tooLarge ||
  AddedMcpServerProblem.compressed => _Part.address,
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
