/// The Sesori bridge plugin for the Claude Code harness.
///
/// Drives the `claude` CLI's headless stream-json protocol over stdio — the
/// same ndjson protocol the official Agent SDK speaks internally — so the
/// bridge needs no Node runtime.
///
/// The wire protocol this package implements is documented in
/// `.plan/completed/claude-code-plugin/PROTOCOL.md`, verified against Claude CLI
/// 2.1.221 and `@anthropic-ai/claude-agent-sdk@0.3.221`.
library;

export "src/api/claude_account_token_storage.dart";
export "src/api/claude_auth_status_api.dart";
export "src/api/claude_command_files_api.dart";
export "src/api/claude_launch_spec.dart";
export "src/api/claude_process_factory.dart";
export "src/api/claude_process_launch.dart";
export "src/api/claude_project_settings_api.dart";
export "src/api/claude_sesori_mcp_config_api.dart";
export "src/api/claude_sign_in_browser_api.dart";
export "src/api/claude_sign_in_return_api.dart";
export "src/api/claude_stream_client.dart";
export "src/api/claude_transcript_api.dart";
export "src/api/models/claude_backend_catalog_dto.dart";
export "src/api/models/claude_content_block_dto.dart";
export "src/api/models/claude_mcp_status_dto.dart";
export "src/api/models/claude_rate_limit_info_dto.dart";
export "src/api/models/claude_sesori_mcp_config_file.dart";
export "src/api/models/claude_side_question_response_dto.dart";
export "src/api/models/claude_stream_message.dart";
export "src/api/models/claude_subagent_meta_dto.dart";
export "src/api/models/claude_transcript_record_dto.dart";
export "src/claude_approval_registry.dart";
export "src/claude_event_dispatcher.dart";
export "src/claude_history_mapper.dart";
export "src/claude_plugin_impl.dart";
export "src/foundation/claude_login_environment.dart";
export "src/models/claude_agent_selection.dart";
export "src/models/claude_authentication_exception.dart";
export "src/models/claude_browser_challenge.dart";
export "src/models/claude_compact_metadata.dart";
export "src/models/claude_effort_level.dart";
export "src/models/claude_login_command.dart";
export "src/models/claude_message_origin_kind.dart";
export "src/models/claude_pasted_code.dart";
export "src/models/claude_permission_mode.dart";
export "src/models/claude_process_purpose.dart";
export "src/models/claude_project_credential_exception.dart";
export "src/models/claude_project_settings_exception.dart";
export "src/models/claude_rate_limit_status.dart";
export "src/models/claude_rate_limit_type.dart";
export "src/models/claude_subagent_session_id.dart";
export "src/models/claude_task_notification.dart";
export "src/models/claude_task_status.dart";
export "src/models/claude_task_type.dart";
export "src/models/claude_tool_use_result.dart";
export "src/repositories/claude_account_token_repository.dart";
export "src/repositories/claude_authentication_repository.dart";
export "src/repositories/claude_backend_catalog_repository.dart";
export "src/repositories/claude_mcp_authentication_repository.dart";
export "src/repositories/claude_mcp_login_repository.dart";
export "src/repositories/claude_session_process_repository.dart";
export "src/repositories/claude_transcript_catalog_repository.dart";
export "src/repositories/mappers/claude_content_mapper.dart";
export "src/repositories/mappers/claude_mcp_mapper.dart";
export "src/repositories/mappers/claude_side_answer_mapper.dart";
export "src/repositories/mappers/claude_task_status_mapping.dart";
export "src/repositories/models/claude_fork_result.dart";
export "src/repositories/models/claude_mcp_authentication_context.dart";
export "src/repositories/models/claude_mcp_command_exception.dart";
export "src/repositories/models/claude_rewind_point.dart";
export "src/repositories/models/claude_session_record.dart";
export "src/repositories/models/claude_transcript_record.dart";
export "src/repositories/parsers/claude_login_output_parser.dart";
export "src/repositories/trackers/claude_tool_tracker.dart";
export "src/runtime/claude_bridge_plugin.dart";
export "src/runtime/claude_plugin_descriptor.dart";
export "src/services/claude_authentication_service.dart";
export "src/services/claude_catalog_service.dart";
export "src/services/claude_mcp_authentication_service.dart";
export "src/services/claude_session_service.dart";
export "src/services/claude_weekly_allowance_service.dart";
