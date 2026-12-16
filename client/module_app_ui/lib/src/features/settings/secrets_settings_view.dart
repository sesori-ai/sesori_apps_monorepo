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
/// grouped by how long it keeps them, each with a menu to stop always
/// allowing it or remove it. Values never reach the app. Needs a
/// [SecretsCubit] above it.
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
                                    child: _SecretRow(secret: secret, busy: pending.contains(secret.id)),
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

class const _SecretRow({required final SesoriSecretSummary secret, required final bool busy}) extends StatelessWidget {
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
          if (secret.alwaysAllowed) PregoTag(label: loc.settingsSecretsAlwaysAllowed),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (firstLine.isNotEmpty) Text(firstLine, style: detail),
          Text(
            lastUsedAt == null
                ? loc.settingsSecretsNeverUsed
                : loc.settingsSecretsLastUsed(context.formatTimestamp(lastUsedAt)),
            style: detail,
          ),
        ],
      ),
      trailing: PregoAnchorMenu(
        flat: true,
        placement: PregoMenuPlacement.belowRightAligned,
        menuWidth: 260,
        entriesBuilder: () => [
          if (secret.alwaysAllowed)
            PregoMenuItem(
              key: ValueKey("secret-stop-always-allowing-${secret.id}"),
              title: loc.settingsSecretsStopAlwaysAllowing,
              subtitle: null,
              leadingIcon: TablerRegular.shield_off,
              isSelected: false,
              shortcutLabel: null,
              onTap: () => unawaited(
                _change(
                  context: context,
                  send: () => context.read<SecretsCubit>().stopAlwaysAllowing(secretId: secret.id),
                ),
              ),
            ),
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
          // The spinner takes the button's place while a change is on its way.
          isLoading: busy,
          onPressed: busy ? null : openMenu,
        ),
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
    await _change(
      context: context,
      send: () => cubit.remove(secretId: secret.id),
    );
  }

  /// Sends a change, and says so when the computer could not be reached.
  static Future<void> _change({required BuildContext context, required Future<bool> Function() send}) async {
    final alerts = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (await send()) return;
    alerts.show(
      title: loc.settingsSecretsChangeFailed,
      content: const PregoPopupAlertContent(),
      variant: PregoPopupAlertsNotificationsVariant.error,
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
