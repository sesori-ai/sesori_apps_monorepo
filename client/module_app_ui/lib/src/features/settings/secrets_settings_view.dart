import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "widgets/sesori_settings_rows.dart";
import "widgets/settings_section.dart";
import "widgets/settings_window_page.dart";

/// Vertical inset between the nav bar and the list.
const double _contentTopPadding = 10.0;

/// Settings › Secrets: the keys and logins the computer keeps for agents,
/// grouped by how long it keeps them, each with its run permission, which
/// the user switches right on the row, and a menu to remove it. Values never
/// reach the app. Needs a [SecretsCubit] above it.
class const SecretsSettingsView({super.key, required final SettingsPageChrome chrome}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final state = context.watch<SecretsCubit>().state;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return SettingsChromePage(
      chrome: chrome,
      onRefresh: context.read<SecretsCubit>().refresh,
      slivers: [
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.xl,
            _contentTopPadding,
            PregoSpacing.xl,
            PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(loc.settingsSecretsIntro, style: secondary),
                const SizedBox(height: PregoSpacing.x2l),
                switch (state) {
                  SecretsLoading() => PregoGroupedRows(
                    children: [SesoriSettingsLoadingRow(title: loc.settingsSecretsTitle)],
                  ),
                  SecretsFailed() => PregoGroupedRows(
                    children: [SesoriSettingsFailedRow(title: loc.settingsSecretsLoadFailed)],
                  ),
                  SecretsNeedBridgeUpdate() => Text(
                    loc.settingsSecretsNeedBridgeUpdate,
                    key: const Key("secrets-need-bridge-update"),
                    style: secondary,
                  ),
                  SecretsReady(:final secrets) when secrets.isEmpty => const _NoSecrets(),
                  SecretsReady(:final secrets, :final pending) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: PregoSpacing.x2l,
                    children: [
                      // A retention this app doesn't know yet lists with the
                      // day-long ones, so it can still be seen and removed.
                      for (final (persistent, title) in [
                        (true, loc.settingsSecretsPersistentSection),
                        (false, loc.settingsSecretsEphemeralSection),
                      ])
                        if (secrets
                                .where((secret) => (secret.retention == PageSecretRetention.persistent) == persistent)
                                .toList()
                            case final group when group.isNotEmpty)
                          SettingsSection(
                            title: title,
                            child: PregoGroupedRows(
                              children: [
                                for (final (index, secret) in group.indexed)
                                  PregoGroupedRowPosition(
                                    isLast: index == group.length - 1,
                                    child: _SecretRow(secret: secret, pending: pending[secret.id]),
                                  ),
                              ],
                            ),
                          ),
                    ],
                  ),
                },
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class const _SecretRow({
  required final SesoriSecretSummary secret,

  /// The change on its way to the bridge; null when none is.
  required final SecretChange? pending,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final detail = prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary);
    final (IconData icon, String? formTag) = switch (secret.form) {
      PageSecretForm.key => (TablerRegular.key, loc.sesoriSecretFormKey),
      PageSecretForm.usernamePassword => (TablerRegular.user, loc.sesoriSecretFormLogin),
      PageSecretForm.unknown => (TablerRegular.lock, null),
    };
    final askedBy = secret.askedBy;
    final expiresAt = secret.expiresAt;
    final lastUsedAt = secret.lastUsedAt;
    final left = switch (expiresAt) {
      null => null,
      final expiresAt => DateTime.fromMillisecondsSinceEpoch(expiresAt).difference(DateTime.now()),
    };
    final firstLine = [
      if (askedBy != null) loc.settingsSecretsAskedBy(askedBy),
      if (left != null)
        left.inHours >= 1
            ? loc.settingsSecretsHoursLeft(left.inHours)
            : loc.settingsSecretsMinutesLeft(
                left.inMinutes.clamp(0, 59),
              ),
    ].join(" · ");
    return PregoGroupedRow(
      iconDot: null,
      key: ValueKey("secret-${secret.id}"),
      icon: icon,
      title: Row(
        spacing: PregoSpacing.sm,
        children: [
          Flexible(child: Text(secret.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (formTag != null) PregoTag(label: formTag),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (firstLine.isNotEmpty) Text(firstLine, style: detail),
          Text(
            [
              if (secret.alwaysAllowed)
                loc.settingsSecretsPermissionAlwaysAllow
              else
                loc.settingsSecretsPermissionAskEachRun,
              if (lastUsedAt == null)
                loc.settingsSecretsNeverUsed
              else
                loc.settingsSecretsLastUsed(context.formatTimestamp(lastUsedAt)),
            ].join(" · "),
            style: detail,
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.xs,
        children: [
          _PermissionSwitch(secret: secret, pending: pending),
          PregoAnchorMenu(
            flat: true,
            placement: PregoMenuPlacement.belowRightAligned,
            menuWidth: 260,
            entriesBuilder: () => [
              PregoMenuItem(
                key: ValueKey("secret-remove-${secret.id}"),
                title: loc.settingsSecretsRemove,
                subtitle: null,
                leadingIcon: TablerRegular.trash,
                isSelected: false,
                shortcutLabel: null,
                isDestructive: true,
                onTap: () => unawaited(_confirmRemove(context: context)),
              ),
            ],
            triggerBuilder: (context, openMenu) => PregoButtonsSolid.iconOnly(
              key: ValueKey("secret-actions-${secret.id}"),
              leadingIcon: TablerRegular.dots,
              semanticLabel: loc.settingsSecretsActions(secret.title),
              showsTooltip: true,
              hierarchy: PregoButtonsSolidHierarchy.tertiary,
              size: PregoButtonsSolidSize.sm,
              // The spinner takes the button's place while the removal is on its
              // way; the permission switch shows its own.
              isLoading: pending == SecretChange.removal,
              onPressed: pending == null ? openMenu : null,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove({required BuildContext context}) async {
    final loc = context.loc;
    final cubit = context.read<SecretsCubit>();
    final agent = secret.askedBy;
    final confirmed = await showPregoModal<bool>(
      context: context,
      title: loc.settingsSecretsRemoveTitle(secret.title),
      builder: (_) => _RemoveConfirmation(
        message: switch ((agent, secret.form)) {
          (null, _) || (_, PageSecretForm.unknown) => loc.settingsSecretsRemoveMessageNoAgent,
          (final agent?, PageSecretForm.key) => loc.settingsSecretsRemoveMessageKey(agent),
          (final agent?, PageSecretForm.usernamePassword) => loc.settingsSecretsRemoveMessageLogin(agent),
        },
      ),
    );
    if (!(confirmed ?? false) || !context.mounted) return;
    await _sendChange(
      context: context,
      send: () => cubit.remove(secretId: secret.id),
    );
  }
}

/// Sends a change, and says so when the computer could not be reached.
Future<void> _sendChange({required BuildContext context, required Future<bool> Function() send}) async {
  final alerts = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  if (await send()) return;
  alerts.show(
    title: loc.settingsSecretsChangeFailed,
    content: const PregoPopupAlertContent(),
    variant: PregoPopupAlertsNotificationsVariant.error,
  );
}

/// The secret's run permission: on for "Always allow", off for "Ask each
/// run". Its whole hit area, at least [_minTarget] square, switches it. While
/// the switch is on its way, a spinner takes its place; a failed one shows the
/// permission as it was and says why.
class const _PermissionSwitch({required final SesoriSecretSummary secret, required final SecretChange? pending})
    extends StatelessWidget {
  static const double _minTarget = 44;

  @override
  Widget build(BuildContext context) {
    final switching = pending == SecretChange.permission;
    final void Function()? toggle = pending == null
        ? () => unawaited(
            _sendChange(
              context: context,
              send: () => context.read<SecretsCubit>().setAlwaysAllowed(
                secretId: secret.id,
                alwaysAllowed: !secret.alwaysAllowed,
              ),
            ),
          )
        : null;
    return MouseRegion(
      cursor: toggle == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _minTarget, minHeight: _minTarget),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Kept in the layout while it switches, so the row doesn't move.
              Opacity(
                opacity: switching ? 0 : 1,
                child: Semantics(
                  label: context.loc.settingsSecretsAlwaysAllowSwitch(secret.title),
                  child: PregoSwitch(
                    key: ValueKey("secret-always-allow-${secret.id}"),
                    value: secret.alwaysAllowed,
                    onChanged: toggle == null ? null : (_) => toggle(),
                  ),
                ),
              ),
              if (switching)
                PregoActivityIndicator(key: ValueKey("secret-permission-saving-${secret.id}"), color: null),
            ],
          ),
        ),
      ),
    );
  }
}

/// What removing means, then Cancel and a destructive Remove that answers
/// `true`.
class const _RemoveConfirmation({required final String message}) extends StatelessWidget {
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
          Text(message, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
          const SizedBox(height: PregoSpacing.x2l),
          PregoSheetActions(
            secondary: PregoButtonsSolid(
              key: const Key("secret-remove-cancel"),
              label: loc.computersRemoveCancel,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            primary: PregoButtonsSolid(
              key: const Key("secret-remove-confirm"),
              label: loc.settingsSecretsRemove,
              hierarchy: PregoButtonsSolidHierarchy.primary,
              type: PregoButtonsSolidType.destructive,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
    );
  }
}

class const _NoSecrets() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Padding(
      key: const Key("secrets-empty"),
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          Icon(TablerRegular.shield_lock, size: 40, color: prego.colors.fgTertiary),
          const SizedBox(height: PregoSpacing.lg),
          Text(
            loc.settingsSecretsEmptyTitle,
            style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary),
          ),
          const SizedBox(height: PregoSpacing.xs),
          Text(
            loc.settingsSecretsEmptyBody,
            textAlign: TextAlign.center,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
