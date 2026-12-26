import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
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
/// grouped by how long it keeps them. A row tags a secret whose runs are
/// always allowed, and its ⋯ menu edits its name and note, sets that
/// permission or removes the secret. Values never reach the app. Needs a [SecretsCubit] above it.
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
    final note = secret.note;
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
      // The tags follow the name, and move together onto the next line when
      // they don't fit beside it, so the name never shrinks for them. With
      // very large text they wrap among themselves too.
      title: Wrap(
        spacing: PregoSpacing.sm,
        runSpacing: PregoSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(secret.title, maxLines: 3, overflow: TextOverflow.ellipsis),
          if (formTag != null || secret.alwaysAllowed)
            Wrap(
              key: ValueKey("secret-tags-${secret.id}"),
              spacing: PregoSpacing.sm,
              runSpacing: PregoSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (formTag != null) PregoTag(label: formTag, accent: null),
                // Asking each time is the default, so only the exception is tagged.
                if (secret.alwaysAllowed)
                  PregoTag(
                    key: ValueKey("secret-always-allowed-${secret.id}"),
                    icon: TablerRegular.shield_check,
                    label: loc.settingsSecretsAlwaysAllowedTag,
                    accent: prego.colors.textDonePrimary,
                  ),
              ],
            ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (note != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xs),
              child: Text(
                note,
                key: ValueKey("secret-note-${secret.id}"),
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              ),
            ),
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
        menuWidth: 280,
        entriesBuilder: () => [
          PregoMenuItem(
            key: ValueKey("secret-edit-${secret.id}"),
            title: loc.settingsSecretsEdit,
            subtitle: null,
            leadingIcon: TablerRegular.pencil,
            isSelected: false,
            shortcutLabel: null,
            onTap: () => unawaited(_edit(context: context)),
          ),
          const PregoMenuDivider(),
          for (final (alwaysAllowed, title, hint, icon) in [
            (
              true,
              loc.settingsSecretsPermissionAlwaysAllow,
              loc.settingsSecretsPermissionAlwaysAllowHint,
              TablerRegular.shield_check,
            ),
            (
              false,
              loc.settingsSecretsPermissionAskEachTime,
              loc.settingsSecretsPermissionAskEachTimeHint,
              TablerRegular.lock,
            ),
          ])
            PregoMenuItem(
              key: ValueKey("secret-permission-$alwaysAllowed-${secret.id}"),
              title: title,
              subtitle: hint,
              leadingIcon: icon,
              isSelected: secret.alwaysAllowed == alwaysAllowed,
              shortcutLabel: null,
              onTap: () {
                if (secret.alwaysAllowed == alwaysAllowed) return;
                unawaited(_setAlwaysAllowed(context: context, alwaysAllowed: alwaysAllowed));
              },
            ),
          const PregoMenuDivider(),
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
          isLoading: pending != null,
          onPressed: pending == null ? openMenu : null,
        ),
      ),
    );
  }

  /// Asks for the name and note, then saves them. An empty name keeps the one
  /// it has.
  Future<void> _edit({required BuildContext context}) async {
    final cubit = context.read<SecretsCubit>();
    final edited = await showPregoModal<_SecretLabel>(
      context: context,
      title: context.loc.settingsSecretsEditTitle,
      builder: (_) => _EditSecretSheet(secret: secret),
    );
    if (edited == null || !context.mounted) return;
    final title = edited.name.isEmpty ? secret.title : edited.name;
    final note = edited.note.isEmpty ? null : edited.note;
    if (title == secret.title && note == secret.note) return;
    await _sendChange(
      context: context,
      send: () => cubit.update(secretId: secret.id, title: title, note: note),
    );
  }

  Future<void> _setAlwaysAllowed({required BuildContext context, required bool alwaysAllowed}) {
    final cubit = context.read<SecretsCubit>();
    return _sendChange(
      context: context,
      send: () => cubit.setAlwaysAllowed(secretId: secret.id, alwaysAllowed: alwaysAllowed),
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

typedef _SecretLabel = ({String name, String note});

/// Edits the name and note of [secret]; Save answers both, trimmed.
class const _EditSecretSheet({required final SesoriSecretSummary secret}) extends StatefulWidget {
  @override
  State<_EditSecretSheet> createState() => _EditSecretSheetState();
}

class _EditSecretSheetState() extends State<_EditSecretSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.secret.title);
  late final TextEditingController _note = TextEditingController(text: widget.secret.note);

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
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
          PregoInputField(
            key: const Key("secret-edit-name"),
            controller: _name,
            label: loc.settingsSecretsNameLabel,
            autofocus: true,
            autocorrect: false,
            // A clear name is often longer than a line. It wraps, but stays one
            // line: Enter moves on, and a pasted line break becomes a space.
            maxLines: 4,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r"[\r\n]+"), replacementString: " "),
              LengthLimitingTextInputFormatter(UpdateSecretRequest.maxTitleLength),
            ],
          ),
          const SizedBox(height: PregoSpacing.xl),
          PregoInputField(
            key: const Key("secret-edit-note"),
            controller: _note,
            label: loc.settingsSecretsNoteLabel,
            hintText: loc.settingsSecretsNoteHint,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 5,
            inputFormatters: [LengthLimitingTextInputFormatter(UpdateSecretRequest.maxNoteLength)],
          ),
          const SizedBox(height: PregoSpacing.x2l),
          PregoButtonsSolid(
            key: const Key("secret-edit-save"),
            label: loc.renameSave,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.lg,
            fullWidth: true,
            onPressed: () => context.pop((name: _name.text.trim(), note: _note.text.trim())),
          ),
        ],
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
              onPressed: () => context.pop(false),
            ),
            primary: PregoButtonsSolid(
              key: const Key("secret-remove-confirm"),
              label: loc.settingsSecretsRemove,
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
