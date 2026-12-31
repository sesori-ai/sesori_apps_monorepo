// Cursor backend for the Sesori bridge.
//
// Drives `cursor-agent acp` over the generic ACP machinery (acp_plugin),
// adding Cursor's `cursor/*` extensions and its configOptions model picker.
export "package:acp_plugin/acp_plugin.dart" show defaultAcpProcessFactory;

export "src/api/cursor_acp_api.dart";
export "src/api/cursor_session_storage_api.dart";
export "src/cursor_approval_registry.dart";
export "src/cursor_binary.dart";
export "src/cursor_event_mapper.dart";
export "src/cursor_plugin_impl.dart";
export "src/repositories/cursor_sesori_server_name_repository.dart";
export "src/repositories/cursor_session_storage_repository.dart";
export "src/repositories/cursor_workspace_trust_repository.dart";
// Plugin-lifecycle entry point: the const descriptor the bridge registers.
export "src/runtime/cursor_plugin_descriptor.dart";
export "src/runtime/cursor_runtime_manifest.dart";
export "src/services/cursor_session_cleanup_service.dart";
export "src/services/cursor_workspace_trust_service.dart";
