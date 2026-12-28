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
import "../../l10n/app_localizations.dart";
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

  Future<void> _edit({required BuildContext context}) {
    final cubit = context.read<SecretsCubit>();
    return showPregoModal<void>(
      context: context,
      title: context.loc.settingsSecretsEditTitle,
      builder: (_) => _EditSecretSheet(secret: secret, cubit: cubit),
    );
  }

  Future<void> _setAlwaysAllowed({required BuildContext context, required bool alwaysAllowed}) {
    final cubit = context.read<SecretsCubit>();
    return _sendChange(
      alerts: PregoPopupAlertPresenter.of(context),
      loc: context.loc,
      send: () => cubit.setAlwaysAllowed(secretId: secret.id, alwaysAllowed: alwaysAllowed),
    );
  }

  Future<void> _confirmRemove({required BuildContext context}) async {
    final loc = context.loc;
    final cubit = context.read<SecretsCubit>();
    // Read now: the list may drop this row's context while the sheet is open.
    final alerts = PregoPopupAlertPresenter.of(context);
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
    if (!(confirmed ?? false)) return;
    await _sendChange(
      alerts: alerts,
      loc: loc,
      send: () => cubit.remove(secretId: secret.id),
    );
  }
}

/// Sends a change, and says so when the computer could not be reached.
Future<void> _sendChange({
  required PregoPopupAlertPresenter alerts,
  required AppLocalizations loc,
  required Future<bool> Function() send,
}) async {
  if (await send()) return;
  alerts.show(
    title: loc.settingsSecretsChangeFailed,
    content: const PregoPopupAlertContent(),
    variant: PregoPopupAlertsNotificationsVariant.error,
  );
}

/// Edits the name and note of [secret] and saves what changed. It closes once
/// that is saved, so a failed save keeps what was typed.
class const _EditSecretSheet({required final SesoriSecretSummary secret, required final SecretsCubit cubit})
    extends StatefulWidget {
  @override
  State<_EditSecretSheet> createState() => _EditSecretSheetState();
}

class _EditSecretSheetState() extends State<_EditSecretSheet> {
  final GlobalKey<FormState> _form = GlobalKey();
  late final TextEditingController _name = TextEditingController(text: widget.secret.title);
  late final TextEditingController _note = TextEditingController(text: widget.secret.note);
  bool _saving = false;
  String? _error;

  /// The new name, or null to keep the old one, as when the field is empty.
  String? get _newName {
    if (_name.text == widget.secret.title) return null;
    final name = _clean(_name.text.replaceAll(RegExp(r"[\r\n\t]+"), " "));
    return name.isEmpty || name == widget.secret.title ? null : name;
  }

  /// The new note, empty to remove it, or null to keep the old one.
  String? get _newNote {
    final old = widget.secret.note ?? "";
    if (_note.text == old) return null;
    final note = _clean(_note.text.replaceAll(RegExp(r"\r\n?"), "\n"));
    return note == old ? null : note;
  }

  /// Without the invisible characters the computer refuses, which come along
  /// with pasted text.
  String _clean(String text) => text.replaceAll(UpdateSecretRequest.hiddenCharacters, "").trim();

  String? _lengthError({required String? text, required int max}) =>
      text != null && text.length > max ? context.loc.settingsSecretsTooLong(max) : null;

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final loc = context.loc;
    final title = _newName;
    final note = _newNote;
    if (title == null && note == null) return context.pop();
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await widget.cubit.update(secretId: widget.secret.id, title: title, note: note);
    if (!mounted) return;
    final error = switch (result) {
      SecretUpdateResult.saved => null,
      SecretUpdateResult.refused => loc.settingsSecretsLabelRefused,
      SecretUpdateResult.failed => loc.settingsSecretsChangeFailed,
    };
    if (error == null) {
      // The user may have closed the sheet meanwhile; the page behind stays.
      if (ModalRoute.of(context)?.isCurrent ?? false) context.pop();
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final error = _error;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Form(
        key: _form,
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
              ],
              validator: (_) => _lengthError(text: _newName, max: UpdateSecretRequest.maxTitleLength),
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
              validator: (_) => _lengthError(text: _newNote, max: UpdateSecretRequest.maxNoteLength),
            ),
            if (error != null) ...[
              const SizedBox(height: PregoSpacing.xl),
              Text(
                error,
                key: const Key("secret-edit-error"),
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
              ),
            ],
            const SizedBox(height: PregoSpacing.x2l),
            PregoButtonsSolid(
              key: const Key("secret-edit-save"),
              label: loc.renameSave,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              isLoading: _saving,
              onPressed: _saving ? null : () => unawaited(_save()),
            ),
          ],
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
      padding: const EdgeInsetsDirectional.only(top: 80),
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
