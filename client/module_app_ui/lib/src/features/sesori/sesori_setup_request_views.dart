part of "sesori_inbox_views.dart";

/// Makes the cubit that answers the setup request To-do `todoId`.
typedef McpServerSetupCubitFactory = McpServerSetupCubit Function({required String todoId});

/// A setup request this app can show in full and answer.
typedef _SetupRequest = ({
  String serverName,
  String address,
  AddedMcpServerSignIn signIn,

  /// The address the server has now, and how it signs in there;
  /// null for a new server.
  ({String address, AddedMcpServerSignIn signIn})? replaced,

  /// Null for all agents; empty when no one may use the server at the moment.
  List<String>? agentNames,
  String? purpose,
  String why,
});

/// What [approval] asks for, or null when it is no setup request or has a
/// part this app doesn't know, which it then can't answer.
_SetupRequest? _setupRequest({required SesoriInboxApproval approval}) {
  if (approval is! SesoriApprovalMcpServerSetup) return null;
  final SesoriApprovalMcpServerSetup(:serverName, :connection, :replaces, :access, :purpose, :why) = approval;
  final web = _webConnection(connection: connection);
  final replaced = replaces == null ? null : _webConnection(connection: replaces.connection);
  if (web == null || (replaces != null && replaced == null)) return null;
  final List<String>? agentNames;
  switch (access) {
    case McpServerSetupAllAgents():
      agentNames = null;
    case McpServerSetupChosenAgents(:final agents):
      agentNames = [for (final agent in agents) agent.name];
    case McpServerSetupAccessUnknown():
      return null;
  }
  return (
    serverName: serverName,
    address: web.address,
    signIn: web.signIn,
    replaced: replaced,
    agentNames: agentNames,
    purpose: purpose,
    why: why,
  );
}

({String address, AddedMcpServerSignIn signIn})? _webConnection({required McpServerSetupConnection connection}) =>
    switch (connection) {
      McpServerSetupWeb(signIn: AddedMcpServerSignIn.unknown) || McpServerSetupConnectionUnknown() => null,
      McpServerSetupWeb(:final address, :final signIn) => (address: address, signIn: signIn),
    };

/// The host of [address], with its port when it names one.
String _hostOf({required String address}) => switch (Uri.tryParse(address)) {
  Uri(:final host, :final hasPort, :final port) when host.isNotEmpty => hasPort ? "$host:$port" : host,
  _ => address,
};

/// What a setup request's row says below its title; null when [todo] is none
/// this app can answer.
String? _setupSummary({required SesoriInboxTodo todo, required AppLocalizations loc}) {
  final request = switch (todo.kind) {
    final SesoriInboxApproval approval => _setupRequest(approval: approval),
    SesoriInboxIssueReport() ||
    SesoriInboxTodoOrdinary() ||
    SesoriInboxTodoMcpSignIn() ||
    SesoriInboxTodoNotification() => null,
  };
  if (request == null) return null;
  final agentNames = request.agentNames;
  return [
    _hostOf(address: request.address),
    if (agentNames == null)
      loc.sesoriSetupForAll
    else if (agentNames.isNotEmpty)
      loc.sesoriSetupFor(agentNames.join(", ")),
    if (request.signIn == AddedMcpServerSignIn.key) loc.sesoriSetupNeedsKey,
  ].join(" · ");
}

/// A setup request in full: why Sesori asks, what would be added or changed,
/// then the fields and buttons that answer it while it is open, or how it
/// ended. Closes its own route once the user's answer counts. Needs a
/// [McpServerSetupCubit] above it.
class const _SetupDetail({
  required final SesoriInboxTodo todo,
  required final _SetupRequest request,
  required final _Blocked? blocked,

  /// As [SesoriTodoDetail.knownClosed].
  required final bool knownClosed,
}) extends StatelessWidget {
  void _onState({required BuildContext context, required McpServerSetupState state}) {
    switch (state) {
      case McpServerSetupDone():
        unawaited(context.read<InboxCubit>().refresh());
        final route = ModalRoute.of(context);
        if (route != null && route.isCurrent) {
          context.popModal();
        } else {
          _closeRoute(route: route);
        }
      // The lists bring how it ended, which then shows here.
      case McpServerSetupClosed():
        unawaited(context.read<InboxCubit>().refresh());
      case McpServerSetupEditing() || McpServerSetupTrying() || McpServerSetupSigningIn() || McpServerSetupDeclining():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final outcome = _todoOutcome(todo: todo, loc: loc);
    final agentNames = request.agentNames;
    final replaced = request.replaced;
    final purpose = request.purpose;
    final closedText = switch (outcome) {
      (:final tag, :final detail) => (
        key: "sesori-todo-outcome",
        text: [tag, ?detail].join(" · "),
        style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
      ),
      null when blocked == _Blocked.gone => (key: "sesori-todo-gone", text: loc.sesoriTodoGone, style: secondaryStyle),
      null => (key: "sesori-todo-known-closed", text: loc.sesoriTodoKnownClosed, style: secondaryStyle),
    };
    final isOpen = outcome == null && blocked != _Blocked.gone && !knownClosed && todo.state is SesoriInboxTodoOpen;
    return BlocConsumer<McpServerSetupCubit, McpServerSetupState>(
      listener: (context, state) => _onState(context: context, state: state),
      builder: (context, state) {
        final showsForm = switch (state) {
          McpServerSetupEditing() => isOpen,
          // The answer on its way decides what comes next.
          McpServerSetupTrying() ||
          McpServerSetupSigningIn() ||
          McpServerSetupDeclining() ||
          McpServerSetupDone() => true,
          McpServerSetupClosed() => false,
        };
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, PregoSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PregoSpacing.xl,
            children: [
              PregoReadableSelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: PregoSpacing.xl,
                  children: [
                    Text(loc.sesoriSetupWhy(request.why), style: secondaryStyle),
                    _SetupFacts(
                      facts: [
                        if (replaced == null)
                          (loc.settingsMcpServersAddress, request.address)
                        else ...[
                          (loc.sesoriSetupOldAddress, replaced.address),
                          (loc.sesoriSetupNewAddress, request.address),
                        ],
                        if (purpose != null) (loc.sesoriSetupPurpose, purpose),
                        if (agentNames == null)
                          (loc.settingsMcpServersAccess, loc.settingsMcpServersAllAgents)
                        else if (agentNames.isNotEmpty)
                          (loc.settingsMcpServersAccess, agentNames.join(", ")),
                        (loc.sesoriSetupTools, loc.sesoriSetupToolsRun),
                      ],
                    ),
                  ],
                ),
              ),
              PregoAnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
                  layoutBuilder: (current, previous) =>
                      Stack(alignment: AlignmentDirectional.topStart, children: [...previous, ?current]),
                  child: showsForm
                      ? _SetupForm(key: const ValueKey("form"), request: request, blocked: blocked)
                      : SizedBox(
                          key: ValueKey(closedText.text),
                          width: double.infinity,
                          child: Semantics(
                            liveRegion: true,
                            child: Text(closedText.text, key: Key(closedText.key), style: closedText.style),
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// What a setup request adds or changes: each value under its label, in a box.
class const _SetupFacts({required final List<(String, String)> facts}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSurface3,
        borderRadius: BorderRadius.circular(PregoRadius.x2l),
        border: Border.all(color: prego.colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: PregoSpacing.lg,
          children: [
            for (final (label, value) in facts)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary)),
                  Text(value, style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The key, when the server needs one, the note, and Allow or Decline.
///
/// The key lives only in this form's text field: hidden, never a draft, handed
/// to the [McpServerSetupCubit] on Allow and gone with the form, which goes
/// when the page closes or the request is no longer open.
class const _SetupForm({super.key, required final _SetupRequest request, required final _Blocked? blocked})
    extends StatefulWidget {
  @override
  State<_SetupForm> createState() => _SetupFormState();
}

class _SetupFormState() extends State<_SetupForm> {
  final GlobalKey<FormState> _formKey = GlobalKey();
  final TextEditingController _key = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final GlobalKey _problemPart = GlobalKey();
  final GlobalKey _notePart = GlobalKey();
  final GlobalKey _hostsPart = GlobalKey();

  /// Why the last answer didn't go through. It keeps its room, unseen, while
  /// the next one is on its way, so that nothing moves under the user's finger.
  String? _problem;

  @override
  void dispose() {
    _key.dispose();
    _note.dispose();
    super.dispose();
  }

  /// The checked note, null inside when there is none; or null when it is too
  /// long: the field says why.
  ({String? text})? _checkedNote() {
    if (!(_formKey.currentState?.validate() ?? false)) return null;
    return (text: _nonBlank(text: _note.text));
  }

  void _allow() {
    final signIn = widget.request.signIn;
    if (signIn == AddedMcpServerSignIn.key && _key.text.trim().isEmpty) {
      return _show(problem: context.loc.settingsMcpServersKeyMissing, asksForNote: false);
    }
    final note = _checkedNote();
    if (note == null) return;
    final cubit = context.read<McpServerSetupCubit>();
    unawaited(switch (signIn) {
      AddedMcpServerSignIn.browser => cubit.signIn(note: note.text),
      AddedMcpServerSignIn.key => cubit.allow(note: note.text, key: _key.text),
      AddedMcpServerSignIn.none || AddedMcpServerSignIn.unknown => cubit.allow(note: note.text, key: null),
    });
  }

  void _decline() {
    final note = _checkedNote();
    if (note == null) return;
    unawaited(context.read<McpServerSetupCubit>().decline(note: note.text));
  }

  void _show({required String problem, required bool asksForNote}) {
    setState(() => _problem = problem);
    unawaited(revealGrown(context: context, target: asksForNote ? _notePart : _problemPart));
  }

  /// The only way on is to decline, with a note right below the problem.
  static bool _cantSignIn({required McpServerSetupState state}) => switch (state) {
    McpServerSetupEditing(
      failure: McpServerSetupSignInFailed(
        failure: AddedMcpSignInRefused(problem: AddedMcpServerProblem.browserSignInUnavailable),
      ),
    ) =>
      true,
    McpServerSetupEditing() ||
    McpServerSetupTrying() ||
    McpServerSetupSigningIn() ||
    McpServerSetupDeclining() ||
    McpServerSetupDone() ||
    McpServerSetupClosed() => false,
  };

  void _onState({required McpServerSetupState state}) {
    switch (state) {
      case McpServerSetupEditing(failure: final failure?):
        _show(
          problem: _setupProblemText(loc: context.loc, request: widget.request, failure: failure),
          asksForNote: _cantSignIn(state: state),
        );
      case McpServerSetupSigningIn(phase: AddedMcpSignInElsewhere()):
        unawaited(revealGrown(context: context, target: _hostsPart));
      case McpServerSetupEditing() ||
          McpServerSetupTrying() ||
          McpServerSetupSigningIn() ||
          McpServerSetupDeclining() ||
          McpServerSetupDone() ||
          McpServerSetupClosed():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final secondaryStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final request = widget.request;
    final blocked = widget.blocked;
    final state = context.watch<McpServerSetupCubit>().state;
    final isTrying = state is McpServerSetupTrying || state is McpServerSetupSigningIn;
    final needsKey = request.signIn == AddedMcpServerSignIn.key;
    final cubit = context.read<McpServerSetupCubit>();
    final signIn = state is McpServerSetupSigningIn ? (phase: state.phase) : null;
    final trying = isTrying ? addedMcpServerTryingText(loc: loc, signIn: signIn) : null;
    final isEditing = state is McpServerSetupEditing;
    return BlocListener<McpServerSetupCubit, McpServerSetupState>(
      listener: (_, state) => _onState(state: state),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              key: _problemPart,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (needsKey) ...[
                  if (request.replaced?.signIn == AddedMcpServerSignIn.key)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.lg),
                      child: Text(loc.sesoriSetupKeyAgain, style: secondaryStyle),
                    ),
                  PregoInputField(
                    key: const Key("sesori-setup-key"),
                    controller: _key,
                    label: loc.sesoriSetupKey(request.serverName),
                    enabled: isEditing,
                    obscureText: true,
                    autocorrect: false,
                    textInputAction: TextInputAction.done,
                    // An edit answers the problem shown.
                    onChanged: (_) {
                      if (_problem != null) setState(() => _problem = null);
                    },
                  ),
                ],
                AnimatedBanner(
                  banner: switch (_problem) {
                    final problem? => Padding(
                      padding: EdgeInsetsDirectional.only(
                        top: needsKey ? PregoSpacing.xl : 0,
                        bottom: needsKey ? 0 : PregoSpacing.xl,
                      ),
                      child: _FadedInPlace(
                        isShown: isEditing,
                        child: AddedMcpServerProblemText(textKey: const Key("sesori-setup-problem"), text: problem),
                      ),
                    ),
                    null => null,
                  },
                ),
              ],
            ),
            if (needsKey) ...[
              const SizedBox(height: PregoSpacing.xl),
              Stack(
                children: [
                  _FadedInPlace(
                    isShown: !isTrying,
                    child: Text(loc.sesoriSetupKeyPrivacy, style: secondaryStyle),
                  ),
                  _TryingLine(isTrying: isTrying, textAlign: TextAlign.start),
                ],
              ),
              const SizedBox(height: PregoSpacing.xl),
            ] else if (request.signIn == AddedMcpServerSignIn.browser && !_cantSignIn(state: state)) ...[
              AddedMcpServerTryLine(idle: loc.sesoriSetupBrowserNext(request.serverName), running: trying),
              const SizedBox(height: PregoSpacing.xl),
            ],
            KeyedSubtree(
              key: _notePart,
              child: PregoInputField(
                key: const Key("sesori-setup-note"),
                controller: _note,
                label: loc.sesoriSetupNote,
                enabled: isEditing,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) => switch ((value ?? "").trim()) {
                  // The bridge refuses longer, so retrying could never succeed.
                  final text when text.length > _maxNoteLength => loc.sesoriTodoTextTooLong,
                  _ => null,
                },
              ),
            ),
            const SizedBox(height: PregoSpacing.xl),
            AddedMcpSignInHostsBanner(key: _hostsPart, signIn: signIn),
            AddedMcpServerStartButton(
              key: const Key("sesori-setup-allow"),
              label: request.signIn == AddedMcpServerSignIn.browser
                  ? loc.sesoriSetupAllowSignIn
                  : request.replaced == null
                  ? loc.sesoriSetupAllow
                  : loc.sesoriSetupAllowChange,
              isRunning: isTrying,
              signIn: signIn,
              onStart: isEditing && blocked == null ? _allow : null,
              onOpenPage: cubit.openPage,
            ),
            const SizedBox(height: PregoSpacing.xl),
            AnimatedSwitcher(
              duration: _fadeDuration(context: context),
              // A tap that comes as the buttons change still reaches the one it was meant for.
              transitionBuilder: (child, animation) => AnimatedBuilder(
                animation: animation,
                builder: (_, child) =>
                    IgnorePointer(ignoring: animation.status == AnimationStatus.forward, child: child),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: isTrying
                  ? PregoButtonsSolid(
                      key: const Key("sesori-setup-cancel"),
                      label: loc.settingsMcpServersCancel,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.lg,
                      fullWidth: true,
                      labelWraps: true,
                      labelColor: prego.colors.textPrimary,
                      onPressed: cubit.cancel,
                    )
                  : PregoButtonsSolid(
                      key: const Key("sesori-setup-decline"),
                      label: loc.sesoriSetupDecline,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.lg,
                      fullWidth: true,
                      labelWraps: true,
                      labelColor: prego.colors.textPrimary,
                      isLoading: state is McpServerSetupDeclining,
                      onPressed: isEditing && blocked == null ? _decline : null,
                    ),
            ),
            // Without a sign-in there is no line to take the place of.
            if (!needsKey && request.signIn != AddedMcpServerSignIn.browser) ...[
              const SizedBox(height: PregoSpacing.lg),
              _TryingLine(isTrying: isTrying, textAlign: TextAlign.center),
            ],
            _TodoSendFeedback(send: null, blocked: blocked),
          ],
        ),
      ),
    );
  }
}

/// Why the user's answer to [request] did not go through, in their words.
String _setupProblemText({
  required AppLocalizations loc,
  required _SetupRequest request,
  required McpServerSetupFailure failure,
}) {
  final isChange = request.replaced != null;
  final name = request.serverName;
  switch (failure) {
    case McpServerSetupSignInFailed(failure: AddedMcpSignInUnconfirmed()):
      return isChange ? loc.sesoriSetupUnconfirmedChange : loc.sesoriSetupUnconfirmed;
    case McpServerSetupSignInFailed(failure: AddedMcpSignInBrowserBusy()):
      return loc.mcpSignInBrowserBlocked;
    case McpServerSetupSignInFailed(failure: AddedMcpSignInPageNotOpened()):
      return loc.mcpSignInBrowserFailed;
    case McpServerSetupDeclineFailed():
      return loc.sesoriInboxSendFailed;
    case McpServerSetupAllowUnconfirmed():
      return isChange ? loc.sesoriSetupUnconfirmedChange : loc.sesoriSetupUnconfirmed;
    case McpServerSetupSignInFailed(failure: AddedMcpSignInRefused(:final problem)) ||
        McpServerSetupRefused(:final problem):
      switch (problem) {
        // The user can't change what the request asks for, only decline it.
        case AddedMcpServerProblem.keyNeeded:
          return isChange ? loc.sesoriSetupKeyNeededChange(name) : loc.sesoriSetupKeyNeeded(name);
        case AddedMcpServerProblem.browserSignInUnavailable:
          return isChange ? loc.sesoriSetupBrowserUnavailableChange(name) : loc.sesoriSetupBrowserUnavailable(name);
        case AddedMcpServerProblem.redirect:
          return isChange ? loc.sesoriSetupRedirectChange : loc.sesoriSetupRedirect;
        case AddedMcpServerProblem.invalidName ||
            AddedMcpServerProblem.nameTaken ||
            AddedMcpServerProblem.invalidAddress ||
            AddedMcpServerProblem.invalidKey ||
            AddedMcpServerProblem.keyTooLong ||
            AddedMcpServerProblem.noSecretStore ||
            AddedMcpServerProblem.keyRefused ||
            AddedMcpServerProblem.accessRefused ||
            AddedMcpServerProblem.unreachable ||
            AddedMcpServerProblem.timeout ||
            AddedMcpServerProblem.notAnMcpServer ||
            AddedMcpServerProblem.serverError ||
            AddedMcpServerProblem.tooLarge ||
            AddedMcpServerProblem.compressed ||
            AddedMcpServerProblem.cancelled ||
            AddedMcpServerProblem.signInAddressRefused ||
            AddedMcpServerProblem.signInDeclined ||
            AddedMcpServerProblem.signInExpired ||
            AddedMcpServerProblem.signInReturnRefused ||
            AddedMcpServerProblem.signInRefused ||
            AddedMcpServerProblem.signInTooLong ||
            AddedMcpServerProblem.serverChanged ||
            AddedMcpServerProblem.setupClosed ||
            AddedMcpServerProblem.unknown:
          final text = addedMcpServerProblemText(loc: loc, problem: problem, name: name);
          return isChange ? loc.sesoriSetupOldAddressStays(text) : text;
      }
  }
}

Duration _fadeDuration({required BuildContext context}) =>
    context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);

/// Says that the computer tries the server, and has its room also before.
class const _TryingLine({required final bool isTrying, required final TextAlign textAlign}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return _FadedInPlace(
      isShown: isTrying,
      child: SizedBox(
        width: double.infinity,
        child: Semantics(
          liveRegion: true,
          child: Text(
            context.loc.settingsMcpServersTrying,
            textAlign: textAlign,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// Fades [child] in and out, and keeps its room while it can't be seen.
class const _FadedInPlace({required final bool isShown, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    excluding: !isShown,
    child: AnimatedOpacity(
      opacity: isShown ? 1 : 0,
      duration: _fadeDuration(context: context),
      child: child,
    ),
  );
}
