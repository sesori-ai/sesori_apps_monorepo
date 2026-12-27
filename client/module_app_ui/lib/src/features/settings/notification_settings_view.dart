import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "widgets/settings_section.dart";

/// Vertical inset between the nav bar and the first section.
const double _contentTopPadding = 10.0;

/// How long the OS-permission notice takes to appear or leave.
const Duration _noticeTransition = Duration(milliseconds: 250);

/// Shared mobile notification-preference view.
///
/// The notification row is an optional settings capability and is injected
/// only by the mobile shell. The screen still lives here so its presentation
/// remains part of the shared settings slice rather than a second shell copy.
class const NotificationSettingsView({
  super.key,
  required final Widget? connectionBanner,
  required final VoidCallback onClose,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final state = context.watch<NotificationPreferencesCubit>().state;
    final permission = context.watch<NotificationPermissionCubit>().state;

    return PregoGlassScaffold(
      title: loc.settingsNotificationsTitle,
      titleMode: PregoTopNavigationTitleMode.inline,
      banner: connectionBanner,
      actions: [
        PregoButtonsIconGlass(
          icon: TablerRegular.x,
          semanticLabel: loc.settingsClose,
          onPressed: onClose,
        ),
      ],
      slivers: [
        // Grows and fades in or out, so the preferences below slide instead
        // of jumping when the permission changes on resume.
        SliverToBoxAdapter(
          child: PregoAnimatedSize(
            duration: _noticeTransition,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: _noticeTransition,
              child: permission == NotificationPermission.denied
                  ? const Padding(
                      key: Key("notification_permission_off_slot"),
                      padding: EdgeInsetsDirectional.only(
                        start: PregoSpacing.xl,
                        end: PregoSpacing.xl,
                        top: _contentTopPadding,
                      ),
                      child: _NotificationPermissionOffNotice(),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PregoSpacing.xl,
              vertical: _contentTopPadding,
            ),
            child: switch (state) {
              NotificationPreferencesLoading() => const Padding(
                padding: EdgeInsetsDirectional.only(top: PregoSpacing.x4l),
                child: Center(child: PregoActivityIndicator(color: null)),
              ),
              NotificationPreferencesAccountUnavailable() => const _NotificationPreferencesUnavailable(),
              NotificationPreferencesLoadFailed() => const _NotificationPreferencesFailure(),
              NotificationPreferencesLoaded(
                :final preferences,
                :final updatingCategories,
                :final inboxThreshold,
                :final updatingInboxThreshold,
              ) =>
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SettingsSection(
                      title: loc.notificationSectionSesori,
                      child: PregoGroupedRows(
                        children: [
                          _InboxThresholdRow(threshold: inboxThreshold, isUpdating: updatingInboxThreshold),
                          _NotificationToggleRow(
                            category: NotificationCategory.agentRequested,
                            title: loc.notificationAgentRequested,
                            subtitle: loc.notificationAgentRequestedDescription,
                            preferences: preferences,
                            updatingCategories: updatingCategories,
                          ),
                          _NotificationToggleRow(
                            category: NotificationCategory.agentUrgent,
                            title: loc.notificationAgentUrgent,
                            subtitle: loc.notificationAgentUrgentDescription,
                            preferences: preferences,
                            updatingCategories: updatingCategories,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: PregoSpacing.xl),
                    SettingsSection(
                      title: loc.notificationSectionAi,
                      child: PregoGroupedRows(
                        children: [
                          _NotificationToggleRow(
                            category: NotificationCategory.aiInteraction,
                            title: loc.notificationCategoryAiInteraction,
                            subtitle: loc.notificationCategoryAiInteractionDescription,
                            preferences: preferences,
                            updatingCategories: updatingCategories,
                          ),
                          _NotificationToggleRow(
                            category: NotificationCategory.connectionStatus,
                            title: loc.notificationCategoryConnectionStatus,
                            subtitle: loc.notificationCategoryConnectionStatusDescription,
                            preferences: preferences,
                            updatingCategories: updatingCategories,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: PregoSpacing.xl),
                    SettingsSection(
                      title: loc.notificationSectionSystem,
                      child: PregoGroupedRows(
                        children: [
                          // The Figma System section renders this row title-only.
                          _NotificationToggleRow(
                            category: NotificationCategory.systemUpdate,
                            title: loc.notificationCategorySystemUpdate,
                            subtitle: null,
                            preferences: preferences,
                            updatingCategories: updatingCategories,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            },
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.paddingOf(context).bottom + PregoSpacing.xl),
        ),
      ],
      titleLeading: null,
      titleKeptSuffix: null,
    );
  }
}

class const _NotificationPreferencesUnavailable() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PregoGroupedNoticeRow(
      icon: TablerRegular.info_circle,
      title: Text(context.loc.notificationPreferencesUnavailableTitle),
      subtitle: Text(context.loc.notificationPreferencesUnavailableDescription),
    );
  }
}

/// Shown only while the OS blocks Sesori's notifications; leaves the choice to
/// the user.
class const _NotificationPermissionOffNotice() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return PregoGroupedNoticeRow(
      key: const Key("notification_permission_off"),
      icon: TablerRegular.bell_off,
      title: Text(loc.notificationPermissionOffTitle),
      subtitle: Text(loc.notificationPermissionOffDescription),
      trailing: PregoButtonsSolid(
        key: const Key("notification_permission_open_settings"),
        label: loc.notificationPermissionOpenSettings,
        hierarchy: PregoButtonsSolidHierarchy.tertiary,
        size: PregoButtonsSolidSize.sm,
        onPressed: () => unawaited(context.read<NotificationPermissionCubit>().openSettings()),
      ),
    );
  }
}

class const _NotificationPreferencesFailure() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PregoGroupedNoticeRow(
      icon: TablerRegular.alert_triangle,
      title: Text(context.loc.notificationPreferencesLoadFailedTitle),
      subtitle: Text(context.loc.notificationPreferencesLoadFailedDescription),
      trailing: PregoButtonsSolid(
        key: const Key("notification_preferences_retry"),
        label: context.loc.notificationPreferencesRetry,
        hierarchy: PregoButtonsSolidHierarchy.tertiary,
        size: PregoButtonsSolidSize.sm,
        onPressed: context.read<NotificationPreferencesCubit>().retry,
      ),
    );
  }
}

class const _NotificationToggleRow({
  required final NotificationCategory category,
  required final String title,
  required final String? subtitle,
  required final Map<NotificationCategory, bool> preferences,
  required final Set<NotificationCategory> updatingCategories,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final enabled = preferences[category] ?? true;
    final isUpdating = updatingCategories.contains(category);
    void toggle({required bool enabled}) {
      context.read<NotificationPreferencesCubit>().toggle(category, enabled: enabled);
    }

    final trailing = isUpdating
        ? Semantics(
            label: context.loc.notificationPreferenceUpdating,
            child: SizedBox(
              key: ValueKey("notification_preference_loading_${category.name}"),
              width: context.prego.spacing.spacing16,
              child: const Center(
                child: PregoActivityIndicator(color: null),
              ),
            ),
          )
        : PregoSwitch(
            key: ValueKey("notification_preference_switch_${category.name}"),
            value: enabled,
            onChanged: (enabled) => toggle(enabled: enabled),
          );

    // Merged so assistive tech announces one labelled toggle (title,
    // description, state) instead of an unlabelled switch beside plain text.
    return MergeSemantics(
      child: PregoGroupedRow(
        iconDot: null,
        title: Text(title),
        subtitle: subtitle != null ? Text(subtitle) : null,
        trailing: trailing,
        onTap: isUpdating ? null : () => toggle(enabled: !enabled),
      ),
    );
  }
}

/// Opens the priority picker for question pages and To-dos; shows the current
/// choice as its subtitle.
class const _InboxThresholdRow({
  required final NotificationInboxThreshold threshold,
  required final bool isUpdating,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.read<NotificationPreferencesCubit>();
    final label = _inboxThresholdChoices(loc: loc).where((choice) => choice.threshold == threshold).firstOrNull?.label;

    return MergeSemantics(
      child: PregoGroupedRow(
        iconDot: null,
        key: const Key("notification_inbox_threshold"),
        title: Text(loc.notificationInboxThreshold),
        subtitle: label != null ? Text(label) : null,
        trailing: isUpdating
            ? Semantics(
                label: loc.notificationPreferenceUpdating,
                child: SizedBox(
                  key: const Key("notification_inbox_threshold_loading"),
                  width: context.prego.spacing.spacing16,
                  child: const Center(child: PregoActivityIndicator(color: null)),
                ),
              )
            : const Icon(TablerRegular.chevron_right),
        onTap: isUpdating
            ? null
            : () => unawaited(
                showPregoBottomSheet<void>(
                  context: context,
                  title: loc.notificationInboxThreshold,
                  subtitle: loc.notificationInboxThresholdSheetSubtitle,
                  builder: (sheetContext) => _InboxThresholdOptions(
                    selected: threshold,
                    onSelected: (choice) {
                      Navigator.of(sheetContext).pop();
                      unawaited(cubit.selectInboxThreshold(threshold: choice));
                    },
                  ),
                ),
              ),
      ),
    );
  }
}

class const _InboxThresholdOptions({
  required final NotificationInboxThreshold selected,
  required final ValueChanged<NotificationInboxThreshold> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: RadioGroup<NotificationInboxThreshold>(
        groupValue: selected,
        onChanged: (choice) {
          if (choice != null) onSelected(choice);
        },
        child: PregoGroupedRows(
          children: [
            for (final (:threshold, :label) in _inboxThresholdChoices(loc: loc))
              MergeSemantics(
                child: PregoGroupedRow(
                  iconDot: null,
                  key: Key("notification_inbox_threshold_${threshold.name}"),
                  title: Text(label),
                  subtitle: threshold == NotificationInboxThreshold.high
                      ? Text(loc.notificationInboxThresholdDefault)
                      : null,
                  trailing: Radio<NotificationInboxThreshold>(
                    value: threshold,
                    activeColor: context.prego.colors.fgBrandPrimary,
                  ),
                  onTap: () => onSelected(threshold),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The thresholds the app offers, in order. A threshold from a newer server
/// is not among them, so no choice shows as selected.
List<({NotificationInboxThreshold threshold, String label})> _inboxThresholdChoices({
  required AppLocalizations loc,
}) => [
  (threshold: NotificationInboxThreshold.off, label: loc.notificationInboxThresholdOff),
  (threshold: NotificationInboxThreshold.urgent, label: loc.notificationInboxThresholdUrgent),
  (threshold: NotificationInboxThreshold.high, label: loc.notificationInboxThresholdHigh),
  (threshold: NotificationInboxThreshold.normal, label: loc.notificationInboxThresholdNormal),
  (threshold: NotificationInboxThreshold.all, label: loc.notificationInboxThresholdAll),
];
