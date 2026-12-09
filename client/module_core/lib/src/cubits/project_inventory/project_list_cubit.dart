import "dart:async";

import "package:bloc/bloc.dart";

import "../../foundation/models/product_analytics/product_analytics_event.dart";
import "../../services/models/project_list_state.dart";
import "../../services/project_inventory_service.dart";

/// Presentation adapter; its route/cockpit owns the inventory service lifetime.
class ProjectListCubit({required final ProjectInventoryService _inventoryService}) extends Cubit<ProjectListState> {
  late final StreamSubscription<ProjectListState> _subscription;

  this : super(_inventoryService.state) {
    _subscription = _inventoryService.stateStream.skip(1).listen(emit);
  }

  Future<void> reconnectBridge() => _inventoryService.reconnectBridge();

  /// Reloads the projects if their last load failed.
  Future<void> refreshIfFailed() => _inventoryService.refreshIfFailed();

  void reportNeedHelpMenuOpened({required OnboardingSurface surface}) =>
      _inventoryService.reportNeedHelpMenuOpened(surface: surface);

  void reportSupportLinkOpened({required SupportChannel channel, required OnboardingSurface surface}) =>
      _inventoryService.reportSupportLinkOpened(channel: channel, surface: surface);

  void reportWhyBridgeOpened({required OnboardingSurface surface}) =>
      _inventoryService.reportWhyBridgeOpened(surface: surface);

  void reportInstallCommandCopied({
    required BridgeInstallMethod method,
    required BridgeInstallOs os,
    required OnboardingSurface surface,
  }) => _inventoryService.reportInstallCommandCopied(method: method, os: os, surface: surface);

  void reportInstallCommandShared({
    required BridgeInstallMethod method,
    required BridgeInstallOs os,
    required OnboardingSurface surface,
  }) => _inventoryService.reportInstallCommandShared(method: method, os: os, surface: surface);

  void reportRunCommandCopied({required OnboardingSurface surface}) =>
      _inventoryService.reportRunCommandCopied(surface: surface);

  void reportRunCommandShared({required OnboardingSurface surface}) =>
      _inventoryService.reportRunCommandShared(surface: surface);

  void reportDesktopLinkCopied({required OnboardingSurface surface}) =>
      _inventoryService.reportDesktopLinkCopied(surface: surface);

  void reportDesktopLinkShared({required OnboardingSurface surface}) =>
      _inventoryService.reportDesktopLinkShared(surface: surface);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
