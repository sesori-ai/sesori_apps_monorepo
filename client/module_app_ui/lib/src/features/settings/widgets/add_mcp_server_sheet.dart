import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../../widgets/secret_input.dart";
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

typedef _Problem = ({_Part part, String text, bool isError});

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
  final SecretInputController _key = SecretInputController();
  final Map<_Part, GlobalKey> _parts = {for (final part in _Part.values) part: GlobalKey()};
  final GlobalKey _cancel = GlobalKey();
  final GlobalKey _hosts = GlobalKey();
  _KeyUse _keyUse = _KeyUse.none;

  /// Whether the name is the user's own, not the address's host.
  bool _isNameTyped = false;

  /// The server the key was typed for: null without a key, or while there was no
  /// address yet, whose first one it then belongs to.
  String? _keyServer;
  final FocusNode _addressFocus = FocusNode();
  final FocusNode _keyFocus = FocusNode();
  final FocusNode _nameFocus = FocusNode();

  /// Whether the press on Cancel began while a try ran.
  bool _pressMeansTry = false;
  _Problem? _problem;

  /// Why the server's answer opened the key field, above it. It stays while the
  /// user answers it, so that nothing moves.
  String? _keyReason;

  @override
  void initState() {
    super.initState();
    _addressFocus.addListener(() {
      if (!_addressFocus.hasFocus) _bindKey();
    });
  }

  @override
  void dispose() {
    _addressFocus.dispose();
    _keyFocus.dispose();
    _nameFocus.dispose();
    _address.dispose();
    _name.dispose();
    _key.dispose();
    super.dispose();
  }

  void _add() {
    final loc = context.loc;
    final _Problem? missing;
    if (_address.text.trim().isEmpty) {
      missing = (part: _Part.address, text: loc.settingsMcpServersAddressInvalid, isError: true);
    } else if (_name.text.trim().isEmpty) {
      missing = (part: _Part.name, text: loc.settingsMcpServersNameMissing, isError: true);
    } else if (_keyUse != _KeyUse.none && _key.text.trim().isEmpty) {
      missing = (part: _Part.key, text: loc.settingsMcpServersKeyMissing, isError: true);
    } else {
      missing = null;
    }
    if (missing != null) return _show(problem: missing);
    _bindKey();
    setState(() => _problem = null);
    unawaited(
      context.read<AddMcpServerCubit>().add(
        name: _name.text.trim(),
        address: _address.text.trim(),
        key: _keyUse == _KeyUse.none ? null : _key.text,
        canSignInInBrowser: widget.canSignInInBrowser,
      ),
    );
  }

  /// Shows [problem] below its part, or as the reason for the key field.
  void _show({required _Problem problem}) {
    setState(() {
      _problem = problem.isError ? problem : null;
      if (!problem.isError) _keyReason = problem.text;
      if (problem.part == _Part.key && _keyUse == _KeyUse.none) _keyUse = _KeyUse.asked;
    });
    unawaited(revealGrown(context: context, target: _parts[problem.part], showsEnd: problem.isError));
  }

  /// An edit answers the problem shown.
  void _edited() {
    if (_problem != null) setState(() => _problem = null);
  }

  /// The scheme, host and port of the address, or what stands there instead.
  String? get _server {
    final address = _address.text.trim();
    return switch (Uri.tryParse(address)) {
      final uri? when uri.isScheme("https") || uri.isScheme("http") => uri.host.isEmpty ? address : uri.origin,
      _ => address.isEmpty ? null : address,
    };
  }

  /// A key typed before the address belongs to the first one entered after it.
  void _bindKey() => _keyServer ??= _key.text.isEmpty ? null : _server;

  void _keyEdited() {
    _edited();
    _keyServer = _key.text.isEmpty ? null : _server;
  }

  /// Another address may be another server, which gets a try of its own and
  /// never the key of the one before.
  void _addressEdited() {
    _edited();
    if (_keyServer != null && _keyServer != _server) {
      _key.clear();
      _keyServer = null;
    }
    if (_keyUse == _KeyUse.asked) {
      setState(() {
        _keyUse = _KeyUse.none;
        _keyReason = null;
      });
    }
    if (!_isNameTyped) _name.text = Uri.tryParse(_address.text.trim())?.host ?? "";
  }

  /// Ends a try or sign-in still running, which was for the other way in.
  void _toggleKey() {
    context.read<AddMcpServerCubit>().cancel();
    setState(() {
      _keyUse = _keyUse == _KeyUse.none ? _KeyUse.chosen : _KeyUse.none;
      _problem = null;
      _keyReason = null;
    });
  }

  void _cancelTapped({required bool isTrying}) {
    final meantTry = _pressMeansTry;
    _pressMeansTry = false;
    if (isTrying) {
      context.read<AddMcpServerCubit>().cancel();
    } else if (!meantTry) {
      // Otherwise the try ended below the finger, and closing would drop what
      // was typed.
      context.popModal();
    }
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
        unawaited(revealGrown(context: context, target: _hosts, showsEnd: false));
      case AddMcpServerTrying() || AddMcpServerSigningIn():
        unawaited(revealGrown(context: context, target: _cancel, showsEnd: false));
      case AddMcpServerEditing():
        break;
    }
  }

  Widget _part({required _Part part, required Widget? child}) {
    return Column(
      key: _parts[part],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?child,
        AnimatedBanner(
          banner: switch (_problem) {
            (part: final shown, :final text, isError: _) when shown == part => Padding(
              padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
              child: AddedMcpServerProblemText(
                textKey: Key("add-mcp-server-problem-${part.name}"),
                text: text,
                isError: true,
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
    final cubit = context.read<AddMcpServerCubit>();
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
              focusNode: _addressFocus,
              label: loc.settingsMcpServersAddress,
              enabled: !isTrying,
              autocorrect: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _addressEdited(),
              // The quiet button in between would close the keyboard.
              onSubmitted: (_) => (withKey ? _keyFocus : _nameFocus).requestFocus(),
            ),
          ),
          AddedMcpServerKeyToggle(isWithKey: withKey, onTap: _toggleKey),
          AnimatedSize(
            duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
            curve: transcriptMotionCurve,
            alignment: Alignment.topCenter,
            child: withKey
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
                    child: _part(
                      part: _Part.key,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedBanner(
                            banner: switch (_keyReason) {
                              final reason? => Padding(
                                padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
                                child: AddedMcpServerProblemText(
                                  textKey: const Key("add-mcp-server-key-reason"),
                                  text: reason,
                                  isError: false,
                                ),
                              ),
                              null => null,
                            },
                          ),
                          AddedMcpServerKeyField(
                            inputKey: const Key("add-mcp-server-key"),
                            controller: _key,
                            focusNode: _keyFocus,
                            label: loc.settingsMcpServersKey,
                            enabled: !isTrying,
                            onChanged: _keyEdited,
                            textInputAction: TextInputAction.next,
                            // The eye in between would close the keyboard.
                            onSubmitted: _nameFocus.requestFocus,
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: PregoSpacing.xl),
          _part(
            part: _Part.name,
            child: PregoInputField(
              key: const Key("add-mcp-server-name"),
              controller: _name,
              focusNode: _nameFocus,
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
          Text(
            withKey
                ? loc.settingsMcpServersPrivacyKey
                : secretStorageText(
                    context: context,
                    safe: loc.settingsMcpServersPrivacyBrowser,
                    plain: loc.settingsMcpServersPrivacyBrowserOnComputer,
                  ),
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
          _part(part: _Part.wholeSheet, child: null),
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
          Padding(
            key: _cancel,
            padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AddedMcpServerTryingBanner(
                  text: isTrying ? addedMcpServerTryingText(loc: loc, signIn: signIn) : null,
                ),
                const SizedBox(height: PregoSpacing.lg),
                Listener(
                  onPointerDown: (_) => _pressMeansTry = isTrying,
                  child: AddedMcpServerCancelButton(
                    key: const Key("add-mcp-server-cancel"),
                    onCancel: () => _cancelTapped(isTrying: isTrying),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

_Problem _problemOf({required AppLocalizations loc, required AddMcpServerFailure failure}) => switch (failure) {
  AddMcpServerUnconfirmed() => (part: _Part.wholeSheet, text: loc.settingsMcpServersUnconfirmed, isError: true),
  AddMcpServerRefused(:final problem, :final name) => (
    part: _partOf(problem: problem),
    text: addedMcpServerProblemText(loc: loc, problem: problem, name: name),
    isError: problem != AddedMcpServerProblem.keyNeeded,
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
    isError: switch (failure) {
      AddedMcpSignInRefused(:final problem) => problem != AddedMcpServerProblem.browserSignInUnavailable,
      AddedMcpSignInUnconfirmed() || AddedMcpSignInBrowserBusy() || AddedMcpSignInPageNotOpened() => true,
    },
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
