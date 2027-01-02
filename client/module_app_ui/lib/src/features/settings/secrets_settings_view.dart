import "dart:async";
import "dart:math" as math;

import "package:clock/clock.dart";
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
import "../../widgets/choice_row.dart";
import "../../widgets/facts_box.dart";
import "../../widgets/minute_builder.dart";
import "../../widgets/secret_input.dart";
import "../sesori/secret_time_sheet.dart";
import "widgets/sesori_settings_rows.dart";
import "widgets/settings_remove_confirmation.dart";
import "widgets/settings_section.dart";
import "widgets/settings_window_page.dart";

/// Vertical inset between the nav bar and the list.
const double _contentTopPadding = 10.0;

/// Settings › Secrets: the keys and logins the computer keeps for agents,
/// grouped by how long it keeps them. A row tags whether its runs ask, and a
/// tap opens the secret in full, where the user changes that, edits its name
/// and note or removes it. Values never reach the app. Needs a
/// [SecretsCubit] and a [BridgeIdentityCubit] above it.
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
                    children: [
                      SesoriSettingsFailedRow(
                        title: loc.settingsSecretsLoadFailed,
                        onRetry: context.read<SecretsCubit>().refresh,
                      ),
                    ],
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: PregoSpacing.md,
                              children: [
                                PregoGroupedRows(
                                  children: [
                                    for (final (index, secret) in group.indexed)
                                      PregoGroupedRowPosition(
                                        isLast: index == group.length - 1,
                                        child: _SecretRow(secret: secret, pending: pending[secret.id]),
                                      ),
                                  ],
                                ),
                                if (persistent && watchComputerPlatform(context: context) == BridgePlatform.linux)
                                  Text(loc.secretStorageLinux, style: secondary),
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
    final prego = context.prego;
    final note = secret.note;
    return PregoGroupedRow(
      iconDot: null,
      key: ValueKey("secret-${secret.id}"),
      icon: switch (secret.form) {
        PageSecretForm.key => TablerRegular.key,
        PageSecretForm.usernamePassword => TablerRegular.user,
        PageSecretForm.unknown => TablerRegular.lock,
      },
      title: Text(
        secret.title,
        // At large text sizes one line cuts names until they look the same.
        maxLines: MediaQuery.textScalerOf(context).scale(10) > 13 ? 2 : 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.xs,
        children: [
          if (note != null)
            Text(
              note,
              key: ValueKey("secret-note-${secret.id}"),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
          MinuteBuilder(
            builder: ({required context, required now}) => _PermissionTag(
              permission: secretPermissionNow(secret: secret, now: now),
            ),
          ),
        ],
      ),
      trailing: pending == null ? const Icon(TablerRegular.chevron_right) : const PregoActivityIndicator(color: null),
      onTap: () => unawaited(_showSecret(context: context, secretId: secret.id)),
    );
  }
}

/// Whether a secret's runs ask, are allowed for a time or always, at a glance.
class const _PermissionTag({required final SecretPermissionNow permission}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final colors = context.prego.colors;
    return switch (permission) {
      SecretAlwaysAllowedNow() => PregoTag(
        icon: TablerRegular.shield_check,
        label: loc.settingsSecretsAlwaysAllowedTag,
        accent: colors.textDonePrimary,
      ),
      final SecretAllowedForTimeNow time => PregoTag(
        icon: TablerRegular.clock,
        label: loc.settingsSecretsUntilTag(context.formatTimeOrDate(time.lastUntil)),
        accent: colors.textBrandSecondary,
      ),
      SecretAsksNow() => PregoTag(
        icon: TablerRegular.lock,
        label: loc.settingsSecretsAsksEachTimeTag,
        accent: null,
      ),
      SecretPermissionUnknownNow() => const SizedBox.shrink(),
    };
  }
}

/// Opens [secretId] in full, following the list while it is open.
Future<void> _showSecret({required BuildContext context, required String secretId}) {
  final cubit = context.read<SecretsCubit>();
  return showPregoModal<void>(
    context: context,
    title: context.loc.settingsSecretsDetailsTitle,
    builder: (_) => BlocProvider<SecretsCubit>.value(
      value: cubit,
      child: _SecretDetails(secretId: secretId),
    ),
  );
}

/// Where [_SecretDetails] finds its secret, and the change on its way for it.
({SesoriSecretSummary secret, SecretChange? pending})? _find({required SecretsState state, required String secretId}) {
  switch (state) {
    case SecretsReady(:final secrets, :final pending):
      for (final secret in secrets) {
        if (secret.id == secretId) return (secret: secret, pending: pending[secretId]);
      }
      return null;
    case SecretsLoading() || SecretsNeedBridgeUpdate() || SecretsFailed():
      return null;
  }
}

/// One secret in full: its name and note, which runs with it ask, who may use
/// it, and the ways to edit and remove it. It closes once the secret is gone
/// or the app shows another computer.
class const _SecretDetails({required final String secretId}) extends StatefulWidget {
  @override
  State<_SecretDetails> createState() => _SecretDetailsState();
}

class _SecretDetailsState() extends State<_SecretDetails> {
  /// As last listed, so the sheet stays whole while it slides away.
  SesoriSecretSummary? _last;

  @override
  Widget build(BuildContext context) {
    final found = _find(state: context.watch<SecretsCubit>().state, secretId: widget.secretId);
    final secret = _last = found?.secret ?? _last;
    return BlocListener<SecretsCubit, SecretsState>(
      listenWhen: (_, state) => _find(state: state, secretId: widget.secretId) == null,
      listener: (context, _) {
        final route = ModalRoute.of(context);
        // Another sheet may stand on top, so not a pop.
        if (route != null && route.isActive) route.navigator?.removeRoute(route);
      },
      child: secret == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
              child: MinuteBuilder(
                builder: ({required context, required now}) => _SecretDetailsBody(
                  secret: secret,
                  pending: found?.pending,
                  permission: secretPermissionNow(secret: secret, now: now),
                  now: now,
                ),
              ),
            ),
    );
  }
}

class const _SecretDetailsBody({
  required final SesoriSecretSummary secret,
  required final SecretChange? pending,
  required final SecretPermissionNow permission,
  required final DateTime now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final note = secret.note;
    final idle = pending == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PregoSpacing.xl,
      children: [
        PregoReadableSelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PregoSpacing.xs,
            children: [
              Text(secret.title, style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary)),
              if (note != null)
                Text(note, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
            ],
          ),
        ),
        SettingsSection(
          title: loc.settingsSecretsPermissionSection,
          child: AnimatedSize(
            duration: prefersReducedMotion(context) ? Duration.zero : const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: PregoGroupedRows(children: _permissionRows(context: context)),
          ),
        ),
        PregoReadableSelectionArea(
          child: FactsBox(facts: _facts(context: context), labelWidth: 112),
        ),
        Wrap(
          spacing: PregoSpacing.md,
          runSpacing: PregoSpacing.md,
          children: [
            PregoButtonsSolid(
              key: ValueKey("secret-edit-${secret.id}"),
              label: loc.settingsSecretsEdit,
              leadingIcon: TablerRegular.pencil,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.md,
              onPressed: idle ? () => unawaited(_edit(context: context)) : null,
            ),
            PregoButtonsSolid(
              key: ValueKey("secret-remove-${secret.id}"),
              label: loc.settingsSecretsRemove,
              leadingIcon: TablerRegular.trash,
              hierarchy: PregoButtonsSolidHierarchy.tertiary,
              type: PregoButtonsSolidType.destructive,
              size: PregoButtonsSolidSize.md,
              isLoading: pending == SecretChange.removal,
              onPressed: idle ? () => unawaited(_confirmRemove(context: context)) : null,
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _permissionRows({required BuildContext context}) {
    final loc = context.loc;
    final prego = context.prego;
    final idle = pending == null;
    final permission = this.permission;
    // A time that ended yesterday is no news any more.
    final endedAt = switch (permission) {
      SecretAsksNow(:final endedAt?)
          when now.difference(DateTime.fromMillisecondsSinceEpoch(endedAt)) < const Duration(days: 1) =>
        endedAt,
      SecretAsksNow() || SecretAllowedForTimeNow() || SecretAlwaysAllowedNow() || SecretPermissionUnknownNow() => null,
    };
    ChoiceRow choice({
      required String key,
      required String title,
      required Widget subtitle,
      required bool selected,
      required Widget? action,
      required void Function() onTap,
    }) => ChoiceRow(
      key: ValueKey("secret-permission-$key-${secret.id}"),
      title: title,
      subtitle: subtitle,
      selected: selected,
      action: action,
      busy: selected && pending == SecretChange.permission,
      onTap: idle ? onTap : null,
    );
    return [
      if (endedAt != null)
        PregoGroupedRow(
          key: ValueKey("secret-time-ended-${secret.id}"),
          iconDot: null,
          icon: TablerRegular.clock,
          title: Text(loc.settingsSecretsTimeEnded(context.formatTimeOfDay(endedAt))),
          subtitle: Text(loc.settingsSecretsTimeEndedHint),
          trailing: null,
        ),
      choice(
        key: "ask",
        title: loc.settingsSecretsPermissionAskEachTime,
        subtitle: Text(loc.settingsSecretsPermissionAskEachTimeHint),
        selected: permission is SecretAsksNow,
        action: null,
        onTap: () {
          if (permission is SecretAsksNow) return;
          unawaited(_setAlwaysAllowed(context: context, alwaysAllowed: false));
        },
      ),
      // An older bridge knows no times, and a secret about to be deleted has none left.
      if (secret.permission != null && secretTimeChoices(deletedAt: secret.expiresAt, now: now).isNotEmpty)
        choice(
          key: "time",
          title: loc.sesoriApprovalAllowForATime,
          subtitle: switch (permission) {
            SecretAllowedForTimeNow(:final untilForAll?) => Text(_timeLeft(until: untilForAll, loc: loc)),
            SecretAllowedForTimeNow(:final times) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final time in times) Text("${time.agentName} · ${_timeLeft(until: time.until, loc: loc)}"),
              ],
            ),
            SecretAsksNow() ||
            SecretAlwaysAllowedNow() ||
            SecretPermissionUnknownNow() => Text(loc.settingsSecretsPermissionForTimeHint),
          },
          selected: permission is SecretAllowedForTimeNow,
          action: permission is SecretAllowedForTimeNow
              ? Text(
                  loc.settingsSecretsPermissionChange,
                  style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textBrandSecondary),
                )
              : null,
          onTap: () => unawaited(_allowForTime(context: context)),
        ),
      choice(
        key: "always",
        title: loc.settingsSecretsPermissionAlwaysAllow,
        subtitle: Text(loc.settingsSecretsPermissionAlwaysAllowHint),
        selected: permission is SecretAlwaysAllowedNow,
        action: null,
        onTap: () {
          if (permission is SecretAlwaysAllowedNow) return;
          unawaited(_setAlwaysAllowed(context: context, alwaysAllowed: true));
        },
      ),
    ];
  }

  List<(String, String)> _facts({required BuildContext context}) {
    final loc = context.loc;
    final agents = _agentNames(loc: loc);
    final askedBy = secret.askedBy;
    final lastUsedAt = secret.lastUsedAt;
    final expiresAt = secret.expiresAt;
    return [
      if (agents != null)
        (loc.settingsSecretsFactUsableBy, agents)
      else if (askedBy != null)
        (loc.settingsSecretsFactAskedBy, askedBy),
      ...switch (secret.form) {
        PageSecretForm.key => [(loc.settingsSecretsFactType, loc.sesoriSecretFormKey)],
        PageSecretForm.usernamePassword => [(loc.settingsSecretsFactType, loc.sesoriSecretFormLogin)],
        PageSecretForm.unknown => const [],
      },
      (
        loc.settingsSecretsFactLastUsed,
        lastUsedAt == null ? loc.settingsSecretsFactNeverUsed : context.formatTimestamp(lastUsedAt),
      ),
      (
        loc.settingsSecretsFactDeleted,
        expiresAt == null
            ? loc.settingsSecretsFactDeletedByUser
            : loc.settingsSecretsFactDeletedIn(
                secretTimeLabel(
                  time: Duration(
                    minutes: math.max(1, DateTime.fromMillisecondsSinceEpoch(expiresAt).difference(now).inMinutes),
                  ),
                  loc: loc,
                ),
              ),
      ),
    ];
  }

  /// Everyone who may use the secret: "Orders, Website and Sesori"; null when
  /// the bridge doesn't say.
  String? _agentNames({required AppLocalizations loc}) => switch (secret.usableBy) {
    null || [] => null,
    [final only] => only,
    [...final first, final last] => loc.settingsSecretsAgents(first.join(", "), last),
  };

  /// "Until 18:40 today, 2h 10m left", to the nearest minute: a time of 4 hours
  /// reads "4h left" right after it was picked, also when the computer's clock
  /// is a few seconds off. The last minute reads "1m left" to its end.
  String _timeLeft({required int until, required AppLocalizations loc}) {
    final end = DateTime.fromMillisecondsSinceEpoch(until);
    final left = Duration(minutes: math.max(1, (end.difference(now).inSeconds / 60).round()));
    final label = secretUntilLabel(until: end, now: now, loc: loc);
    final minutes = left.inMinutes.remainder(60);
    if (left.inDays > 0) return loc.settingsSecretsTimeLeftDays(label, left.inDays, left.inHours.remainder(24));
    if (left.inHours > 0) return loc.settingsSecretsTimeLeftHours(label, left.inHours, minutes);
    return loc.settingsSecretsTimeLeftMinutes(label, minutes);
  }

  Future<void> _allowForTime({required BuildContext context}) async {
    final loc = context.loc;
    final cubit = context.read<SecretsCubit>();
    // Read now: the details may close while the times are open.
    final computer = cubit.computer;
    final alerts = PregoPopupAlertPresenter.of(context);
    final agents = _agentNames(loc: loc);
    final openedAt = clock.now();
    final longest = openedAt.add(const Duration(seconds: AllowSecretForTimeRequest.maxSeconds));
    final choices = secretTimeChoices(deletedAt: secret.expiresAt, now: openedAt);
    if (choices.isEmpty) return;
    final time = await showSecretTimeSheet(
      context: context,
      choices: choices,
      covers: agents == null ? null : loc.settingsSecretsTimeCovers(agents),
      latestEnd: switch (secret.expiresAt) {
        final expiresAt? when expiresAt < longest.millisecondsSinceEpoch => DateTime.fromMillisecondsSinceEpoch(
          expiresAt,
        ),
        _ => longest,
      },
    );
    if (time == null) return;
    await _sendChange(
      alerts: alerts,
      loc: loc,
      send: () => cubit.allowForTime(computer: computer, secretId: secret.id, time: time),
    );
  }

  Future<void> _edit({required BuildContext context}) {
    final cubit = context.read<SecretsCubit>();
    final computer = cubit.computer;
    return showPregoModal<void>(
      context: context,
      title: context.loc.settingsSecretsEditTitle,
      builder: (_) => _EditSecretSheet(secret: secret, cubit: cubit, computer: computer),
    );
  }

  Future<void> _setAlwaysAllowed({required BuildContext context, required bool alwaysAllowed}) {
    final cubit = context.read<SecretsCubit>();
    final computer = cubit.computer;
    return _sendChange(
      alerts: PregoPopupAlertPresenter.of(context),
      loc: context.loc,
      send: () => cubit.setAlwaysAllowed(computer: computer, secretId: secret.id, alwaysAllowed: alwaysAllowed),
    );
  }

  Future<void> _confirmRemove({required BuildContext context}) async {
    final loc = context.loc;
    final cubit = context.read<SecretsCubit>();
    final computer = cubit.computer;
    // Read now: the list may drop this row's context while the sheet is open.
    final alerts = PregoPopupAlertPresenter.of(context);
    final agent = secret.askedBy;
    final confirmed = await showPregoModal<bool>(
      context: context,
      title: loc.settingsSecretsRemoveTitle(secret.title),
      builder: (_) => SettingsRemoveConfirmation(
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
      send: () => cubit.remove(computer: computer, secretId: secret.id),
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
class const _EditSecretSheet({
  required final SesoriSecretSummary secret,
  required final SecretsCubit cubit,
  required final OnlyComputer computer,
}) extends StatefulWidget {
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
    final result = await widget.cubit.update(
      computer: widget.computer,
      secretId: widget.secret.id,
      title: title,
      note: note,
    );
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
