import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart" show DesktopUpdateVersion;

import "../api/desktop_instance_api.dart";
import "../api/desktop_instance_storage.dart";
import "../foundation/bridge_process_desired_state.dart";
import "../foundation/desktop_attention_preference.dart";
import "../foundation/desktop_automatic_updates.dart";
import "../foundation/desktop_side_panel_layout.dart";
import "../foundation/desktop_text_size.dart";
import "../foundation/platform/window_host.dart";

/// Layer-2 aggregate over instance coordination and persisted desktop state.
@lazySingleton
class DesktopInstanceRepository._create({
  required final DesktopInstanceApi _api,
  required final DesktopInstanceStorage _storage,
}) {
  new({required DesktopInstanceApi api, required DesktopInstanceStorage storage})
    : this._create(api: api, storage: storage);

  Stream<void> get focusRequests => _api.activationRequests;

  Future<bool> tryAcquirePrimary() => _api.tryAcquirePrimary();

  Future<bool> signalPrimary() => _api.signalPrimary();

  Future<BridgeProcessDesiredState?> readBridgeDesiredState() => _storage.readBridgeDesiredState();

  Future<void> writeBridgeDesiredState({required BridgeProcessDesiredState state}) =>
      _storage.writeBridgeDesiredState(state: state);

  Future<DesktopSidePanelLayout> readSidePanelLayout() => _storage.readSidePanelLayout();

  Future<void> writeSidePanelLayout({required DesktopSidePanelLayout layout}) =>
      _storage.writeSidePanelLayout(layout: layout);

  Future<DesktopTextSize> readTextSize() => _storage.readTextSize();

  Future<void> writeTextSize({required DesktopTextSize size}) => _storage.writeTextSize(size: size);

  Future<WindowBounds?> readWindowBounds() => _storage.readWindowBounds();

  Future<void> writeWindowBounds({required WindowBounds bounds}) => _storage.writeWindowBounds(bounds: bounds);

  Future<DesktopAttentionPreference> readAttentionPreference() => _storage.readAttentionPreference();

  Future<void> writeAttentionPreference({required DesktopAttentionPreference preference}) =>
      _storage.writeAttentionPreference(preference: preference);

  Future<DesktopUpdateVersion?> readRestartedFrom() => _storage.readRestartedFrom();

  Future<void> writeRestartedFrom({required DesktopUpdateVersion version}) =>
      _storage.writeRestartedFrom(version: version);

  Future<void> clearRestartedFrom() => _storage.clearRestartedFrom();

  Future<DesktopAutomaticUpdates> readAutomaticUpdates() => _storage.readAutomaticUpdates();

  Future<void> writeAutomaticUpdates({required DesktopAutomaticUpdates preference}) =>
      _storage.writeAutomaticUpdates(preference: preference);
}
