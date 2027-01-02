import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "widgets/add_mcp_server_sheet.dart";
import "widgets/mcp_server_sign_in_sheet.dart";
import "widgets/sesori_settings_rows.dart";
import "widgets/settings_remove_confirmation.dart";
import "widgets/settings_section.dart";
import "widgets/settings_window_page.dart";

/// Vertical inset between the nav bar and the list.
const double _contentTopPadding = 10.0;

/// Settings › MCP servers: the servers the user added for the open profile's
/// agents, and the sheet that adds one. Needs an [AddedMcpServersCubit] and a
/// [BridgeIdentityCubit] above it.
class const McpServersSettingsView({
  super.key,
  required final SettingsPageChrome chrome,

  /// Adds one server to profile `profileId`; the sheet closes it.
  required final AddMcpServerCubit Function({required String profileId}) createAddCubit,

  /// Signs in again to the server `serverId`; the sheet closes it.
  required final McpServerSignInCubit Function({required String serverId}) createSignInCubit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final cubit = context.read<AddedMcpServersCubit>();
    final note = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final state = context.watch<AddedMcpServersCubit>().state;
    return SettingsChromePage(
      chrome: chrome,
      onRefresh: cubit.refresh,
      slivers: [
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.xl,
            _contentTopPadding,
            PregoSpacing.xl,
            PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverToBoxAdapter(
            child: switch (state) {
              AddedMcpServersNoProfile() => const SesoriSettingsNoProfile(),
              AddedMcpServersLoading() || AddedMcpServersFailed() || AddedMcpServersReady() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PregoSpacing.x2l,
                children: [
                  Text(loc.settingsMcpServersIntro, style: note),
                  ...switch (state) {
                    AddedMcpServersNoProfile() => const <Widget>[],
                    AddedMcpServersLoading() => [
                      PregoGroupedRows(children: [SesoriSettingsLoadingRow(title: loc.settingsMcpServersTitle)]),
                    ],
                    AddedMcpServersFailed() => [
                      PregoGroupedRows(
                        children: [
                          SesoriSettingsFailedRow(title: loc.settingsMcpServersLoadFailed, onRetry: cubit.refresh),
                        ],
                      ),
                    ],
                    AddedMcpServersReady(
                      :final profileId,
                      :final servers,
                      :final removing,
                      :final canSignInInBrowser,
                    ) =>
                      [
                        PregoButtonsSolid(
                          key: const Key("mcp-servers-add"),
                          label: loc.settingsMcpServersAdd,
                          leadingIcon: TablerRegular.plus,
                          hierarchy: PregoButtonsSolidHierarchy.secondary,
                          size: PregoButtonsSolidSize.lg,
                          fullWidth: true,
                          onPressed: () => unawaited(
                            showPregoModal<void>(
                              context: context,
                              title: loc.settingsMcpServersAddTitle,
                              builder: (_) => MultiBlocProvider(
                                providers: [
                                  // A desktop dialog opens above the page's providers.
                                  BlocProvider.value(value: context.read<BridgeIdentityCubit>()),
                                  BlocProvider(create: (_) => createAddCubit(profileId: profileId)),
                                ],
                                child: AddMcpServerSheet(canSignInInBrowser: canSignInInBrowser),
                              ),
                            ),
                          ),
                        ),
                        if (servers.isNotEmpty)
                          SettingsSection(
                            title: loc.settingsMcpServersSection,
                            child: PregoGroupedRows(
                              children: [
                                for (final server in servers)
                                  _ServerRow(
                                    key: ValueKey("mcp-server-${server.id}"),
                                    server: server,
                                    isRemoving: removing.contains(server.id),
                                    canSignInInBrowser: canSignInInBrowser,
                                    createSignInCubit: createSignInCubit,
                                  ),
                              ],
                            ),
                          ),
                      ],
                  },
                  Text(loc.settingsMcpServersFooter, style: note),
                ],
              ),
            },
          ),
        ),
      ],
    );
  }
}

class const _ServerRow({
  super.key,
  required final AddedMcpServerSummary server,
  required final bool isRemoving,

  /// Whether the computer can sign in to a server in the browser.
  required final bool canSignInInBrowser,
  required final McpServerSignInCubit Function({required String serverId}) createSignInCubit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final toolCount = server.toolCount;
    final (text, color) = switch (server.status) {
      AddedMcpServerStatus.ready => (
        [
          switch (server.users) {
            AddedMcpServerUsers.all => loc.settingsMcpServersAllAgents,
            AddedMcpServerUsers.some => loc.settingsMcpServersSomeAgents,
            AddedMcpServerUsers.none => loc.settingsMcpServersNoAgents,
            AddedMcpServerUsers.unknown => loc.settingsMcpServersStatusUnknown,
          },
          if (toolCount != null) loc.settingsMcpServersToolCount(toolCount),
        ].join(" · "),
        prego.colors.textTertiary,
      ),
      AddedMcpServerStatus.signInNeeded => (
        switch (server.signIn) {
          AddedMcpServerSignIn.key => loc.settingsMcpServersKeyRefused,
          AddedMcpServerSignIn.none when canSignInInBrowser => loc.settingsMcpServersSignInWanted,
          AddedMcpServerSignIn.none => loc.settingsMcpServersSignInAsked,
          AddedMcpServerSignIn.browser || AddedMcpServerSignIn.unknown => loc.settingsMcpServersSignInAgain,
        },
        prego.colors.textWarningPrimary,
      ),
      AddedMcpServerStatus.unknown => (loc.settingsMcpServersStatusUnknown, prego.colors.textTertiary),
    };
    final needsBrowserSignIn =
        server.status == AddedMcpServerStatus.signInNeeded &&
        switch (server.signIn) {
          AddedMcpServerSignIn.browser => true,
          AddedMcpServerSignIn.none => canSignInInBrowser,
          AddedMcpServerSignIn.key || AddedMcpServerSignIn.unknown => false,
        };
    // Beside a button, large text would break within words.
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final signInButton = PregoButtonsSolid(
      key: ValueKey("mcp-server-sign-in-${server.id}"),
      label: loc.settingsMcpServersSignIn,
      hierarchy: PregoButtonsSolidHierarchy.primary,
      size: PregoButtonsSolidSize.sm,
      onPressed: isRemoving ? null : () => _signIn(context: context),
    );
    final actions = _actions(context: context);
    return PregoGroupedRow(
      iconDot: null,
      icon: TablerRegular.plug,
      title: Text(server.name, maxLines: 3, overflow: TextOverflow.ellipsis),
      subtitle: text.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: prego.textTheme.textSm.regular.copyWith(color: color)),
                if (needsBrowserSignIn && isLargeText) signInButton,
              ],
            ),
      trailing: needsBrowserSignIn && !isLargeText
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: PregoSpacing.sm,
              children: [
                signInButton,
                actions,
              ],
            )
          : actions,
    );
  }

  /// The sheet starts signing in at once.
  void _signIn({required BuildContext context}) => unawaited(
    showPregoModal<void>(
      context: context,
      title: context.loc.mcpSignInTitle(server.name),
      builder: (_) => BlocProvider(
        create: (_) {
          final cubit = createSignInCubit(serverId: server.id);
          unawaited(cubit.signIn());
          return cubit;
        },
        child: McpServerSignInSheet(serverName: server.name, wasSignedIn: server.signIn != AddedMcpServerSignIn.none),
      ),
    ),
  );

  Widget _actions({required BuildContext context}) {
    final loc = context.loc;
    return PregoAnchorMenu(
      flat: true,
      placement: PregoMenuPlacement.belowRightAligned,
      menuWidth: 220,
      entriesBuilder: () => [
        PregoMenuItem(
          key: ValueKey("mcp-server-remove-${server.id}"),
          title: loc.settingsMcpServersRemove,
          subtitle: null,
          leadingIcon: TablerRegular.trash,
          isSelected: false,
          shortcutLabel: null,
          isDestructive: true,
          onTap: () => unawaited(_remove(context: context)),
        ),
      ],
      triggerBuilder: (context, openMenu) => PregoButtonsSolid.iconOnly(
        key: ValueKey("mcp-server-actions-${server.id}"),
        leadingIcon: TablerRegular.dots,
        semanticLabel: loc.settingsMcpServersActions(server.name),
        showsTooltip: true,
        hierarchy: PregoButtonsSolidHierarchy.tertiary,
        size: PregoButtonsSolidSize.sm,
        isLoading: isRemoving,
        onPressed: isRemoving ? null : openMenu,
      ),
    );
  }

  Future<void> _remove({required BuildContext context}) async {
    final loc = context.loc;
    final cubit = context.read<AddedMcpServersCubit>();
    final computer = cubit.computer;
    // Read now: the list may drop this row's context while the sheet is open.
    final alerts = PregoPopupAlertPresenter.of(context);
    final confirmed = await showPregoModal<bool>(
      context: context,
      title: loc.settingsMcpServersRemoveTitle(server.name),
      builder: (_) => SettingsRemoveConfirmation(
        message: switch (server.signIn) {
          AddedMcpServerSignIn.key => loc.settingsMcpServersRemoveMessageKey,
          AddedMcpServerSignIn.browser => loc.settingsMcpServersRemoveMessageBrowser,
          AddedMcpServerSignIn.none || AddedMcpServerSignIn.unknown => loc.settingsMcpServersRemoveMessage,
        },
      ),
    );
    if (!(confirmed ?? false) || await cubit.remove(computer: computer, serverId: server.id)) return;
    alerts.show(
      title: loc.settingsMcpServersRemoveFailed,
      content: const PregoPopupAlertContent(),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }
}
