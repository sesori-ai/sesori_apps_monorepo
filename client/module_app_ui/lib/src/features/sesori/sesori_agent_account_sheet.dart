import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart" show AgentAccountSwitchOutcome;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";

/// Names [account] of harness [pluginId], such as "Codex (Work)", or the
/// computer's own login when it is null.
String sesoriAccountText({
  required AppLocalizations loc,
  required String pluginId,
  required HarnessAccountSummary? account,
}) => switch (account) {
  final account? => loc.harnessAccountName(PregoBrandLogo.displayNameFor(pluginId), account.label),
  null => loc.harnessAccountsComputerLogin,
};

/// Lets the user put the agent [name], or Sesori, on the computer's own login
/// or one of its harness [pluginId]'s added [accounts], each under its email
/// when known ([computerAccountEmail] for the computer's), then switches it
/// through [setAccount] and says how that went. A pick while an earlier
/// switch still awaits the computer says so rather than going unanswered.
Future<void> switchSesoriAccount({
  required BuildContext context,
  required String name,
  required String pluginId,
  required List<HarnessAccountSummary> accounts,
  required String? computerAccountEmail,
  required String? currentAccountId,
  required Future<AgentAccountSwitchOutcome> Function({required String? accountId}) setAccount,
}) async {
  final loc = context.loc;
  final presenter = PregoPopupAlertPresenter.of(context);
  final picked = await _showSesoriAccountSheet(
    context: context,
    name: name,
    pluginId: pluginId,
    accounts: accounts,
    computerAccountEmail: computerAccountEmail,
    currentAccountId: currentAccountId,
  );
  // The current account needs no switch: the chooser just closes.
  if (picked == null || picked.account?.id == currentAccountId) return;
  showSesoriAccountSwitchOutcome(
    presenter: presenter,
    loc: loc,
    outcome: await setAccount(accountId: picked.account?.id),
    accountText: sesoriAccountText(loc: loc, pluginId: pluginId, account: picked.account),
  );
}

/// Says through [presenter] how a switch to the account named [accountText]
/// went: that it took, or why it did not.
void showSesoriAccountSwitchOutcome({
  required PregoPopupAlertPresenter presenter,
  required AppLocalizations loc,
  required AgentAccountSwitchOutcome outcome,
  required String accountText,
}) {
  final reason = switch (outcome) {
    AgentAccountSwitchOutcome.done => null,
    AgentAccountSwitchOutcome.busy => loc.sesoriAgentAccountBusy,
    AgentAccountSwitchOutcome.notFound => loc.sesoriAgentAccountNotFound,
    AgentAccountSwitchOutcome.turnNotStopped => loc.sesoriAgentAccountTurnNotStopped,
    AgentAccountSwitchOutcome.moveInProgress => loc.sesoriAgentAccountMoveInProgress,
    AgentAccountSwitchOutcome.processKept => loc.sesoriAgentAccountProcessKept,
    AgentAccountSwitchOutcome.refused => loc.sesoriAgentAccountRefused,
    AgentAccountSwitchOutcome.failed => loc.sesoriAgentAccountFailed,
  };
  if (reason == null) {
    presenter.show(
      title: loc.sesoriAgentAccountSet(accountText),
      variant: PregoPopupAlertsNotificationsVariant.success,
    );
    return;
  }
  presenter.show(
    title: loc.sesoriAgentAccountSwitchFailed,
    content: PregoPopupAlertContent(message: reason),
    variant: PregoPopupAlertsNotificationsVariant.error,
  );
}

/// The account picked: a null account is the computer's own login. Null when
/// the sheet is dismissed.
Future<({HarnessAccountSummary? account})?> _showSesoriAccountSheet({
  required BuildContext context,
  required String name,
  required String pluginId,
  required List<HarnessAccountSummary> accounts,
  required String? computerAccountEmail,
  required String? currentAccountId,
}) {
  final loc = context.loc;
  final choices = <HarnessAccountSummary?>[null, ...accounts];
  return showPregoModal<({HarnessAccountSummary? account})>(
    context: context,
    title: loc.sesoriAgentAccount,
    builder: (sheetContext) {
      final prego = sheetContext.prego;
      return Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.sesoriAgentAccountIntro(name),
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
            for (final account in choices) ...[
              const SizedBox(height: PregoSpacing.md),
              PregoButtonsSolid(
                key: Key("sesori-account-${account?.id ?? "computer"}"),
                label: sesoriAccountText(loc: loc, pluginId: pluginId, account: account),
                hierarchy: account?.id == currentAccountId
                    ? PregoButtonsSolidHierarchy.primaryAlt
                    : PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.xl,
                fullWidth: true,
                // ignore: no_slop_linter/avoid_navigator_of, pops the sheet _showSesoriAccountSheet pushed
                onPressed: () => Navigator.of(sheetContext).pop((account: account)),
              ),
              if (switch (account) {
                    null => computerAccountEmail,
                    final account => account.email == account.label ? null : account.email,
                  }
                  case final email?) ...[
                const SizedBox(height: PregoSpacing.xs),
                Text(
                  email,
                  key: Key("sesori-account-email-${account?.id ?? "computer"}"),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                ),
              ],
            ],
          ],
        ),
      );
    },
  );
}
