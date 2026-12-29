part of "sesori_inbox_views.dart";

/// Makes the cubit that answers the setup request To-do `todoId`.
typedef McpServerSetupCubitFactory = McpServerSetupCubit Function({required String todoId});

/// A setup request this app can show in full and answer.
typedef _SetupRequest = ({
  String serverName,
  String address,
  bool needsKey,

  /// The address the server has now, and whether it signs in with a key there;
  /// null for a new server.
  ({String address, bool hasKey})? replaced,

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
    needsKey: web.hasKey,
    replaced: replaced,
    agentNames: agentNames,
    purpose: purpose,
    why: why,
  );
}

({String address, bool hasKey})? _webConnection({required McpServerSetupConnection connection}) => switch (connection) {
  McpServerSetupWeb(:final address, signIn: AddedMcpServerSignIn.key) => (address: address, hasKey: true),
  McpServerSetupWeb(:final address, signIn: AddedMcpServerSignIn.none) => (address: address, hasKey: false),
  McpServerSetupWeb(signIn: AddedMcpServerSignIn.unknown) || McpServerSetupConnectionUnknown() => null,
};

/// The host of [address], with its port when it names one.
String _hostOf({required String address}) => switch (Uri.tryParse(address)) {
  Uri(:final host, :final hasPort, :final port) when host.isNotEmpty => hasPort ? "$host:$port" : host,
  _ => address,
};

/// An open setup request in the Inbox: what it is about in one line, and the
/// button that opens it. It is answered only in full view.
class const _SetupCard({
  required final SesoriInboxTodo todo,
  required final _SetupRequest request,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final agentNames = request.agentNames;
    return _ApprovalCardFrame(
      todo: todo,
      onOpen: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.lg,
        children: [
          Row(
            spacing: PregoSpacing.sm,
            children: [
              Flexible(
                child: PregoTag(icon: TablerRegular.plug, label: loc.sesoriSetupTag, accent: null),
              ),
              Text(
                loc.sesoriTalkSesori,
                style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
              ),
            ],
          ),
          Text(
            markdownLinePlainText(line: todo.title),
            style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary),
          ),
          Text(
            [
              _hostOf(address: request.address),
              if (agentNames == null)
                loc.sesoriSetupForAll
              else if (agentNames.isNotEmpty)
                loc.sesoriSetupFor(agentNames.join(", ")),
              if (request.needsKey) loc.sesoriSetupNeedsKey,
            ].join(" · "),
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
          PregoButtonsSolid(
            key: Key("sesori-setup-open-${todo.id}"),
            label: request.replaced == null ? loc.sesoriSetupOpen : loc.sesoriSetupOpenChange,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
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
          route.navigator?.pop();
        } else {
          _closeRoute(route: route);
        }
      // The lists bring how it ended, which then shows here.
      case McpServerSetupClosed():
        unawaited(context.read<InboxCubit>().refresh());
      case McpServerSetupEditing() || McpServerSetupTrying() || McpServerSetupDeclining():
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
          McpServerSetupTrying() || McpServerSetupDeclining() || McpServerSetupDone() => true,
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
  final GlobalKey _cancelPart = GlobalKey();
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
    final needsKey = widget.request.needsKey;
    if (needsKey && _key.text.trim().isEmpty) return _show(problem: context.loc.settingsMcpServersKeyMissing);
    final note = _checkedNote();
    if (note == null) return;
    _show(problem: null);
    unawaited(context.read<McpServerSetupCubit>().allow(note: note.text, key: needsKey ? _key.text : null));
  }

  void _decline() {
    final cubit = context.read<McpServerSetupCubit>();
    if (cubit.state is McpServerSetupTrying) {
      PregoPopupAlertPresenter.of(context).show(
        title: context.loc.sesoriSetupCancelFirst,
        content: const PregoPopupAlertContent(),
        variant: PregoPopupAlertsNotificationsVariant.info,
      );
      unawaited(revealGrown(context: context, target: _cancelPart));
      return;
    }
    final note = _checkedNote();
    if (note == null) return;
    _show(problem: null);
    unawaited(cubit.decline(note: note.text));
  }

  void _show({required String? problem}) {
    setState(() => _problem = problem);
    if (problem != null) unawaited(revealGrown(context: context, target: _problemPart));
  }

  void _onState({required McpServerSetupState state}) {
    switch (state) {
      case McpServerSetupEditing(failure: final failure?):
        _show(
          problem: _setupProblemText(loc: context.loc, request: widget.request, failure: failure),
        );
      case McpServerSetupTrying():
        unawaited(revealGrown(context: context, target: _cancelPart));
      case McpServerSetupEditing() || McpServerSetupDeclining() || McpServerSetupDone() || McpServerSetupClosed():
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
    final isTrying = state is McpServerSetupTrying;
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
                if (request.needsKey) ...[
                  if (request.replaced?.hasKey ?? false)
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
                        top: request.needsKey ? PregoSpacing.xl : 0,
                        bottom: request.needsKey ? 0 : PregoSpacing.xl,
                      ),
                      child: AddedMcpServerProblemText(textKey: const Key("sesori-setup-problem"), text: problem),
                    ),
                    null => null,
                  },
                ),
              ],
            ),
            if (request.needsKey) ...[
              const SizedBox(height: PregoSpacing.xl),
              Text(loc.sesoriSetupKeyPrivacy, style: secondaryStyle),
              const SizedBox(height: PregoSpacing.xl),
            ],
            PregoInputField(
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
            const SizedBox(height: PregoSpacing.xl),
            PregoButtonsSolid(
              key: const Key("sesori-setup-allow"),
              label: request.replaced == null ? loc.sesoriSetupAllow : loc.sesoriSetupAllowChange,
              hierarchy: PregoButtonsSolidHierarchy.primary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              isLoading: isTrying,
              onPressed: isEditing && blocked == null ? _allow : null,
            ),
            const SizedBox(height: PregoSpacing.xl),
            PregoButtonsSolid(
              key: const Key("sesori-setup-decline"),
              label: loc.sesoriSetupDecline,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              isLoading: state is McpServerSetupDeclining,
              onPressed: (isEditing && blocked == null) || isTrying ? _decline : null,
            ),
            AddedMcpServerTryingBanner(
              key: _cancelPart,
              isTrying: isTrying,
              cancelKey: const Key("sesori-setup-cancel"),
              onCancel: context.read<McpServerSetupCubit>().cancel,
            ),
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
    case McpServerSetupDeclineFailed():
      return loc.sesoriInboxSendFailed;
    case McpServerSetupAllowUnconfirmed():
      return isChange ? loc.sesoriSetupUnconfirmedChange : loc.sesoriSetupUnconfirmed;
    case McpServerSetupRefused(:final problem):
      switch (problem) {
        // The user can't change what the request asks for, only decline it.
        case AddedMcpServerProblem.keyNeeded:
          return isChange ? loc.sesoriSetupKeyNeededChange(name) : loc.sesoriSetupKeyNeeded(name);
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
            AddedMcpServerProblem.unknown:
          final text = addedMcpServerProblemText(loc: loc, problem: problem, name: name);
          return isChange ? loc.sesoriSetupOldAddressStays(text) : text;
      }
  }
}
