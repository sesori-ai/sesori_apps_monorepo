part of "harness_settings_flow_view.dart";

/// Sends what the user confirmed, and says so when it could not start: the
/// page behind may meanwhile show another computer, or none.
Future<void> _sendConfirmed({
  required PregoPopupAlertPresenter alerts,
  required AppLocalizations loc,
  required Future<bool> Function() send,
}) async {
  if (await send()) return;
  alerts.show(
    title: loc.harnessManagementActionFailedTitle,
    content: PregoPopupAlertContent(message: loc.harnessManagementRequestFailed),
    variant: PregoPopupAlertsNotificationsVariant.error,
  );
}

Future<void> _editDefaultTimeout({required BuildContext context, required PluginManagementReady state}) async {
  final cubit = context.read<PluginManagementCubit>();
  final computer = cubit.computer;
  final alerts = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  const edit = HarnessTextEdit.defaultIdleTimeout();
  final result = await _showTimeoutSheet(
    context: context,
    title: context.loc.harnessManagementDefaultTimeoutDialogTitle,
    allowUseDefault: false,
    unsavedMinutes: cubit.unsavedText(computer: computer, edit: edit),
    initialChoice: state.response.defaultIdleTimeoutMins <= 0 ? _TimeoutChoice.noTimeout : _TimeoutChoice.custom,
    initialMinutes: state.response.defaultIdleTimeoutMins,
  );
  switch (result) {
    case null:
      cubit.dropUnsavedText(computer: computer, edit: edit);
    case _UseDefaultTimeoutResult():
      throw StateError("The global timeout cannot inherit another timeout");
    case _ApplyTimeoutResult(:final input):
      await _sendConfirmed(
        alerts: alerts,
        loc: loc,
        send: () => cubit.applyIdleTimeoutToAll(computer: computer, input: input),
      );
  }
}

Future<void> _editHarnessTimeout({required BuildContext context, required PluginManagementMetadata plugin}) async {
  final cubit = context.read<PluginManagementCubit>();
  final computer = cubit.computer;
  final alerts = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final initialChoice = switch ((plugin.hasIdleTimeoutOverride, plugin.idleTimeoutMins)) {
    (false, _) => _TimeoutChoice.useDefault,
    (true, <= 0) => _TimeoutChoice.noTimeout,
    (true, _) => _TimeoutChoice.custom,
  };
  final edit = HarnessTextEdit.idleTimeout(pluginId: plugin.setup.id);
  final result = await _showTimeoutSheet(
    context: context,
    title: context.loc.harnessManagementTimeoutDialogTitle(plugin.setup.displayName),
    allowUseDefault: true,
    unsavedMinutes: cubit.unsavedText(computer: computer, edit: edit),
    initialChoice: initialChoice,
    initialMinutes: plugin.idleTimeoutMins,
  );
  switch (result) {
    case null:
      cubit.dropUnsavedText(computer: computer, edit: edit);
    case _UseDefaultTimeoutResult():
      await _sendConfirmed(
        alerts: alerts,
        loc: loc,
        send: () => cubit.clearIdleTimeoutOverride(computer: computer, pluginId: plugin.setup.id),
      );
    case _ApplyTimeoutResult(:final input):
      await _sendConfirmed(
        alerts: alerts,
        loc: loc,
        send: () => cubit.setIdleTimeoutOverride(computer: computer, pluginId: plugin.setup.id, input: input),
      );
  }
}

Future<_TimeoutResult?> _showTimeoutSheet({
  required BuildContext context,
  required String title,
  required bool allowUseDefault,

  /// Minutes typed before that could not be saved, which show instead.
  required String? unsavedMinutes,
  required _TimeoutChoice initialChoice,
  required int initialMinutes,
}) {
  return showPregoModal<_TimeoutResult>(
    context: _flowPresentationContext(context: context),
    title: title,
    builder: (_) => _TimeoutSheet(
      allowUseDefault: allowUseDefault,
      initialChoice: unsavedMinutes == null ? initialChoice : _TimeoutChoice.custom,
      initialText: unsavedMinutes ?? (initialMinutes > 0 ? initialMinutes.toString() : ""),
    ),
  );
}

enum _TimeoutChoice() {
  useDefault,
  noTimeout,
  custom,
}

sealed class const _TimeoutResult();

final class const _UseDefaultTimeoutResult() extends _TimeoutResult;

final class const _ApplyTimeoutResult({required final PluginManagementIdleTimeoutInput input}) extends _TimeoutResult;

class const _TimeoutSheet({
  required final bool allowUseDefault,
  required final _TimeoutChoice initialChoice,
  required final String initialText,
}) extends StatefulWidget {
  @override
  State<_TimeoutSheet> createState() => _TimeoutSheetState();
}

class _TimeoutSheetState() extends State<_TimeoutSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(text: widget.initialText);
  late _TimeoutChoice _choice = widget.initialChoice;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(_TimeoutChoice? choice) {
    if (choice == null || choice == _choice) return;
    setState(() => _choice = choice);
  }

  void _submit() {
    final result = switch (_choice) {
      _TimeoutChoice.useDefault => const _UseDefaultTimeoutResult(),
      _TimeoutChoice.noTimeout => const _ApplyTimeoutResult(
        input: PluginManagementIdleTimeoutInput.noTimeout(),
      ),
      _TimeoutChoice.custom => _customResult(),
    };
    if (result == null) return;
    context.pop(result);
  }

  _TimeoutResult? _customResult() {
    if (!(_formKey.currentState?.validate() ?? false)) return null;
    return _ApplyTimeoutResult(
      input: PluginManagementIdleTimeoutInput.custom(input: _controller.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<_TimeoutChoice>(
            groupValue: _choice,
            onChanged: _select,
            child: PregoGroupedRows(
              children: [
                if (widget.allowUseDefault)
                  MergeSemantics(
                    child: PregoGroupedRow(
                      iconDot: null,
                      key: const Key("harness_management_timeout_use_default"),
                      title: Text(loc.harnessManagementTimeoutUseDefault),
                      trailing: Radio<_TimeoutChoice>(
                        value: _TimeoutChoice.useDefault,
                        activeColor: context.prego.colors.fgBrandPrimary,
                      ),
                      onTap: () => _select(_TimeoutChoice.useDefault),
                    ),
                  ),
                MergeSemantics(
                  child: PregoGroupedRow(
                    iconDot: null,
                    key: const Key("harness_management_timeout_no_timeout"),
                    title: Text(loc.harnessManagementTimeoutNoTimeout),
                    trailing: Radio<_TimeoutChoice>(
                      value: _TimeoutChoice.noTimeout,
                      activeColor: context.prego.colors.fgBrandPrimary,
                    ),
                    onTap: () => _select(_TimeoutChoice.noTimeout),
                  ),
                ),
                MergeSemantics(
                  child: PregoGroupedRow(
                    iconDot: null,
                    key: const Key("harness_management_timeout_custom"),
                    title: Text(loc.harnessManagementTimeoutCustom),
                    trailing: Radio<_TimeoutChoice>(
                      value: _TimeoutChoice.custom,
                      activeColor: context.prego.colors.fgBrandPrimary,
                    ),
                    onTap: () => _select(_TimeoutChoice.custom),
                  ),
                ),
              ],
            ),
          ),
          if (_choice == _TimeoutChoice.custom) ...[
            const SizedBox(height: PregoSpacing.xl),
            Form(
              key: _formKey,
              child: PregoInputField(
                key: const Key("harness_management_timeout_input"),
                controller: _controller,
                label: loc.harnessManagementTimeoutMinutesLabel,
                autofocus: true,
                autocorrect: false,
                keyboardType: const TextInputType.numberWithOptions(signed: true),
                textInputAction: TextInputAction.done,
                validator: (value) {
                  final minutes = int.tryParse(value?.trim() ?? "");
                  return minutes != null && minutes > 0 ? null : loc.harnessManagementInvalidTimeout;
                },
                onSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(height: PregoSpacing.sm),
            Text(
              loc.harnessManagementTimeoutHelp,
              style: context.prego.textTheme.textXs.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
          ],
          const SizedBox(height: PregoSpacing.x2l),
          PregoSheetActions(
            secondary: PregoButtonsSolid(
              key: const Key("harness_management_timeout_cancel"),
              label: loc.harnessManagementCancel,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => context.pop(),
            ),
            primary: PregoButtonsSolid(
              key: const Key("harness_management_timeout_save"),
              label: loc.harnessManagementSave,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showForceConfirmation({
  required BuildContext context,
  required PluginManagementCubit cubit,
  required PluginManagementActionForceConfirmationRequired confirmation,
}) async {
  final owner = _flowPresentationContext(context: context);
  final current = cubit.state;
  if (!(ModalRoute.of(owner)?.isCurrent ?? false) ||
      current is! PluginManagementReady ||
      !identical(current.harnessActions[confirmation.pluginId], confirmation)) {
    return;
  }
  final alerts = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final confirmed = await showPregoModal<bool>(
    context: _flowPresentationContext(context: context),
    title: confirmation.action == PluginManagementForceAction.disable
        ? context.loc.harnessManagementForceDisableTitle(confirmation.conflict.current.setup.displayName)
        : context.loc.harnessesForceRestartTitle(confirmation.conflict.current.setup.displayName),
    isDismissible: false,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            confirmation.action == PluginManagementForceAction.restart
                ? context.loc.harnessesForceRestartDescription(confirmation.conflict.current.setup.displayName)
                : context.loc.harnessManagementForceDescription,
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
          const SizedBox(height: PregoSpacing.x2l),
          PregoButtonsSolid(
            key: const Key("harness_management_force_confirm"),
            label: confirmation.action == PluginManagementForceAction.restart
                ? context.loc.harnessesForceRestartAction
                : context.loc.harnessManagementForceAction,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.lg,
            type: PregoButtonsSolidType.destructive,
            fullWidth: true,
            onPressed: () => sheetContext.pop(true),
          ),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("harness_management_force_cancel"),
            label: context.loc.harnessManagementCancel,
            hierarchy: PregoButtonsSolidHierarchy.tertiary,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => sheetContext.pop(false),
          ),
        ],
      ),
    ),
  );
  if (confirmed ?? false) {
    await _sendConfirmed(
      alerts: alerts,
      loc: loc,
      send: () => cubit.confirmForce(confirmation: confirmation),
    );
  } else {
    cubit.dismissForceConfirmation(confirmation: confirmation);
  }
}

Future<void> _showAuthenticationSheet({
  required BuildContext context,
  required PluginManagementCubit cubit,
  required String pluginId,
}) async {
  final showBridgeUpdate = await showPregoModal<bool>(
    context: _flowPresentationContext(context: context),
    title: context.loc.harnessAuthenticationSheetTitle(_harnessName(context: context, pluginId: pluginId)),
    builder: (_) => BlocProvider<PluginManagementCubit>.value(
      value: cubit,
      child: const _AuthenticationSheet(),
    ),
  );
  // Dismissing presentation is not cancellation. Retain the cubit's challenge
  // until terminal progress settles the upstream operation so peer harnesses
  // remain gated and the owning row can reopen this same sheet.
  //
  // The update steps replace the closed login sheet rather than stacking on
  // it, so a bridge restart cannot strand a non-current login route.
  if ((showBridgeUpdate ?? false) && context.mounted) {
    await showBridgeUpdateSheet(context: _flowPresentationContext(context: context));
  }
}

class const _AuthenticationSheet() extends StatefulWidget {
  @override
  State<_AuthenticationSheet> createState() => _AuthenticationSheetState();
}

class _AuthenticationSheetState() extends State<_AuthenticationSheet> {
  final _codeController = TextEditingController();

  /// The one-time code the last copy failed for, so the sheet says so.
  String? _uncopiedCode;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submitCode() {
    if (_codeController.text.trim().isEmpty) return;
    unawaited(context.read<PluginManagementCubit>().submitAuthenticationCode(code: _codeController.text));
  }

  Future<void> _copyCode({required String code}) async {
    final copied = await copyTextToClipboard(text: code, operation: "authentication code");
    if (!mounted) return;
    setState(() => _uncopiedCode = copied ? null : code);
    if (!copied) return;
    PregoPopupAlertPresenter.of(context).show(
      title: context.loc.harnessAuthenticationCodeCopied,
      variant: PregoPopupAlertsNotificationsVariant.success,
    );
  }

  /// Opens the page even when the copy fails: the sheet still shows the code.
  Future<void> _copyCodeAndOpenBrowser({required String code}) async {
    final cubit = context.read<PluginManagementCubit>();
    await _copyCode(code: code);
    await cubit.launchAuthenticationBrowser();
  }

  void _close({required bool showBridgeUpdate}) {
    context.read<PluginManagementCubit>().dismissAuthentication();
    context.pop(showBridgeUpdate);
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context: context);
    return BlocListener<PluginManagementCubit, PluginManagementState>(
      listenWhen: (previous, current) =>
          _authenticationChallenge(state: previous) != null && _authenticationChallenge(state: current) == null,
      listener: (context, _) {
        if (ModalRoute.of(context)?.isCurrent ?? false) context.pop();
      },
      child: context.isReducedMotion
          ? content
          : AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: content,
            ),
    );
  }

  Widget _buildContent({required BuildContext context}) {
    final loc = context.loc;
    final presentation = _authenticationChallenge(state: context.watch<PluginManagementCubit>().state);
    if (presentation == null) return const Center(child: PregoActivityIndicator(color: null));

    switch (presentation) {
      case PluginAuthenticationPresentationStarting():
        return _messageContent(
          context: context,
          description: loc.harnessAuthenticationPreparingDescription,
          message: loc.harnessAuthenticationPreparing,
          loading: true,
          action: null,
        );
      case PluginAuthenticationPresentationSucceeded(:final pluginId, :final appliesAfterRestart):
        return _messageContent(
          context: context,
          description: loc.harnessAuthenticationSucceeded,
          message: appliesAfterRestart
              ? loc.harnessAuthenticationAppliesAfterRestart(_harnessName(context: context, pluginId: pluginId))
              : null,
          loading: false,
          action: (key: const Key("harness_authentication_done"), label: loc.harnessAuthenticationDone),
        );
      case PluginAuthenticationPresentationCancelled():
        return _messageContent(
          context: context,
          description: loc.harnessAuthenticationCancelled,
          message: null,
          loading: false,
          action: (key: const Key("harness_authentication_close"), label: loc.harnessAuthenticationClose),
        );
      case PluginAuthenticationPresentationFailed(:final pluginId, :final error) && final failure:
        // Retrying cannot help a bridge too old to log in from here.
        final bridgeOutdated = error is PluginAuthenticationPresentationUnsupported;
        return _failureContent(
          context: context,
          pluginId: error is PluginAuthenticationPresentationUncertain || bridgeOutdated ? null : pluginId,
          bridgeOutdated: bridgeOutdated,
          message: _authenticationErrorDescription(context: context, failure: failure),
        );
      case PluginAuthenticationPresentationIdle():
        return const Center(child: PregoActivityIndicator(color: null));
      case PluginAuthenticationPresentationChallenge() ||
          PluginAuthenticationPresentationBrowserOpening() ||
          PluginAuthenticationPresentationBrowserSwitchingToCode() ||
          PluginAuthenticationPresentationBrowserWaiting() ||
          PluginAuthenticationPresentationBrowserFinalizing() ||
          PluginAuthenticationPresentationBrowserLaunchFailedState() ||
          PluginAuthenticationPresentationCodeRetry() ||
          PluginAuthenticationPresentationCodeSubmitting() ||
          PluginAuthenticationPresentationCodeSubmitted() ||
          PluginAuthenticationPresentationCancelling() ||
          PluginAuthenticationPresentationCancellingUncertain():
        return _activeContent(context: context, presentation: presentation);
    }
  }

  Widget _activeContent({required BuildContext context, required PluginAuthenticationPresentationState presentation}) {
    final loc = context.loc;
    final challenge = switch (presentation) {
      PluginAuthenticationPresentationChallenge(:final challenge) => challenge.challenge,
      PluginAuthenticationPresentationBrowserOpening(:final challenge) ||
      PluginAuthenticationPresentationBrowserSwitchingToCode(:final challenge) ||
      PluginAuthenticationPresentationBrowserWaiting(:final challenge) ||
      PluginAuthenticationPresentationBrowserFinalizing(:final challenge) => challenge,
      PluginAuthenticationPresentationBrowserLaunchFailedState(:final challenge) ||
      PluginAuthenticationPresentationCancelling(:final challenge) ||
      PluginAuthenticationPresentationCancellingUncertain(:final challenge) => challenge,
      PluginAuthenticationPresentationCodeRetry(:final challenge) ||
      PluginAuthenticationPresentationCodeSubmitting(:final challenge) ||
      PluginAuthenticationPresentationCodeSubmitted(:final challenge) => challenge,
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationStarting() ||
      PluginAuthenticationPresentationSucceeded() ||
      PluginAuthenticationPresentationCancelled() ||
      PluginAuthenticationPresentationFailed() => throw StateError("Expected active authentication"),
    };
    if (challenge is PluginAuthenticationPastedCodeChallenge) {
      return _pastedCodeContent(context: context, presentation: presentation);
    }
    final status = switch (presentation) {
      PluginAuthenticationPresentationBrowserOpening() => loc.harnessAuthenticationOpening,
      PluginAuthenticationPresentationBrowserWaiting() => loc.harnessAuthenticationWaitingForBrowser,
      PluginAuthenticationPresentationBrowserFinalizing() => loc.harnessAuthenticationFinalizing,
      PluginAuthenticationPresentationBrowserLaunchFailedState(:final reason) => switch (reason) {
        PluginAuthenticationBrowserRetryReason.busy => loc.harnessAuthenticationBrowserBusy,
        PluginAuthenticationBrowserRetryReason.launchFailed => loc.harnessAuthenticationBrowserFailed,
        PluginAuthenticationBrowserRetryReason.pageClosed => loc.harnessAuthenticationPageClosed,
      },
      PluginAuthenticationPresentationBrowserSwitchingToCode() => loc.harnessAuthenticationGettingCode,
      PluginAuthenticationPresentationCancellingUncertain() => loc.harnessAuthenticationCancellingUncertain,
      PluginAuthenticationPresentationCancelling() => loc.harnessAuthenticationCancelling,
      PluginAuthenticationPresentationChallenge() =>
        challenge is PluginAuthenticationLinkChallenge
            ? loc.harnessAuthenticationLinkWaiting
            : loc.harnessAuthenticationWaiting,
      PluginAuthenticationPresentationCodeRetry() ||
      PluginAuthenticationPresentationCodeSubmitting() ||
      PluginAuthenticationPresentationCodeSubmitted() => throw StateError("Expected a non-pasted-code challenge"),
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationStarting() ||
      PluginAuthenticationPresentationSucceeded() ||
      PluginAuthenticationPresentationCancelled() ||
      PluginAuthenticationPresentationFailed() => throw StateError("Expected active authentication"),
    };
    final userCode = switch (challenge) {
      PluginAuthenticationDeviceCodeChallenge(:final userCode) => userCode,
      PluginAuthenticationBrowserChallenge() ||
      PluginAuthenticationPastedCodeChallenge() ||
      PluginAuthenticationLinkChallenge() ||
      PluginAuthenticationUnsupportedChallenge() => null,
    };
    final site = challenge is PluginAuthenticationLinkChallenge
        ? linkSignInSite(context: context, challenge: challenge)
        : null;
    final deviceCode = userCode != null;
    final updateRequired = challenge is PluginAuthenticationUnsupportedChallenge;
    final retry = presentation is PluginAuthenticationPresentationBrowserLaunchFailedState;
    // The page can be opened again: it was closed, or got lost in the browser.
    final pageClosed =
        presentation is PluginAuthenticationPresentationBrowserLaunchFailedState &&
        presentation.reason == PluginAuthenticationBrowserRetryReason.pageClosed;
    final waitingForPage =
        presentation is PluginAuthenticationPresentationBrowserWaiting ||
        presentation is PluginAuthenticationPresentationChallenge && challenge is PluginAuthenticationLinkChallenge;
    final ongoingBrowser =
        presentation is PluginAuthenticationPresentationBrowserOpening ||
        presentation is PluginAuthenticationPresentationBrowserSwitchingToCode ||
        waitingForPage ||
        presentation is PluginAuthenticationPresentationBrowserFinalizing;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: switch ((deviceCode, updateRequired)) {
              (true, _) => loc.harnessAuthenticationSecuritySemantics,
              (_, true) => loc.harnessAuthenticationUpdateRequired,
              _ => loc.harnessAuthenticationBrowserInstructions,
            },
            child: Text(
              switch ((deviceCode, updateRequired)) {
                (true, _) => loc.harnessAuthenticationSecurityDescription,
                (_, true) => loc.harnessAuthenticationUpdateRequired,
                _ => loc.harnessAuthenticationBrowserInstructions,
              },
              style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
          ),
          if (site != null) ...[
            const SizedBox(height: PregoSpacing.md),
            Text(
              site,
              style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
          ],
          if (challenge case PluginAuthenticationLinkChallenge(:final matchingCode?)) ...[
            const SizedBox(height: PregoSpacing.xl),
            LinkSignInCode(key: const Key("harness_authentication_matching_code"), code: matchingCode),
          ],
          if (userCode != null) ...[
            const SizedBox(height: PregoSpacing.xl),
            PregoGroupedRows(
              children: [
                PregoGroupedRow(
                  iconDot: null,
                  key: const Key("harness_authentication_code"),
                  icon: TablerRegular.key,
                  title: Text(loc.harnessAuthenticationCodeLabel),
                  subtitle: SelectableText(userCode),
                  trailing: IconButton(
                    key: const Key("harness_authentication_copy"),
                    tooltip: loc.harnessAuthenticationCopyCode,
                    onPressed: () => unawaited(_copyCode(code: userCode)),
                    icon: const Icon(TablerRegular.copy),
                  ),
                ),
              ],
            ),
            if (_uncopiedCode == userCode) ...[
              const SizedBox(height: PregoSpacing.md),
              Text(
                loc.harnessAuthenticationCodeNotCopied,
                textAlign: TextAlign.center,
                style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textErrorPrimary),
              ),
            ],
          ],
          const SizedBox(height: PregoSpacing.xl),
          if (ongoingBrowser) ...[
            const RepaintBoundary(
              key: Key("harness_authentication_activity"),
              child: Center(child: PregoActivityIndicator(color: null)),
            ),
            const SizedBox(height: PregoSpacing.md),
          ],
          if (!updateRequired)
            Text(
              status,
              textAlign: TextAlign.center,
              style: context.prego.textTheme.textSm.regular.copyWith(
                color: retry && !pageClosed
                    ? context.prego.colors.textErrorPrimary
                    : context.prego.colors.textSecondary,
              ),
            ),
          if (deviceCode || retry || waitingForPage) ...[
            const SizedBox(height: PregoSpacing.x2l),
            PregoButtonsSolid(
              key: const Key("harness_authentication_open_browser"),
              label: switch ((pageClosed || waitingForPage, retry)) {
                (true, _) => loc.harnessAuthenticationOpenPageAgain,
                (_, true) => loc.harnessAuthenticationRetry,
                _ => loc.harnessAuthenticationCopyCodeAndOpen,
              },
              labelWraps: true,
              hierarchy: waitingForPage ? PregoButtonsSolidHierarchy.secondary : PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed:
                  presentation is PluginAuthenticationPresentationCancelling ||
                      presentation is PluginAuthenticationPresentationCancellingUncertain
                  ? null
                  : userCode != null
                  ? () => unawaited(_copyCodeAndOpenBrowser(code: userCode))
                  : context.read<PluginManagementCubit>().launchAuthenticationBrowser,
            ),
          ],
          if (challenge is PluginAuthenticationBrowserChallenge && (retry || waitingForPage)) ...[
            const SizedBox(height: PregoSpacing.md),
            PregoButtonsSolid(
              key: const Key("harness_authentication_use_code"),
              label: loc.harnessAuthenticationUseCode,
              labelWraps: true,
              hierarchy: PregoButtonsSolidHierarchy.link,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: context.read<PluginManagementCubit>().useAuthenticationCode,
            ),
          ],
          const SizedBox(height: PregoSpacing.md),
          _cancelButton(context: context, presentation: presentation),
        ],
      ),
    );
  }

  Widget _pastedCodeContent({
    required BuildContext context,
    required PluginAuthenticationPresentationState presentation,
  }) {
    final loc = context.loc;
    final (pluginId, status, statusIsError) = switch (presentation) {
      PluginAuthenticationPresentationChallenge(:final pluginId) ||
      PluginAuthenticationPresentationCodeSubmitting(:final pluginId) => (pluginId, null, false),
      PluginAuthenticationPresentationCodeRetry(
        :final pluginId,
        reason: PluginAuthenticationCodeRetryReason.invalidCode,
      ) =>
        (pluginId, loc.harnessAuthenticationPastedCodeInvalid, true),
      PluginAuthenticationPresentationCodeRetry(
        :final pluginId,
        reason: PluginAuthenticationCodeRetryReason.notConfirmed,
      ) =>
        (pluginId, loc.harnessAuthenticationPastedCodeNotConfirmed, true),
      PluginAuthenticationPresentationBrowserLaunchFailedState(:final pluginId) => (
        pluginId,
        loc.harnessAuthenticationBrowserFailed,
        true,
      ),
      PluginAuthenticationPresentationCodeSubmitted(:final pluginId) => (
        pluginId,
        loc.harnessAuthenticationFinalizing,
        false,
      ),
      PluginAuthenticationPresentationCancelling(:final pluginId) => (
        pluginId,
        loc.harnessAuthenticationCancelling,
        false,
      ),
      PluginAuthenticationPresentationCancellingUncertain(:final pluginId) => (
        pluginId,
        loc.harnessAuthenticationCancellingUncertain,
        false,
      ),
      PluginAuthenticationPresentationIdle() ||
      PluginAuthenticationPresentationStarting() ||
      PluginAuthenticationPresentationBrowserOpening() ||
      PluginAuthenticationPresentationBrowserSwitchingToCode() ||
      PluginAuthenticationPresentationBrowserWaiting() ||
      PluginAuthenticationPresentationBrowserFinalizing() ||
      PluginAuthenticationPresentationSucceeded() ||
      PluginAuthenticationPresentationCancelled() ||
      PluginAuthenticationPresentationFailed() => throw StateError("Expected an active pasted-code login"),
    };
    final harnessName = _harnessName(context: context, pluginId: pluginId);
    final acceptsCode =
        presentation is PluginAuthenticationPresentationChallenge ||
        presentation is PluginAuthenticationPresentationCodeRetry ||
        presentation is PluginAuthenticationPresentationCodeSubmitting ||
        presentation is PluginAuthenticationPresentationBrowserLaunchFailedState;
    final submitting = presentation is PluginAuthenticationPresentationCodeSubmitting;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            loc.harnessAuthenticationPastedCodeInstructions(harnessName),
            style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
          ),
          if (acceptsCode) ...[
            const SizedBox(height: PregoSpacing.xl),
            PregoButtonsSolid(
              key: const Key("harness_authentication_open_browser"),
              label: presentation is PluginAuthenticationPresentationBrowserLaunchFailedState
                  ? loc.harnessAuthenticationRetry
                  : loc.harnessAuthenticationOpenSignInPage,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: context.read<PluginManagementCubit>().launchAuthenticationBrowser,
            ),
            const SizedBox(height: PregoSpacing.xl),
            PregoInputField(
              key: const Key("harness_authentication_code_input"),
              controller: _codeController,
              label: loc.harnessAuthenticationPastedCodeLabel,
              enabled: !submitting,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitCode(),
            ),
          ],
          if (presentation is PluginAuthenticationPresentationCodeSubmitted) ...[
            const SizedBox(height: PregoSpacing.xl),
            const RepaintBoundary(
              key: Key("harness_authentication_activity"),
              child: Center(child: PregoActivityIndicator(color: null)),
            ),
          ],
          if (status != null) ...[
            const SizedBox(height: PregoSpacing.md),
            Text(
              status,
              textAlign: TextAlign.center,
              style: context.prego.textTheme.textSm.regular.copyWith(
                color: statusIsError ? context.prego.colors.textErrorPrimary : context.prego.colors.textSecondary,
              ),
            ),
          ],
          if (acceptsCode) ...[
            const SizedBox(height: PregoSpacing.x2l),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _codeController,
              builder: (context, value, _) => PregoButtonsSolid(
                key: const Key("harness_authentication_submit_code"),
                label: loc.harnessAuthenticationSubmitCode,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                isLoading: submitting,
                onPressed: submitting || value.text.trim().isEmpty ? null : _submitCode,
              ),
            ),
          ],
          const SizedBox(height: PregoSpacing.md),
          _cancelButton(context: context, presentation: presentation),
        ],
      ),
    );
  }

  Widget _cancelButton({required BuildContext context, required PluginAuthenticationPresentationState presentation}) {
    final cancelling = presentation is PluginAuthenticationPresentationCancelling;
    return PregoButtonsSolid(
      key: const Key("harness_authentication_cancel"),
      label: cancelling ? context.loc.harnessAuthenticationCancelling : context.loc.harnessAuthenticationCancel,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      size: PregoButtonsSolidSize.lg,
      type: PregoButtonsSolidType.destructive,
      fullWidth: true,
      isLoading: cancelling,
      onPressed: cancelling ? null : context.read<PluginManagementCubit>().cancelAuthentication,
    );
  }

  Widget _messageContent({
    required BuildContext context,
    required String description,
    required String? message,
    required bool loading,
    required ({Key key, String label})? action,
  }) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(description, textAlign: TextAlign.center),
        if (loading) ...[
          const SizedBox(height: PregoSpacing.xl),
          const Center(child: PregoActivityIndicator(color: null)),
        ],
        if (message != null) ...[
          const SizedBox(height: PregoSpacing.md),
          Text(message, textAlign: TextAlign.center),
        ],
        if (action != null) ...[
          const SizedBox(height: PregoSpacing.x2l),
          PregoButtonsSolid(
            key: action.key,
            label: action.label,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => _close(showBridgeUpdate: false),
          ),
        ],
      ],
    ),
  );

  Widget _failureContent({
    required BuildContext context,
    required String? pluginId,
    required bool bridgeOutdated,
    required String message,
  }) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.prego.textTheme.textSm.medium.copyWith(color: context.prego.colors.textErrorPrimary),
        ),
        if (pluginId != null) ...[
          const SizedBox(height: PregoSpacing.x2l),
          PregoButtonsSolid(
            key: const Key("harness_authentication_retry"),
            label: context.loc.harnessAuthenticationRetry,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () {
              // A new login needs a new code.
              _codeController.clear();
              unawaited(context.read<PluginManagementCubit>().retryAuthentication(pluginId: pluginId));
            },
          ),
        ],
        if (bridgeOutdated) ...[
          const SizedBox(height: PregoSpacing.x2l),
          PregoButtonsSolid(
            key: const Key("harness_authentication_bridge_update"),
            label: context.loc.bridgeUpdateHowTo,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => _close(showBridgeUpdate: true),
          ),
        ],
        const SizedBox(height: PregoSpacing.md),
        PregoButtonsSolid(
          key: const Key("harness_authentication_close"),
          label: context.loc.harnessAuthenticationClose,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: () => _close(showBridgeUpdate: false),
        ),
      ],
    ),
  );
}

String _harnessName({required BuildContext context, required String pluginId}) =>
    switch (context.read<PluginManagementCubit>().state) {
      PluginManagementReady(:final response) =>
        response.plugins.where((plugin) => plugin.setup.id == pluginId).firstOrNull?.setup.displayName ?? pluginId,
      PluginManagementLoading() || PluginManagementUnsupported() || PluginManagementFailure() => pluginId,
    };

String _authenticationErrorDescription({
  required BuildContext context,
  required PluginAuthenticationPresentationFailed failure,
}) => switch (failure.error) {
  PluginAuthenticationPresentationNotFound() => context.loc.harnessAuthenticationNotFound,
  PluginAuthenticationPresentationUnsupported() => context.loc.harnessAuthenticationUnsupported,
  PluginAuthenticationPresentationConflict(:final conflict)
      when conflict.reasons.contains(PluginAuthenticationConflictReason.updating) =>
    context.loc.harnessBeingUpdated(conflict.current.setup.displayName),
  PluginAuthenticationPresentationConflict() => context.loc.harnessAuthenticationConflict,
  PluginAuthenticationPresentationUncertain() => context.loc.harnessAuthenticationUncertain,
  PluginAuthenticationPresentationInvalidChallenge() => context.loc.harnessAuthenticationInvalidChallenge,
  PluginAuthenticationPresentationRemoteError(:final message) => message,
  PluginAuthenticationPresentationRequestError(:final error) => switch (error) {
    // The computer answered, so the connection is fine.
    NonSuccessCodeError() || JsonParsingError() || EmptyResponseError() => switch (failure.pluginId) {
      final pluginId? => context.loc.harnessAuthenticationFailedOnComputer(
        _harnessName(context: context, pluginId: pluginId),
      ),
      null => context.loc.harnessAuthenticationFailedTitle,
    },
    DartHttpClientError() ||
    GenericError() ||
    NotAuthenticatedError() => context.loc.harnessAuthenticationRequestFailed,
  },
};

String _actionErrorDescription({required BuildContext context, required PluginManagementActionError error}) =>
    switch (error) {
      PluginManagementInvalidIdleTimeout() => context.loc.harnessManagementInvalidTimeout,
      PluginManagementActionNotFound() => context.loc.harnessManagementNotFound,
      PluginManagementActionConflict(:final conflict)
          when conflict.reasons.contains(PluginLifecycleConflictReason.updating) =>
        context.loc.harnessBeingUpdated(conflict.current.setup.displayName),
      PluginManagementActionConflict() => context.loc.harnessManagementConflict,
      PluginManagementActionUncertain() => context.loc.harnessManagementUncertain,
      PluginManagementActionRequestError() => context.loc.harnessManagementRequestFailed,
    };

String _timeoutLabel({required BuildContext context, required int minutes}) {
  return minutes <= 0 ? context.loc.harnessesNoIdleTimeout : context.loc.harnessesIdleTimeoutMinutes(minutes);
}

/// Asks for the new account's optional name, then starts its sign-in, which
/// opens the usual authentication sheet.
Future<void> _addAccount({
  required BuildContext context,
  required PluginManagementCubit cubit,
  required String pluginId,
  required HarnessAccountDefaultName? defaultName,
}) async {
  final computer = cubit.computer;
  final alerts = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final edit = HarnessTextEdit.newAccountName(pluginId: pluginId);
  final label = await showPregoModal<String>(
    context: _flowPresentationContext(context: context),
    title: loc.harnessAccountsAdd,
    builder: (_) => _AccountNameSheet(
      // The hint names what the bridge calls an unnamed account.
      hintText: switch (defaultName) {
        HarnessAccountDefaultName.accountEmail => loc.harnessAccountsNameHintEmail,
        HarnessAccountDefaultName.numbered => loc.harnessAccountsNameHintNumbered,
        HarnessAccountDefaultName.unknown || null => null,
      },
      initialName: cubit.unsavedText(computer: computer, edit: edit) ?? "",
      actionKey: const Key("harness_account_add_sign_in"),
      actionLabel: loc.harnessAccountsAddSignIn,
    ),
  );
  if (label == null) return cubit.dropUnsavedText(computer: computer, edit: edit);
  final trimmed = label.trim();
  await _sendConfirmed(
    alerts: alerts,
    loc: loc,
    send: () => cubit.startAuthentication(
      computer: computer,
      pluginId: pluginId,
      target: PluginAuthenticationTarget.newAccount(label: trimmed.isEmpty ? null : trimmed),
    ),
  );
}

/// Cancels the open sign-in from its row's menu. With the sign-in sheet closed,
/// a cancel the bridge did not confirm would leave the row as it was, so the
/// row says why and reloads from the bridge.
Future<void> _cancelSignIn({required BuildContext context, required PluginManagementCubit cubit}) async {
  await cubit.cancelAuthentication();
  if (!context.mounted) return;
  final reason = switch (cubit.state) {
    PluginManagementReady(authentication: PluginAuthenticationPresentationCancellingUncertain()) => (
      title: context.loc.harnessAuthenticationCancellingUncertain,
      variant: PregoPopupAlertsNotificationsVariant.info,
    ),
    PluginManagementReady(authentication: final PluginAuthenticationPresentationFailed failure) => (
      title: _authenticationErrorDescription(context: context, failure: failure),
      variant: PregoPopupAlertsNotificationsVariant.error,
    ),
    PluginManagementLoading() ||
    PluginManagementUnsupported() ||
    PluginManagementFailure() ||
    PluginManagementReady() => null,
  };
  if (reason == null) return;
  PregoPopupAlertPresenter.of(context).show(title: reason.title, variant: reason.variant);
  await cubit.refresh();
}

/// Asks for the account's new name, then renames it. An empty or unchanged
/// name keeps the one it has.
Future<void> _renameAccount({
  required BuildContext context,
  required PluginManagementCubit cubit,
  required String pluginId,
  required HarnessAccountSummary account,
}) async {
  final computer = cubit.computer;
  final alerts = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final edit = HarnessTextEdit.accountName(pluginId: pluginId, accountId: account.id);
  final label = await showPregoModal<String>(
    context: _flowPresentationContext(context: context),
    title: loc.harnessAccountsRenameTitle,
    builder: (_) => _AccountNameSheet(
      hintText: null,
      initialName: cubit.unsavedText(computer: computer, edit: edit) ?? account.label,
      actionKey: const Key("harness_account_rename_save"),
      actionLabel: loc.harnessAccountsRenameSave,
    ),
  );
  final trimmed = label?.trim();
  if (trimmed == null || trimmed.isEmpty || trimmed == account.label) {
    return cubit.dropUnsavedText(computer: computer, edit: edit);
  }
  final renamed = await cubit.renameAccount(
    computer: computer,
    pluginId: pluginId,
    accountId: account.id,
    label: trimmed,
  );
  if (renamed) return;
  alerts.show(
    title: loc.harnessAccountsRenameFailed,
    variant: PregoPopupAlertsNotificationsVariant.error,
  );
}

/// One Name field and the button that answers it, for adding or renaming an
/// account.
class const _AccountNameSheet({
  required final String? hintText,
  required final String initialName,
  required final Key actionKey,
  required final String actionLabel,
}) extends StatefulWidget {
  @override
  State<_AccountNameSheet> createState() => _AccountNameSheetState();
}

class _AccountNameSheetState() extends State<_AccountNameSheet> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PregoInputField(
            key: const Key("harness_account_name_field"),
            controller: _controller,
            label: context.loc.harnessAccountsNameLabel,
            hintText: widget.hintText,
            autofocus: true,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            inputFormatters: [LengthLimitingTextInputFormatter(AddHarnessAccountRequest.maxLabelLength)],
            onSubmitted: (value) => context.pop(value),
          ),
          const SizedBox(height: PregoSpacing.x2l),
          PregoButtonsSolid(
            key: widget.actionKey,
            label: widget.actionLabel,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => context.pop(_controller.text),
          ),
        ],
      ),
    );
  }
}

Future<void> _confirmRemoveAccount({
  required BuildContext context,
  required PluginManagementCubit cubit,
  required String pluginId,
  required HarnessAccountSummary account,
  required HarnessAccountRemovalNotice? notice,
}) async {
  final computer = cubit.computer;
  final alerts = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  final confirmed = await showPregoModal<bool>(
    context: _flowPresentationContext(context: context),
    title: context.loc.harnessAccountsRemoveTitle(account.label),
    builder: (_) => _RemoveAccountConfirmation(
      sessionCount: cubit.countAccountSessions(pluginId: pluginId, accountId: account.id),
      notice: switch (notice) {
        HarnessAccountRemovalNotice.claudeAiSignInStaysActive => loc.harnessAccountsRemoveClaudeSignIn,
        HarnessAccountRemovalNotice.unknown || null => null,
      },
    ),
  );
  if (!(confirmed ?? false)) return;
  await _sendConfirmed(
    alerts: alerts,
    loc: loc,
    send: () => cubit.removeAccount(computer: computer, pluginId: pluginId, accountId: account.id),
  );
}

/// How many sessions removing the account moves to the computer's login,
/// then Cancel and a destructive Remove that answers `true`. Remove stays
/// offered while the count loads and when it could not be read.
class const _RemoveAccountConfirmation({
  required final Future<int?> sessionCount,
  required final String? notice,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FutureBuilder<int?>(
            future: sessionCount,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PregoActivityIndicator(color: null),
                );
              }
              final count = snapshot.data;
              return Text(
                key: const Key("harness_account_remove_message"),
                count == null ? loc.harnessAccountsRemoveCountFailed : loc.harnessAccountsRemoveSessions(count),
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              );
            },
          ),
          if (notice case final notice?) ...[
            const SizedBox(height: PregoSpacing.md),
            Text(
              key: const Key("harness_account_remove_notice"),
              notice,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
          ],
          const SizedBox(height: PregoSpacing.x2l),
          PregoSheetActions(
            secondary: PregoButtonsSolid(
              key: const Key("harness_account_remove_cancel"),
              label: loc.harnessManagementCancel,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => context.pop(false),
            ),
            primary: PregoButtonsSolid(
              key: const Key("harness_account_remove_confirm"),
              label: loc.harnessAccountsRemove,
              hierarchy: PregoButtonsSolidHierarchy.primary,
              type: PregoButtonsSolidType.destructive,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => context.pop(true),
            ),
          ),
        ],
      ),
    );
  }
}
