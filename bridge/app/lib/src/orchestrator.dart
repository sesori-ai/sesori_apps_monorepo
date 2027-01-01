import "dart:async";
import "dart:convert";
import "dart:io" show Directory, FileSystemEntity, FileSystemEntityType, InternetAddress, Platform;
import "dart:math";
import "dart:typed_data";

import "package:clock/clock.dart";
import "package:collection/collection.dart" show ListEquality, SetEquality;
import "package:crypto/crypto.dart" show sha256;
import "package:cryptography/cryptography.dart";
import "package:http/http.dart" as http;
import "package:meta/meta.dart" show visibleForTesting;
import "package:path/path.dart" as p;
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolGroup, SesoriToolGroupId;
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart";

import "api/added_mcp_client.dart";
import "api/added_mcp_sign_in_api.dart";
import "api/archived_session_storage.dart";
import "api/attachment_spill_storage.dart";
import "api/database/daos/accepted_prompts_dao.dart";
import "api/database/daos/added_mcp_server_dao.dart";
import "api/database/daos/agent_pages_dao.dart";
import "api/database/daos/harness_account_dao.dart";
import "api/database/daos/new_session_defaults_dao.dart";
import "api/database/daos/one_off_task_dao.dart";
import "api/database/daos/persistent_secret_dao.dart";
import "api/database/daos/scheduled_task_dao.dart";
import "api/database/daos/sesori_agent_worktree_dao.dart";
import "api/database/daos/sesori_duty_dao.dart";
import "api/database/daos/sesori_question_page_dao.dart";
import "api/database/daos/sesori_todo_dao.dart";
import "api/database/daos/sesori_tool_record_dao.dart";
import "api/database/daos/session_continuation_dao.dart";
import "api/database/daos/session_interruption_dao.dart";
import "api/database/daos/session_options_cache_dao.dart";
import "api/database/daos/session_wake_up_dao.dart";
import "api/database/daos/side_chat_dao.dart";
import "api/database/daos/waiting_prompts_dao.dart";
import "api/database/database.dart";
import "api/database/history/chat_history_database.dart";
import "api/disk_space_api.dart";
import "api/drive_roots_api.dart";
import "api/filesystem_api.dart";
import "api/git_cli_api.dart";
import "api/os_secret_storage_api.dart";
import "api/sesori_server_api.dart";
import "api/shell_command_api.dart";
import "auth/access_token_provider.dart";
import "auth/bridge_registration_service.dart";
import "auth/device_key_directory_repository.dart";
import "auth/token_refresh_exception.dart";
import "auth/token_refresher.dart";
import "control/control_status_notifier.dart";
import "foundation/filesystem_permission_validator.dart";
import "foundation/gated_folders.dart";
import "foundation/key_exchange.dart";
import "foundation/local_time_zone.dart";
import "foundation/process_runner.dart";
import "foundation/process_runner_command_executor.dart";
import "foundation/relay_client.dart";
import "foundation/relay_plaintext_codec.dart";
import "foundation/sesori_mcp_server.dart";
import "foundation/streaming_process_runner.dart";
import "listeners/added_mcp_sign_in_todo_listener.dart";
import "listeners/agent_outage_listener.dart";
import "listeners/agent_question_guard_listener.dart";
import "listeners/chat_history_activity_listener.dart";
import "listeners/chat_history_listener.dart";
import "listeners/chat_search_listener.dart";
import "listeners/check_in_timer_listener.dart";
import "listeners/declined_form_listener.dart";
import "listeners/desktop_update_restart_poll_listener.dart";
import "listeners/first_session_turn_listener.dart";
import "listeners/harness_account_removal_listener.dart";
import "listeners/harness_accounts_listener.dart";
import "listeners/inbox_action_decision_listener.dart";
import "listeners/interrupted_turn_listener.dart";
import "listeners/kept_prompt_removal_listener.dart";
import "listeners/low_disk_space_timer_listener.dart";
import "listeners/mcp_sign_in_todo_listener.dart";
import "listeners/missing_tools_listener.dart";
import "listeners/one_off_task_timer_listener.dart";
import "listeners/plugin_catalog_hydration_listener.dart";
import "listeners/plugin_event_listener.dart";
import "listeners/refused_turn_listener.dart";
import "listeners/running_turn_listener.dart";
import "listeners/scheduled_task_timer_listener.dart";
import "listeners/secret_expiry_listener.dart";
import "listeners/secret_run_answer_listener.dart";
import "listeners/sesori_delivery_listener.dart";
import "listeners/sesori_skill_bundle_listener.dart";
import "listeners/session_binding_commit_listener.dart";
import "listeners/session_continuation_listener.dart";
import "listeners/session_mutation_listener.dart";
import "listeners/session_options_changed_refresh_listener.dart";
import "listeners/session_options_creation_refresh_listener.dart";
import "listeners/session_wake_up_timer_listener.dart";
import "listeners/sign_in_recheck_listener.dart";
import "listeners/tool_approval_filing_listener.dart";
import "listeners/tool_approval_settlement_listener.dart";
import "listeners/unreachable_agent_listener.dart";
import "listeners/viewed_session_plugin_warmup_listener.dart";
import "listeners/work_link_pull_request_listener.dart";
import "models/bridge_config.dart";
import "push/inbox_handled_push_listener.dart";
import "push/inbox_push_listener.dart";
import "push/interaction_push_listener.dart";
import "push/maintenance_push_listener.dart";
import "push/push_dispatcher.dart";
import "push/push_notification_client.dart";
import "push/push_notification_content_builder.dart";
import "push/push_session_state_tracker.dart";
import "push/scheduled_task_failure_push_listener.dart";
import "repositories/accepted_prompts_repository.dart";
import "repositories/added_mcp_connection_repository.dart";
import "repositories/added_mcp_server_repository.dart";
import "repositories/added_mcp_sign_in_repository.dart";
import "repositories/agent_approval_repository.dart";
import "repositories/agent_outage_repository.dart";
import "repositories/agent_page_repository.dart";
import "repositories/agent_repository.dart";
import "repositories/agent_worktree_repository.dart";
import "repositories/attachment_thumbnail_builder.dart";
import "repositories/bridge_settings_repository.dart";
import "repositories/catalog_import_repository.dart";
import "repositories/chat_history_repository.dart";
import "repositories/chat_search_repository.dart";
import "repositories/disk_space_repository.dart";
import "repositories/duty_repository.dart";
import "repositories/duty_state_repository.dart";
import "repositories/ephemeral_secret_repository.dart";
import "repositories/external_action_repository.dart";
import "repositories/filesystem_repository.dart";
import "repositories/form_repository.dart";
import "repositories/harness_account_repository.dart";
import "repositories/harness_handoff_repository.dart";
import "repositories/health_repository.dart";
import "repositories/home_folder_access_repository.dart";
import "repositories/inbox_relay_repository.dart";
import "repositories/kept_notice_repository.dart";
import "repositories/known_project_folder_repository.dart";
import "repositories/learning_repository.dart";
import "repositories/mappers/agent_page_mapper.dart";
import "repositories/mappers/plugin_message_mapper.dart";
import "repositories/mappers/session_event_mapper.dart";
import "repositories/mappers/session_transcript_markdown_builder.dart";
import "repositories/mcp_repository.dart";
import "repositories/models/agent_approval.dart";
import "repositories/models/agent_page.dart";
import "repositories/models/normalized_bridge_event.dart";
import "repositories/models/sesori_tool_group_ids.dart";
import "repositories/network_reachability_repository.dart";
import "repositories/new_session_defaults_repository.dart";
import "repositories/one_off_task_repository.dart";
import "repositories/pending_interaction_support.dart";
import "repositories/permission_repository.dart";
import "repositories/persistent_secret_repository.dart";
import "repositories/plugin_lifecycle_repository.dart";
import "repositories/product_analytics_repository.dart";
import "repositories/project_activity_repository.dart";
import "repositories/project_catalog_identity_calculator.dart";
import "repositories/project_repository.dart";
import "repositories/prompt_upload_repository.dart";
import "repositories/provider_repository.dart";
import "repositories/question_page_repository.dart";
import "repositories/question_repository.dart";
import "repositories/scheduled_command_repository.dart";
import "repositories/scheduled_task_repository.dart";
import "repositories/scratch_repository.dart";
import "repositories/secret_command_repository.dart";
import "repositories/sesori_agent_repository.dart";
import "repositories/sesori_mcp_grant_repository.dart";
import "repositories/sesori_message_repository.dart";
import "repositories/sesori_profile_repository.dart";
import "repositories/sesori_skill_bundle_repository.dart";
import "repositories/sesori_tool_record_repository.dart";
import "repositories/session_continuation_repository.dart";
import "repositories/session_interruption_repository.dart";
import "repositories/session_metadata_repository.dart";
import "repositories/session_options_repository.dart";
import "repositories/session_repository.dart";
import "repositories/session_unseen_calculator.dart";
import "repositories/session_unseen_repository.dart";
import "repositories/session_wake_up_repository.dart";
import "repositories/side_chat_repository.dart";
import "repositories/todo_repository.dart";
import "repositories/trackers/sesori_message_hold_tracker.dart";
import "repositories/trackers/session_event_tracker.dart";
import "repositories/trackers/wake_up_in_flight_tracker.dart";
import "repositories/voice_summary_repository.dart";
import "repositories/waiting_prompt_repository.dart";
import "repositories/weekly_allowance_repository.dart";
import "repositories/work_list_repository.dart";
import "repositories/worktree_repository.dart";
import "routing/abort_session_handler.dart";
import "routing/add_added_mcp_server_handler.dart";
import "routing/agent_worktree_handlers.dart";
import "routing/allow_secret_for_time_handler.dart";
import "routing/answer_approval_handler.dart";
import "routing/ask_side_question_handler.dart";
import "routing/ask_todo_handler.dart";
import "routing/cancel_added_mcp_server_add_handler.dart";
import "routing/cancel_added_mcp_sign_in_handler.dart";
import "routing/cancel_catalog_import_handler.dart";
import "routing/cancel_queued_prompt_handler.dart";
import "routing/cancel_session_wake_up_handler.dart";
import "routing/create_directory_handler.dart";
import "routing/create_project_handler.dart";
import "routing/create_scheduled_task_handler.dart";
import "routing/create_session_handler.dart";
import "routing/decline_form_handler.dart";
import "routing/delete_scheduled_task_handler.dart";
import "routing/delete_session_handler.dart";
import "routing/desktop_update_handlers.dart";
import "routing/filesystem_suggestions_handler.dart";
import "routing/finish_added_mcp_sign_in_handler.dart";
import "routing/fork_session_handler.dart";
import "routing/get_added_mcp_servers_handler.dart";
import "routing/get_agent_skills_handler.dart";
import "routing/get_agent_work_handler.dart";
import "routing/get_agents_handler.dart";
import "routing/get_base_branch_handler.dart";
import "routing/get_bridge_settings_handler.dart";
import "routing/get_calendar_handler.dart";
import "routing/get_catalog_import_statuses_handler.dart";
import "routing/get_child_sessions_handler.dart";
import "routing/get_commands_handler.dart";
import "routing/get_current_project_handler.dart";
import "routing/get_inbox_handler.dart";
import "routing/get_inbox_settled_handlers.dart";
import "routing/get_mcp_authentication_handler.dart";
import "routing/get_plugin_management_handler.dart";
import "routing/get_plugins_handler.dart";
import "routing/get_projects_handler.dart";
import "routing/get_providers_handler.dart";
import "routing/get_pull_request_refresh_settings_handler.dart";
import "routing/get_pull_request_watches_handler.dart";
import "routing/get_queued_prompts_handler.dart";
import "routing/get_scheduled_task_runs_handler.dart";
import "routing/get_scheduled_tasks_handler.dart";
import "routing/get_secrets_handler.dart";
import "routing/get_sesori_handler.dart";
import "routing/get_session_attachment_handler.dart";
import "routing/get_session_external_actions_handler.dart";
import "routing/get_session_forms_handler.dart";
import "routing/get_session_handler.dart";
import "routing/get_session_message_window_handler.dart";
import "routing/get_session_messages_handler.dart";
import "routing/get_session_messages_through_handler.dart";
import "routing/get_session_page_handler.dart";
import "routing/get_session_permissions_handler.dart";
import "routing/get_session_prompt_index_handler.dart";
import "routing/get_session_prompt_page_handler.dart";
import "routing/get_session_questions_handler.dart";
import "routing/get_session_statuses_handler.dart";
import "routing/get_session_tool_output_handler.dart";
import "routing/get_sessions_handler.dart";
import "routing/get_side_chats_handler.dart";
import "routing/get_skills_handler.dart";
import "routing/get_weekly_allowances_handler.dart";
import "routing/harness_account_handlers.dart";
import "routing/health_check_handler.dart";
import "routing/hide_project_handler.dart";
import "routing/host_update_handlers.dart";
import "routing/lookup_page_handler.dart";
import "routing/mark_session_seen_handler.dart";
import "routing/merge_side_chat_handler.dart";
import "routing/move_session_pin_handler.dart";
import "routing/open_inbox_page_handler.dart";
import "routing/open_project_handler.dart";
import "routing/patch_bridge_settings_handler.dart";
import "routing/patch_plugin_idle_timeout_handler.dart";
import "routing/plugin_authentication_handlers.dart";
import "routing/post_agent_account_handler.dart";
import "routing/post_agent_harness_handler.dart";
import "routing/post_agent_model_handler.dart";
import "routing/post_agent_pause_handlers.dart";
import "routing/post_agents_handler.dart";
import "routing/post_mcp_authentication_cancel_handler.dart";
import "routing/post_mcp_authentication_continue_handler.dart";
import "routing/post_mcp_authentication_handler.dart";
import "routing/post_mcp_entry_action_handler.dart";
import "routing/post_mcp_inventory_handler.dart";
import "routing/post_plugin_lifecycle_command_handler.dart";
import "routing/post_sesori_profile_handler.dart";
import "routing/post_sesori_setup_handler.dart";
import "routing/post_session_options_handler.dart";
import "routing/read_file_part_handler.dart";
import "routing/read_file_preview_handler.dart";
import "routing/reject_inbox_page_handler.dart";
import "routing/reject_question_handler.dart";
import "routing/remove_added_mcp_server_handler.dart";
import "routing/remove_secret_handler.dart";
import "routing/rename_project_handler.dart";
import "routing/rename_session_handler.dart";
import "routing/reply_to_external_action_handler.dart";
import "routing/reply_to_form_handler.dart";
import "routing/reply_to_permission_handler.dart";
import "routing/reply_to_question_handler.dart";
import "routing/request_router.dart";
import "routing/restart_impact_handler.dart";
import "routing/retry_queued_prompt_handler.dart";
import "routing/return_inbox_page_handler.dart";
import "routing/rewind_session_handler.dart";
import "routing/routed_request.dart";
import "routing/routed_request_dispatcher.dart";
import "routing/run_scheduled_task_now_handler.dart";
import "routing/search_session_handler.dart";
import "routing/search_session_prompts_handler.dart";
import "routing/send_prompt_handler.dart";
import "routing/send_to_session_handler.dart";
import "routing/sesori_mcp/groups/added_tools/added_server_text_builder.dart";
import "routing/sesori_mcp/groups/added_tools/added_tool_group.dart";
import "routing/sesori_mcp/groups/added_tools/added_tool_text_builder.dart";
import "routing/sesori_mcp/groups/agents/agent_tool_group.dart";
import "routing/sesori_mcp/groups/duties/duty_tool_group.dart";
import "routing/sesori_mcp/groups/inbox/inbox_tool_group.dart";
import "routing/sesori_mcp/groups/learning/learning_tool_group.dart";
import "routing/sesori_mcp/groups/messages/message_tool_group.dart";
import "routing/sesori_mcp/groups/pages/page_tool_group.dart";
import "routing/sesori_mcp/groups/secrets/secret_tool_group.dart";
import "routing/sesori_mcp/groups/tasks/scheduled_task_tool_group.dart";
import "routing/sesori_mcp/groups/tasks/scheduled_task_tool_result_formatter.dart";
import "routing/sesori_mcp/groups/wake_ups/wake_up_tool_group.dart";
import "routing/sesori_mcp/groups/work/work_tool_group.dart";
import "routing/sesori_mcp/sesori_mcp_request_dispatcher.dart";
import "routing/set_base_branch_handler.dart";
import "routing/set_inbox_item_read_handler.dart";
import "routing/set_pull_request_watch_auto_merge_handler.dart";
import "routing/set_scheduled_task_enabled_handler.dart";
import "routing/set_secret_always_allowed_handler.dart";
import "routing/set_session_approval_override_handler.dart";
import "routing/set_session_auto_continuation_handler.dart";
import "routing/set_session_pinned_handler.dart";
import "routing/settle_todo_handler.dart";
import "routing/snooze_inbox_item_handler.dart";
import "routing/start_added_mcp_sign_in_handler.dart";
import "routing/start_catalog_import_handler.dart";
import "routing/start_session_process_handler.dart";
import "routing/stop_accepting_edits_handler.dart";
import "routing/stop_background_command_handler.dart";
import "routing/stop_pull_request_watch_handler.dart";
import "routing/submit_inbox_page_handler.dart";
import "routing/submit_page_handler.dart";
import "routing/unshare_skill_handler.dart";
import "routing/update_scheduled_task_handler.dart";
import "routing/update_secret_handler.dart";
import "routing/update_session_archive_status_handler.dart";
import "routing/voice_summary_handler.dart";
import "runtime/plugin_runtime.dart";
import "server/host/bridge_pull_request_linked_work_repository_impl.dart";
import "server/host/bridge_sesori_tool_host_impl.dart";
import "server/host/bridge_sesori_tool_store_impl.dart";
import "server/services/left_behind_process_service.dart";
import "services/added_mcp_server_service.dart";
import "services/added_mcp_setup_service.dart";
import "services/added_mcp_setup_text_builder.dart";
import "services/added_mcp_sign_in_service.dart";
import "services/added_mcp_token_service.dart";
import "services/added_tool_service.dart";
import "services/agent_outage_service.dart";
import "services/agent_outage_text_builder.dart";
import "services/agent_page_answer_notice_builder.dart";
import "services/agent_page_service.dart";
import "services/agent_work_loop_service.dart";
import "services/agent_worktree_cleanup_calculator.dart";
import "services/agent_worktree_cleanup_service.dart";
import "services/agent_worktree_service.dart";
import "services/archived_session_validator.dart";
import "services/bridge_startup_retry_service.dart";
import "services/catalog_import_service.dart";
import "services/chat_history_reconcile_service.dart";
import "services/chat_history_service.dart";
import "services/chat_search_service.dart";
import "services/check_in_service.dart";
import "services/declined_form_service.dart";
import "services/deleted_session_storage_cleanup_service.dart";
import "services/desktop_update_restart_service.dart";
import "services/duty_script_service.dart";
import "services/duty_service.dart";
import "services/first_session_milestone_service.dart";
import "services/harness_account_service.dart";
import "services/harness_handoff_service.dart";
import "services/host_update_service.dart";
import "services/inbox_answer_notice_builder.dart";
import "services/inbox_service.dart";
import "services/interrupted_turn_service.dart";
import "services/issue_report_service.dart";
import "services/kept_notice_service.dart";
import "services/learning_service.dart";
import "services/legacy_task_adoption_service.dart";
import "services/low_disk_space_service.dart";
import "services/mcp_authentication_service.dart";
import "services/mcp_service.dart";
import "services/missing_tools_service.dart";
import "services/one_off_task_service.dart";
import "services/outside_session_service.dart";
import "services/page_answer_text_builder.dart";
import "services/page_draft_service.dart";
import "services/page_submission_validator.dart";
import "services/pending_interaction_service.dart";
import "services/permission_approval_retry_service.dart";
import "services/permission_auto_approval_service.dart";
import "services/plugin_lifecycle_service.dart";
import "services/plugin_warmup_service.dart";
import "services/project_activity_service.dart";
import "services/project_initialization_service.dart";
import "services/project_mutation_service.dart";
import "services/prompt_part_delivery_service.dart";
import "services/pull_request_refresh_settings_service.dart";
import "services/refused_turn_service.dart";
import "services/release_track_settings_service.dart";
import "services/restart_impact_service.dart";
import "services/restart_notice_service.dart";
import "services/scheduled_command_result_formatter.dart";
import "services/scheduled_command_service.dart";
import "services/scheduled_task_activity_tracker.dart";
import "services/scheduled_task_agent_service.dart";
import "services/scheduled_task_change_description_builder.dart";
import "services/scheduled_task_compaction_service.dart";
import "services/scheduled_task_occurrence_calculator.dart";
import "services/scheduled_task_run_service.dart";
import "services/scheduled_task_service.dart";
import "services/secret_run_service.dart";
import "services/secret_service.dart";
import "services/sesori_agent_service.dart";
import "services/sesori_guard_service.dart";
import "services/sesori_mcp_access_service.dart";
import "services/sesori_message_service.dart";
import "services/sesori_setup_service.dart";
import "services/session_abort_service.dart";
import "services/session_continuation_service.dart";
import "services/session_creation_service.dart";
import "services/session_deletion_service.dart";
import "services/session_event_dispatcher.dart";
import "services/session_event_service.dart";
import "services/session_fork_service.dart";
import "services/session_lifecycle_service.dart";
import "services/session_mutation_dispatcher.dart";
import "services/session_notice_service.dart";
import "services/session_operation_dispatcher.dart";
import "services/session_options_service.dart";
import "services/session_prompt_service.dart";
import "services/session_send_service.dart";
import "services/session_unseen_service.dart";
import "services/session_view_service.dart";
import "services/session_view_tracker.dart";
import "services/session_wake_up_description_builder.dart";
import "services/session_wake_up_service.dart";
import "services/side_chat_merge_service.dart";
import "services/side_question_service.dart";
import "services/sleep_prevention_service.dart";
import "services/streaming_text_tracker.dart";
import "services/tool_group_approval_service.dart";
import "services/tool_group_settings_service.dart";
import "services/turn_usage_analytics_service.dart";
import "services/unreachable_agent_service.dart";
import "services/unreachable_sesori_service.dart";
import "services/user_notification_service.dart";
import "services/voice_summary_service.dart";
import "services/waiting_answer_service.dart";
import "services/waiting_prompt_service.dart";
import "services/wake_up_adoption_service.dart";
import "services/wake_up_command_description_builder.dart";
import "services/work_list_service.dart";
import "services/worktree_service.dart";
import "services/yolo_settings_service.dart";
import "sse/bridge_event_mapper.dart";
import "sse/sse_event_delivery.dart";
import "sse/sse_manager.dart";

typedef OrchestratorComposition = ({
  OrchestratorSession session,
  CatalogImportService catalogImportService,
  PluginCatalogHydrationListener catalogHydrationListener,
  DeletedSessionStorageCleanupService deletedSessionStorageCleanupService,
  ChatHistoryReconcileService chatHistoryReconcileService,
  ScratchRepository scratchRepository,
  PromptPartDeliveryService promptPartDeliveryService,
  ScheduledCommandService scheduledCommandService,
  RoutedRequestDispatcher routedRequestDispatcher,
  SessionRepository sessionRepository,
  SessionUnseenService sessionUnseenService,
  SessionViewTracker sessionViewTracker,
  ChatHistoryService chatHistoryService,
  ChatSearchService chatSearchService,
  ChatSearchListener chatSearchListener,
  RunningTurnListener runningTurnListener,
  RestartNoticeService restartNoticeService,
  WaitingPromptService waitingPromptService,
});

/// Factory that creates [OrchestratorSession] instances with all runtime
/// dependencies (room key, SSE manager) properly initialized.
class Orchestrator({
  required final Stream<BridgeConnectionNotificationPolicy> _connectionNotificationPolicies,
  required final BridgeConfig config,
  required final RelayClient _client,
  required final PluginLifecycleRepository _pluginLifecycleRepository,
  required final PluginLifecycleService _pluginLifecycleService,
  required final PluginRuntime _pluginRuntime,
  required final BridgeSettingsRepository _bridgeSettingsRepository,
  required final SleepPreventionService _sleepPreventionService,
  required final LeftBehindProcessService _leftBehindProcesses,
  required final ServerClock _clock,
  required final AppDatabase _database,
  required final ChatHistoryDatabase _chatHistoryDatabase,
  required final AttachmentSpillStorage _attachmentSpillStorage,
  required final ArchivedSessionStorage _archivedSessionStorage,
  required final http.Client _httpClient,
  required final ProcessRunner _processRunner,

  /// Runs only the PR monitor's `gh` commands, so shutdown can kill one that
  /// hangs without touching a git write or another command on [_processRunner].
  required final ProcessRunner _prMonitorProcessRunner,
  required final AccessTokenProvider _accessTokenProvider,
  required final TokenRefresher _tokenRefresher,
  required final BridgeRegistrationService _bridgeRegistrationService,
  // The bridge identity key I_b, which signs every v2 `ready`.
  required final SimpleKeyPair _identityKeyPair,
  required final DeviceKeyDirectoryRepository _deviceKeyDirectory,
  required final FailureReporter _failureReporter,
  required final bool _filesystemAccessOk,
  required final BridgeKind _bridgeKind,
  // Supervised mode only: owns the status-class pushes to the desktop GUI.
  // Standalone has no control channel, so this is null there.
  required final ControlStatusNotifier? _statusNotifier,
  // Supervised mode only: Desktop's ready update and the restart routes.
  required final DesktopUpdateRestartService? _desktopUpdateRestartService,
  // Every bridge: a client's update check of this computer.
  required final HostUpdateService _hostUpdateService,
  required final ReconnectBackoffPolicy _reconnectBackoff,
  required final List<Duration> _permissionRetryDelays,
  required final BridgeStartupRetryService _startupRetryService,
  required final Stream<SesoriMcpInboundRequest> _sesoriMcpRequests,
  required final SesoriMcpGrantRepository _sesoriMcpGrants,
  required final SesoriSkillBundleRepository _skillBundles,
  required final SesoriProfileRepository _sesoriProfiles,
  required final SesoriAgentRepository _sesoriAgents,
  required final PersistentSecretRepository _persistentSecrets,
  required final AddedMcpServerRepository _addedMcpServers,
}) {
  /// How long shutdown waits for the routed requests and Sesori MCP calls in
  /// flight before answering them as failed. A healthy request ends in well
  /// under a second, and the signal phase has already given agent work up to
  /// 10 s to stop, so 5 s is ample for a slow write. Without it, one stuck
  /// call (a hung harness, a `gh` that stalls) held shutdown to the 50 s
  /// backstop, and a restart to update waited it out.
  static const Duration _requestDrainTimeout = Duration(seconds: 5);

  /// The secret store scope of the existing [dataDirectory]: the same for
  /// every path to it, symlinks included, and different for each directory.
  @visibleForTesting
  static String secretScope({required String dataDirectory}) =>
      sha256.convert(utf8.encode(Directory(dataDirectory).resolveSymbolicLinksSync())).toString().substring(0, 16);

  /// The persistent secrets of [database], from this computer's secret store.
  /// Their store items are scoped to [dataDirectory], so a bridge with
  /// another data directory never lists or sweeps them.
  static Future<PersistentSecretRepository> loadPersistentSecrets({
    required AppDatabase database,
    required PlatformOs platform,
    required String dataDirectory,
  }) {
    return PersistentSecretRepository.load(
      storage: OsSecretStorageApi.forPlatform(
        platform: platform,
        scope: secretScope(dataDirectory: dataDirectory),
      ),
      dao: PersistentSecretDao(database: database),
    );
  }

  /// The added MCP servers of [database]. Their keys have a secret store scope
  /// of their own, as each area deletes what it doesn't know. On Windows a
  /// scope lists by prefix, so neither may continue the other with a colon.
  static Future<AddedMcpServerRepository> loadAddedMcpServers({
    required AppDatabase database,
    required PlatformOs platform,
    required String dataDirectory,
    required Clock clock,
  }) => AddedMcpServerRepository.load(
    storage: OsSecretStorageApi.forPlatform(
      platform: platform,
      scope: addedMcpKeyScope(dataDirectory: dataDirectory),
    ),
    dao: AddedMcpServerDao(database: database),
    todos: SesoriTodoDao(database: database),
    clock: clock,
  );

  /// Where the tokens of added harness accounts are kept, in a scope of their
  /// own like the keys above.
  static OsSecretStorageApi accountTokenStorage({required PlatformOs platform, required String dataDirectory}) =>
      OsSecretStorageApi.forPlatform(
        platform: platform,
        scope: "${secretScope(dataDirectory: dataDirectory)}-accounts",
      );

  @visibleForTesting
  static String addedMcpKeyScope({required String dataDirectory}) => "${secretScope(dataDirectory: dataDirectory)}-mcp";

  /// Creates a new session with a fresh room key and SSE manager.
  OrchestratorComposition create() {
    final pluginComposition = _pluginLifecycleService.compositionView;
    const aggregateSourceDeadline = Duration(seconds: 5);
    const unseenCalculator = SessionUnseenCalculator();
    final scratchRoot = sesoriScratchDirectory();
    final projectCatalogIdentityCalculator = ProjectCatalogIdentityCalculator(
      scratchRoot: scratchRoot,
      scratchRootRealPath: _realPathOf(path: scratchRoot),
      pathContext: p.context,
    );
    final gitCliApi = GitCliApi(
      processRunner: _processRunner,
      gitPathExists: _gitPathExists,
    );
    final sessionRepository = SessionRepository(
      runtime: _pluginRuntime,
      sessionDao: _database.sessionDao,
      projectsDao: _database.projectsDao,
      acceptedPromptsDao: AcceptedPromptsDao(database: _database),
      unseenCalculator: unseenCalculator,
      projectCatalogIdentityCalculator: projectCatalogIdentityCalculator,
      aggregateSourceDeadline: aggregateSourceDeadline,
    );
    final newSessionDefaultsRepository = NewSessionDefaultsRepository(
      dao: NewSessionDefaultsDao(database: _database),
    );
    final harnessAccountService = HarnessAccountService(
      repository: HarnessAccountRepository(dao: HarnessAccountDao(database: _database)),
      pluginLifecycleService: _pluginLifecycleService,
      random: Random.secure(),
    );
    final sessionOptionsRepository = SessionOptionsRepository(
      runtime: _pluginRuntime,
      projectsDao: _database.projectsDao,
      sessionDao: _database.sessionDao,
      cacheDao: SessionOptionsCacheDao(database: _database),
    );
    final sessionOptionsService = SessionOptionsService(
      repository: sessionOptionsRepository,
      newSessionDefaultsRepository: newSessionDefaultsRepository,
      pluginScopes: pluginComposition.sessionOptionsScopeById,
      clock: _clock,
      retention: const Duration(days: 30),
    );
    final deletedSessionStorageCleanupService = DeletedSessionStorageCleanupService(
      sessionRepository: sessionRepository,
    );
    final projectRepository = ProjectRepository(
      projectsDao: _database.projectsDao,
      sessionDao: _database.sessionDao,
      unseenCalculator: unseenCalculator,
      filesystemApi: const FilesystemApi(),
      gitCliApi: gitCliApi,
      projectCatalogIdentityCalculator: projectCatalogIdentityCalculator,
    );
    final sessionViewTracker = SessionViewTracker();
    final pluginWarmupService = PluginWarmupService(
      sessionRepository: sessionRepository,
      pluginLifecycleRepository: _pluginLifecycleRepository,
    );
    final viewedSessionPluginWarmupListener = ViewedSessionPluginWarmupListener(
      tracker: sessionViewTracker,
      warmupService: pluginWarmupService,
    );
    final filesystemRepository = FilesystemRepository(
      filesystemApi: const FilesystemApi(),
      permissionValidator: const FilesystemPermissionValidator(),
      driveRootsApi: DriveRootsApi.forPlatform(
        platform: PlatformOs.fromOperatingSystem(operatingSystem: Platform.operatingSystem),
        processRunner: _processRunner,
      ),
    );
    final worktreeRepository = WorktreeRepository(
      worktreesDirectory: sesoriWorktreesDirectory(),
      projectsDao: _database.projectsDao,
      filesystemApi: const FilesystemApi(),
      gitApi: gitCliApi,
      runtime: _pluginRuntime,
    );
    final worktreeService = WorktreeService(worktreeRepository: worktreeRepository);
    final scratchRepository = ScratchRepository(
      filesystemApi: const FilesystemApi(),
      projectsDao: _database.projectsDao,
      sessionDao: _database.sessionDao,
      projectCatalogIdentityCalculator: projectCatalogIdentityCalculator,
    );
    final promptUploadRepository = PromptUploadRepository(
      filesystemApi: const FilesystemApi(),
      uploadsRoot: sesoriUploadsDirectory(),
    );
    final promptPartDeliveryService = PromptPartDeliveryService(uploads: promptUploadRepository, clock: clock);
    // Same layout as the uploads, but not swept by age: a transcript lives as
    // long as the session it was sent into.
    final transcriptRepository = PromptUploadRepository(
      filesystemApi: const FilesystemApi(),
      uploadsRoot: sesoriTranscriptsDirectory(),
    );
    // The same for the images agents send on pages: an answered page reopens
    // with its images for as long as its session exists.
    final pageImageRepository = PromptUploadRepository(
      filesystemApi: const FilesystemApi(),
      uploadsRoot: sesoriPageImagesDirectory(),
    );
    // The same layout again for the output of the commands wake-ups and
    // tasks run, kept for a week and removed with its session.
    final commandOutputRepository = PromptUploadRepository(
      filesystemApi: const FilesystemApi(),
      uploadsRoot: sesoriCommandOutputDirectory(),
    );
    final shellCommandApi = ShellCommandApi.forPlatform(
      platform: PlatformOs.fromOperatingSystem(operatingSystem: Platform.operatingSystem),
      runner: const StreamingProcessRunner(),
      clock: clock,
      waitTimeout: ShellCommandApi.waitOnTimer,
      tools: _processRunner,
      environment: Platform.environment,
    );
    final scheduledCommandService = ScheduledCommandService(
      commands: ScheduledCommandRepository(
        shell: shellCommandApi,
        files: const FilesystemApi(),
        network: const NetworkReachabilityApi(),
      ),
      outputs: commandOutputRepository,
      formatter: const ScheduledCommandResultFormatter(),
      clock: clock,
    );
    final sessionOperationDispatcher = SessionOperationDispatcher(
      sessionRepository: sessionRepository,
    );
    const quotaResetBuffer = Duration(minutes: 2);
    final sessionContinuations = SessionContinuationRepository(
      dao: SessionContinuationDao(database: _database),
      runtime: _pluginRuntime,
    );
    final scheduledTaskRepository = ScheduledTaskRepository(dao: ScheduledTaskDao(database: _database));
    final sessionInterruptions = SessionInterruptionRepository(
      dao: SessionInterruptionDao(database: _database),
    );
    final sessionMutationDispatcher = SessionMutationDispatcher(
      sessionRepository: sessionRepository,
      sessionOperationDispatcher: sessionOperationDispatcher,
      interruptions: sessionInterruptions,
    );
    final sessionWakeUps = SessionWakeUpRepository(dao: SessionWakeUpDao(database: _database));
    final sesoriToolRecordDao = SesoriToolRecordDao(database: _database);
    final sesoriToolRecords = SesoriToolRecordRepository(dao: sesoriToolRecordDao, clock: clock);
    final pullRequestMonitorStore = BridgeSesoriToolStoreImpl(
      groupId: SesoriToolGroupIds.prMonitor,
      records: sesoriToolRecords,
    );
    final pullRequestWatches = PullRequestWatchRepository(store: pullRequestMonitorStore);
    final sessionViews = SessionViewService(
      sessions: sessionRepository,
      continuations: sessionContinuations,
      scheduledTasks: scheduledTaskRepository,
      interruptions: sessionInterruptions,
      wakeUps: sessionWakeUps,
      pullRequestWatches: pullRequestWatches,
      settings: _bridgeSettingsRepository,
      agents: _sesoriAgents,
      resetBuffer: quotaResetBuffer,
    );
    final archivedSessionValidator = ArchivedSessionValidator(sessionRepository: sessionRepository);
    final sideChatRepository = SideChatRepository(dao: SideChatDao(database: _database));
    const scheduledTaskOccurrenceCalculator = ScheduledTaskOccurrenceCalculator();
    final scheduledTaskService = ScheduledTaskService(
      repository: scheduledTaskRepository,
      sessionRepository: sessionRepository,
      mutations: sessionMutationDispatcher,
      calculator: scheduledTaskOccurrenceCalculator,
      clock: clock,
    );
    final sideQuestionService = SideQuestionService(
      archivedSessionValidator: archivedSessionValidator,
      sessionRepository: sessionRepository,
      sideChatRepository: sideChatRepository,
    );
    final sessionUnseenService = SessionUnseenService(
      unseenRepository: SessionUnseenRepository(
        sessionDao: _database.sessionDao,
        calculator: unseenCalculator,
      ),
      projectRepository: projectRepository,
      viewTracker: sessionViewTracker,
      mutations: sessionMutationDispatcher,
      now: () => clock.now().millisecondsSinceEpoch,
    );
    final pushTracker = PushSessionStateTracker(now: clock.now);
    const pushContentBuilder = PushNotificationContentBuilder();
    final pushDispatcher = PushDispatcher(
      client: PushNotificationClient(
        authBackendURL: config.authBackendURL,
        tokenRefreshManager: _tokenRefresher,
        client: _httpClient,
      ),
      tracker: pushTracker,
      contentBuilder: pushContentBuilder,
      bridgeIdProvider: _bridgeRegistrationService,
    );
    final interactionPushListener = InteractionPushListener(
      tracker: pushTracker,
      dispatcher: pushDispatcher,
      roleOfSession: _sesoriAgents.roleOfSession,
      profileNameOfChat: ({required sessionId}) async {
        final chat = await _sesoriAgents.agentForSession(sessionId: sessionId);
        return chat == null ? null : (await _sesoriProfiles.profileById(id: chat.profileId))?.name;
      },
    );
    final maintenanceListener = MaintenancePushListener(
      tracker: pushTracker,
    );
    final pullRequestRefreshSettingsService = PullRequestRefreshSettingsService(
      bridgeSettingsRepository: _bridgeSettingsRepository,
    );
    final sesoriServerApi = SesoriServerApi(
      authBackendUrl: config.authBackendURL,
      client: _httpClient,
      requestDeadline: SesoriServerApi.defaultRequestDeadline,
      tokenRefresher: _tokenRefresher,
    );
    final firstSessionMilestoneService = FirstSessionMilestoneService(
      api: sesoriServerApi,
      tokenRefresher: _tokenRefresher,
      bridgeIdProvider: _bridgeRegistrationService,
    );
    final turnUsageAnalyticsService = TurnUsageAnalyticsService(
      stableRelease: bridgeStableRelease,
      officialInstall: config.isOfficialInstall,
      appVersion: bridgeVersion,
      tokenRefresher: _tokenRefresher,
      repository: ProductAnalyticsRepository(
        api: sesoriServerApi,
        platform: PlatformOs.fromOperatingSystem(operatingSystem: Platform.operatingSystem),
      ),
    );
    final projectActivityService = ProjectActivityService(
      projectRepository: projectRepository,
      projectActivityRepository: ProjectActivityRepository(
        runtime: _pluginRuntime,
        projectsDao: _database.projectsDao,
        sessionDao: _database.sessionDao,
        projectCatalogIdentityCalculator: projectCatalogIdentityCalculator,
        aggregateSourceDeadline: aggregateSourceDeadline,
      ),
      now: () => clock.now().millisecondsSinceEpoch,
    );
    final mcpRepository = McpRepository(
      runtime: _pluginRuntime,
      sessionDao: _database.sessionDao,
      projectsDao: _database.projectsDao,
    );
    final mcpAuthenticationService = McpAuthenticationService(repository: mcpRepository);
    final mcpService = McpService(repository: mcpRepository, authenticationService: mcpAuthenticationService);
    final pendingInteractionSupport = PendingInteractionSupport(sessionDao: _database.sessionDao);
    final permissionRepository = PermissionRepository(
      runtime: _pluginRuntime,
      pendingSupport: pendingInteractionSupport,
    );
    final healthRepository = HealthRepository(
      bridgeVersion: bridgeVersion,
      filesystemAccessOk: _filesystemAccessOk,
      bridgeKind: _bridgeKind,
    );
    final providerRepository = ProviderRepository(
      runtime: _pluginRuntime,
      projectsDao: _database.projectsDao,
    );
    final agentRepository = AgentRepository(
      runtime: _pluginRuntime,
      projectsDao: _database.projectsDao,
    );
    final questionRepository = QuestionRepository(
      runtime: _pluginRuntime,
      pendingSupport: pendingInteractionSupport,
    );
    final externalActionRepository = ExternalActionRepository(
      runtime: _pluginRuntime,
      pendingSupport: pendingInteractionSupport,
    );
    final pendingInteractionService = PendingInteractionService(
      formRepository: FormRepository(runtime: _pluginRuntime, pendingSupport: pendingInteractionSupport),
      permissionRepository: permissionRepository,
      questionRepository: questionRepository,
      externalActionRepository: externalActionRepository,
      dispatcher: sessionOperationDispatcher,
      archivedSessionValidator: archivedSessionValidator,
    );
    final projectInitializationService = ProjectInitializationService(
      worktreeRepository: worktreeRepository,
      filesystemRepository: filesystemRepository,
    );
    final projectMutationService = ProjectMutationService(
      filesystemRepository: filesystemRepository,
      projectInitializationService: projectInitializationService,
      projectActivityService: projectActivityService,
      projectRepository: projectRepository,
      projectCatalogIdentityCalculator: projectCatalogIdentityCalculator,
    );
    final roomKey = _generateRoomKey();
    final cryptoService = RelayCryptoService();
    final sessionEncryptor = cryptoService.createSessionEncryptor(SecretKey(roomKey));
    final keyExchangeManager = KeyExchangeManager(
      roomKey: roomKey,
      identityKeyPair: _identityKeyPair,
      cryptoService: cryptoService,
    );
    final bytesSentController = StreamController<int>.broadcast();
    final localWireEventsController = StreamController<SesoriSseEvent>.broadcast();
    final sseManager = SSEManager(
      replayWindow: config.sseReplayWindow,
      onBytesSent: bytesSentController.add,
      failureReporter: _failureReporter,
      encryptor: sessionEncryptor,
    );

    final gatedFolders = GatedFolders(
      homePath: resolveUserHomeDirectory(environment: Platform.environment) ?? Directory.current.path,
    );
    final homeAccess = HomeFolderAccessRepository(
      platform: PlatformOs.fromOperatingSystem(operatingSystem: Platform.operatingSystem),
      filesystem: const FilesystemApi(),
      gated: gatedFolders,
    );
    final catalogImportRepository = CatalogImportRepository(
      runtime: _pluginRuntime,
      projectsDao: _database.projectsDao,
      sessionDao: _database.sessionDao,
      catalogHydrationsDao: _database.catalogHydrationsDao,
      sessionOptionsCacheDao: SessionOptionsCacheDao(database: _database),
      scheduledTaskDao: ScheduledTaskDao(database: _database),
      projectCatalogIdentityCalculator: projectCatalogIdentityCalculator,
      filesystemApi: const FilesystemApi(),
      homeAccess: homeAccess,
    );
    final catalogImportService = CatalogImportService(
      orderedPluginIds: pluginComposition.orderedPluginIds,
      emptyHydrationPolicies: {
        for (final entry in pluginComposition.projectOwnershipById.entries)
          entry.key: switch (entry.value) {
            PluginProjectOwnership.native => CatalogEmptyHydrationPolicy.complete,
            PluginProjectOwnership.bridgeDerived => CatalogEmptyHydrationPolicy.retry,
          },
      },
      repository: catalogImportRepository,
      sesoriAgents: _sesoriAgents,
    );
    final catalogHydrationListener = PluginCatalogHydrationListener(
      readyPluginIds: _pluginLifecycleService.readyPluginIds,
      catalogImportService: catalogImportService,
    );
    final chatHistoryRepository = ChatHistoryRepository(
      chatHistoryDao: _chatHistoryDatabase.chatHistoryDao,
      attachmentSpillStorage: _attachmentSpillStorage,
      archivedSessionStorage: _archivedSessionStorage,
    );
    final chatSearchService = ChatSearchService(
      chatHistoryRepository: chatHistoryRepository,
      chatSearchRepository: ChatSearchRepository(chatSearchDao: _chatHistoryDatabase.chatSearchDao),
      sesoriAgents: _sesoriAgents,
    );
    final chatHistoryService = ChatHistoryService(
      chatHistoryRepository: chatHistoryRepository,
      sessionRepository: sessionRepository,
      attachmentThumbnailBuilder: const AttachmentThumbnailBuilder(),
      bridgeIdProvider: _bridgeRegistrationService,
      interruptions: sessionInterruptions,
      mutations: sessionMutationDispatcher,
      sessionOptions: sessionOptionsService,
      sesoriAgents: _sesoriAgents,
      sesoriMessages: SesoriMessageRepository(dao: sesoriToolRecordDao, clock: clock),
    );
    final streamingTextTracker = StreamingTextTracker();
    final voiceSummaryService = VoiceSummaryService(
      history: chatHistoryService,
      sessions: sessionRepository,
      summaries: VoiceSummaryRepository(api: sesoriServerApi),
      markdown: const SessionTranscriptMarkdownBuilder(),
      clock: clock,
    );
    final waitingPromptService = WaitingPromptService(
      repository: WaitingPromptRepository(dao: WaitingPromptsDao(database: _database)),
      sessions: sessionRepository,
      chatHistory: chatHistoryService,
    );
    final keptPromptRemovalListener = KeptPromptRemovalListener(
      source: sessionMutationDispatcher.mutations,
      waitingPrompts: waitingPromptService,
    );
    final sessionPromptService = SessionPromptService(
      waitingPrompts: waitingPromptService,
      continuations: sessionContinuations,
      views: sessionViews,
      mutations: sessionMutationDispatcher,
      sessionRepository: sessionRepository,
      acceptedPromptsRepository: AcceptedPromptsRepository(
        dao: AcceptedPromptsDao(database: _database),
      ),
      dispatcher: sessionOperationDispatcher,
      archivedSessionValidator: archivedSessionValidator,
      sessionOptionsService: sessionOptionsService,
      promptPartDelivery: promptPartDeliveryService,
      chatHistory: chatHistoryService,
      scheduledTasks: scheduledTaskRepository,
      sesoriAgents: _sesoriAgents,
      leftBehindProcesses: _leftBehindProcesses,
    );
    final sessionForkService = SessionForkService(
      sessionRepository: sessionRepository,
      chatHistory: chatHistoryService,
      worktrees: worktreeService,
      views: sessionViews,
      dispatcher: sessionOperationDispatcher,
    );
    final sessionAbortService = SessionAbortService(
      waitingPrompts: waitingPromptService,
      continuations: sessionContinuations,
      views: sessionViews,
      mutations: sessionMutationDispatcher,
      sessionRepository: sessionRepository,
      dispatcher: sessionOperationDispatcher,
    );
    final sessionLifecycleService = SessionLifecycleService(
      continuations: sessionContinuations,
      views: sessionViews,
      mutations: sessionMutationDispatcher,
      abortService: sessionAbortService,
      // The bound ACP delete gives a cancelled turn to settle; it keeps the
      // whole archive well inside the app's request timeout.
      stopDeadline: const Duration(seconds: 5),
      worktreeService: worktreeService,
      sessionRepository: sessionRepository,
      filesystemRepository: filesystemRepository,
      sessionOperationDispatcher: sessionOperationDispatcher,
      archivedSessionValidator: archivedSessionValidator,
      chatHistoryService: chatHistoryService,
      sesoriAgents: _sesoriAgents,
    );
    final sessionDeletionService = SessionDeletionService(
      sessionLifecycleService: sessionLifecycleService,
      sessionMutationDispatcher: sessionMutationDispatcher,
      chatHistoryService: chatHistoryService,
      scratchRepository: scratchRepository,
      promptUploadRepository: promptUploadRepository,
      transcriptRepository: transcriptRepository,
      pageImageRepository: pageImageRepository,
      commandOutputRepository: commandOutputRepository,
      // Above what an ACP harness gets to cancel a turn, close the session and
      // end its process.
      workEndDeadline: const Duration(seconds: 45),
    );
    final sessionCreationService = SessionCreationService(
      sessionMetadataRepository: SessionMetadataRepository(
        api: sesoriServerApi,
        bridgeIdProvider: _bridgeRegistrationService,
      ),
      worktreeService: worktreeService,
      sessionRepository: sessionRepository,
      newSessionDefaultsRepository: newSessionDefaultsRepository,
      sessionMutationDispatcher: sessionMutationDispatcher,
      sessionOptionsService: sessionOptionsService,
      scratchRepository: scratchRepository,
      projectCatalogIdentityCalculator: projectCatalogIdentityCalculator,
      promptPartDelivery: promptPartDeliveryService,
      sessionDeletionService: sessionDeletionService,
      harnessAccountService: harnessAccountService,
    );
    final sessionEventService = SessionEventService(
      waitingPrompts: waitingPromptService,
      sessionViews: sessionViews,
      sessionRepository: sessionRepository,
      sessionPromptService: sessionPromptService,
      pluginRuntime: _pluginRuntime,
      eventMapper: const SessionEventMapper(),
      eventTracker: SessionEventTracker(
        maxPendingEntriesPerPlugin: SessionEventTracker.defaultMaxPendingEntries,
      ),
      failureReporter: _failureReporter,
      turnUsageAnalytics: turnUsageAnalyticsService,
    );
    final sessionEventDispatcher = SessionEventDispatcher(
      sessionEventService: sessionEventService,
    );
    final sessionSendService = SessionSendService(
      sessions: sessionRepository,
      views: sessionViews,
      permissions: permissionRepository,
      questions: questionRepository,
      operations: sessionOperationDispatcher,
      prompts: sessionPromptService,
      events: sessionEventDispatcher,
      aborts: sessionAbortService,
      history: chatHistoryService,
      transcripts: transcriptRepository,
      markdown: const SessionTranscriptMarkdownBuilder(),
      plugins: _pluginLifecycleService,
      mutations: sessionMutationDispatcher,
      clock: clock,
      summaryTimeout: const Duration(minutes: 15),
      settleTimeout: const Duration(seconds: 10),
    );
    final sessionMutationListener = SessionMutationListener(
      source: sessionMutationDispatcher.mutations.asyncMap(
        (mutation) => _mapLocalMutation(mutation: mutation, sessionViews: sessionViews),
      ),
      dispatcher: sessionEventDispatcher,
    );
    final permissionAutoApprovalService = PermissionAutoApprovalService(
      sessionRepository: sessionRepository,
      permissionRepository: permissionRepository,
      pendingInteractionService: pendingInteractionService,
      bridgeSettingsRepository: _bridgeSettingsRepository,
      sesoriAgents: _sesoriAgents,
    );
    final yoloSettingsService = YoloSettingsService(
      bridgeSettingsRepository: _bridgeSettingsRepository,
      permissionAutoApprovalService: permissionAutoApprovalService,
      sessionMutationDispatcher: sessionMutationDispatcher,
    );
    final scheduledTaskActivity = ScheduledTaskActivityTracker(clock: clock);
    final scheduledTaskRunService = ScheduledTaskRunService(
      repository: scheduledTaskRepository,
      compaction: ScheduledTaskCompactionService(
        repository: scheduledTaskRepository,
        sessions: sessionRepository,
        prompts: sessionPromptService,
        operations: sessionOperationDispatcher,
        activity: scheduledTaskActivity,
        clock: clock,
      ),
      sessionCreation: sessionCreationService,
      prompts: sessionPromptService,
      operations: sessionOperationDispatcher,
      mutations: sessionMutationDispatcher,
      yoloSettings: yoloSettingsService,
      sessions: sessionRepository,
      bridgeSettings: _bridgeSettingsRepository,
      projects: projectRepository,
      lifecycle: sessionLifecycleService,
      sessionOptions: sessionOptionsService,
      calculator: scheduledTaskOccurrenceCalculator,
      commands: scheduledCommandService,
      clock: clock,
    );
    final scheduledTaskFailurePushListener = ScheduledTaskFailurePushListener(
      source: scheduledTaskRunService.failures.map(
        (failure) => (taskId: failure.taskId, taskName: failure.taskName, reason: failure.reason),
      ),
      contentBuilder: pushContentBuilder,
      dispatcher: pushDispatcher,
    );
    final pluginEventListener = PluginEventListener(
      source: _pluginRuntime.backendEvents,
      dispatcher: sessionEventDispatcher,
    );
    final sessionBindingCommitListener = SessionBindingCommitListener(
      source: sessionRepository.bindingCommits,
      dispatcher: sessionEventDispatcher,
    );
    final sessionOptionsCreationRefreshListener = SessionOptionsCreationRefreshListener(
      source: sessionRepository.bindingCommits,
      service: sessionOptionsService,
    );
    final sessionOptionsChangedRefreshListener = SessionOptionsChangedRefreshListener(
      runtime: _pluginRuntime,
      service: sessionOptionsService,
    );
    final chatHistoryListener = ChatHistoryListener(
      source: sessionEventDispatcher.events,
      chatHistoryService: chatHistoryService,
    );
    final chatHistoryActivityListener = ChatHistoryActivityListener(
      source: catalogImportRepository.backendActivity,
      chatHistoryService: chatHistoryService,
    );
    final runningTurnListener = RunningTurnListener(
      source: sessionEventDispatcher.events,
      interruptions: sessionInterruptions,
      clock: clock,
    );
    final agentApprovalRepository = AgentApprovalRepository(random: Random.secure());
    final agentOutageRepository = AgentOutageRepository(dao: sesoriToolRecordDao, clock: clock);
    final sessionNoticeService = SessionNoticeService(
      sessions: sessionRepository,
      operations: sessionOperationDispatcher,
      prompts: sessionPromptService,
      events: sessionEventDispatcher,
      plugins: _pluginLifecycleService,
      tasks: scheduledTaskRepository,
      agents: _sesoriAgents,
      mutations: sessionMutationDispatcher,
      aborts: sessionAbortService,
      outages: agentOutageRepository,
    );
    final workListRepository = WorkListRepository(dao: sesoriToolRecordDao);
    final unreachableAgentService = UnreachableAgentService(
      agents: _sesoriAgents,
      messages: SesoriMessageRepository(dao: sesoriToolRecordDao, clock: clock),
      work: workListRepository,
      sessions: sessionRepository,
      plugins: _pluginLifecycleService,
      notices: sessionNoticeService,
    );
    final keptNoticeService = KeptNoticeService(
      notices: sessionNoticeService,
      kept: KeptNoticeRepository(dao: sesoriToolRecordDao, clock: clock, failureReporter: _failureReporter),
      unreachable: unreachableAgentService,
    );
    final permissionApprovalRetryService = PermissionApprovalRetryService(
      autoApproval: permissionAutoApprovalService,
      agents: _sesoriAgents,
      notices: sessionNoticeService,
      plugins: _pluginLifecycleService,
      retryDelays: _permissionRetryDelays,
    );
    final sideChatMergeService = SideChatMergeService(
      archivedSessionValidator: archivedSessionValidator,
      sessionRepository: sessionRepository,
      sideChatRepository: sideChatRepository,
      notices: keptNoticeService,
    );
    final agentPageRepository = AgentPageRepository(dao: AgentPagesDao(database: _database));
    final secretService = SecretService(
      ephemeral: EphemeralSecretRepository(),
      persistent: _persistentSecrets,
      agents: _sesoriAgents,
      random: Random.secure(),
    );
    final pageDraftService = PageDraftService(
      filesystem: filesystemRepository,
      images: pageImageRepository,
      imageReader: const AttachmentThumbnailBuilder(),
      secrets: secretService,
    );
    final agentPageService = AgentPageService(
      pages: agentPageRepository,
      sessions: sessionRepository,
      pageDrafts: pageDraftService,
      validator: const PageSubmissionValidator(),
      archive: archivedSessionValidator,
      notices: keptNoticeService,
      noticeBuilder: const AgentPageAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
      secrets: secretService,
    );
    final questionPageRepository = QuestionPageRepository(
      dao: SesoriQuestionPageDao(database: _database),
      clock: clock,
    );
    final todoRepository = TodoRepository(
      dao: SesoriTodoDao(database: _database),
      clock: clock,
    );
    final toolGroupApprovalService = ToolGroupApprovalService(
      approvals: agentApprovalRepository,
      sessions: sessionRepository,
      agents: _sesoriAgents,
      autoApproval: permissionAutoApprovalService,
    );
    final pullRequestMonitorHost = BridgeSesoriToolHostImpl(
      groupId: SesoriToolGroupIds.prMonitor,
      store: pullRequestMonitorStore,
      notices: sessionNoticeService,
      sessions: sessionRepository,
      settings: _bridgeSettingsRepository,
      approvals: toolGroupApprovalService,
      agents: _sesoriAgents,
    );
    final commandExecutor = ProcessRunnerCommandExecutor(processRunner: _prMonitorProcessRunner);
    final ghCliApi = GhCliApi(commandExecutor: commandExecutor, network: const NetworkReachabilityApi());
    const pullRequestActivity = PullRequestActivityCalculator();
    const pullRequestReadiness = PullRequestReadinessCalculator(activity: pullRequestActivity);
    final pullRequestActions = PullRequestActionRepository(
      api: ghCliApi,
      replyTokens: ReplyTokenApi(commandExecutor: commandExecutor),
    );
    const pullRequestReports = PullRequestReportBuilder(activity: pullRequestActivity, readiness: pullRequestReadiness);
    final pullRequestWatchService = PullRequestWatchService(
      snapshots: PullRequestSnapshotRepository(api: ghCliApi),
      actions: pullRequestActions,
      watches: pullRequestWatches,
      linkedWork: BridgePullRequestLinkedWorkRepositoryImpl(work: workListRepository, agents: _sesoriAgents),
      host: pullRequestMonitorHost,
      activity: pullRequestActivity,
      readiness: pullRequestReadiness,
      reports: pullRequestReports,
      feedback: const PullRequestFeedbackBuilder(readiness: pullRequestReadiness),
      merges: PullRequestMergeService(actions: pullRequestActions, readiness: pullRequestReadiness),
      configDescriptions: const PullRequestConfigDescriptionBuilder(),
      clock: clock,
    );
    final workListService = WorkListService(
      agents: _sesoriAgents,
      work: workListRepository,
      pages: questionPageRepository,
      todos: todoRepository,
      pullRequests: pullRequestWatchService,
      notices: sessionNoticeService,
      clock: clock,
    );
    final checkInService = CheckInService(
      profiles: _sesoriProfiles,
      agents: _sesoriAgents,
      work: workListRepository,
      settings: _bridgeSettingsRepository,
      notices: sessionNoticeService,
      clock: clock,
    );
    final waitingAnswerService = WaitingAnswerService(
      agents: _sesoriAgents,
      keptNotices: keptNoticeService,
      messages: SesoriMessageRepository(dao: sesoriToolRecordDao, clock: clock),
      pages: questionPageRepository,
      todos: todoRepository,
    );
    final sessionContinuationService = SessionContinuationService(
      continuations: sessionContinuations,
      sessions: sessionRepository,
      history: chatHistoryService,
      views: sessionViews,
      operations: sessionOperationDispatcher,
      prompts: sessionPromptService,
      mutations: sessionMutationDispatcher,
      settings: _bridgeSettingsRepository,
      checkIns: checkInService,
      waiting: waitingAnswerService,
      resetBuffer: quotaResetBuffer,
      pauseRecheckDelay: const Duration(minutes: 5),
      clock: clock,
    );
    final sessionContinuationListener = SessionContinuationListener(service: sessionContinuationService);
    final dutyRepository = DutyRepository(dao: SesoriDutyDao(database: _database));
    final wakeUpsInFlight = WakeUpInFlightTracker();
    final wakeUpAdoptionService = WakeUpAdoptionService(
      wakeUps: sessionWakeUps,
      duties: dutyRepository,
      agents: _sesoriAgents,
      sessions: sessionRepository,
      projectIdentity: projectCatalogIdentityCalculator,
      calculator: scheduledTaskOccurrenceCalculator,
      mutations: sessionMutationDispatcher,
      inFlight: wakeUpsInFlight,
      localTimeZone: () => readLocalTimeZone(environment: Platform.environment),
      clock: clock,
    );
    final sessionWakeUpService = SessionWakeUpService(
      wakeUps: sessionWakeUps,
      sessions: sessionRepository,
      agents: _sesoriAgents,
      calculator: scheduledTaskOccurrenceCalculator,
      notices: sessionNoticeService,
      keptNotices: keptNoticeService,
      descriptions: const SessionWakeUpDescriptionBuilder(),
      autoApproval: permissionAutoApprovalService,
      approvals: agentApprovalRepository,
      commandDescriptions: const WakeUpCommandDescriptionBuilder(),
      commands: scheduledCommandService,
      mutations: sessionMutationDispatcher,
      adoption: wakeUpAdoptionService,
      inFlight: wakeUpsInFlight,
      localTimeZone: () => readLocalTimeZone(environment: Platform.environment),
      clock: clock,
    );
    final scheduledTaskAgentService = ScheduledTaskAgentService(
      tasks: scheduledTaskService,
      runner: scheduledTaskRunService,
      taskRepository: scheduledTaskRepository,
      sessions: sessionRepository,
      projects: projectRepository,
      history: chatHistoryService,
      approvals: agentApprovalRepository,
      descriptions: const ScheduledTaskChangeDescriptionBuilder(),
      notices: keptNoticeService,
      wakeUps: sessionWakeUpService,
      toolGroupApprovals: toolGroupApprovalService,
    );
    final sessionWakeUpTimer = SessionWakeUpTimerListener(service: sessionWakeUpService);
    final networkReachability = NetworkReachabilityRepository(api: const NetworkReachabilityApi());
    final legacyTaskAdoptionService = LegacyTaskAdoptionService(
      duties: dutyRepository,
      tasks: scheduledTaskRepository,
      taskService: scheduledTaskService,
      projects: projectRepository,
      agents: _sesoriAgents,
      sessions: sessionRepository,
      notices: sessionNoticeService,
      profiles: _sesoriProfiles,
      calculator: scheduledTaskOccurrenceCalculator,
      clock: clock,
    );
    final learningRepository = LearningRepository(
      files: const FilesystemApi(),
      directoryOf: sesoriProfileLearningDirectory,
    );
    final learningService = LearningService(
      agents: _sesoriAgents,
      learning: learningRepository,
      notices: sessionNoticeService,
      clock: clock,
    );
    final restartNoticeService = RestartNoticeService(
      profiles: _sesoriProfiles,
      agents: _sesoriAgents,
      work: workListRepository,
      sessions: sessionRepository,
      interruptions: sessionInterruptions,
      notices: sessionNoticeService,
      mutations: sessionMutationDispatcher,
    );
    final interruptedTurnListener = InterruptedTurnListener(
      readyPluginIds: _pluginLifecycleService.readyPluginIds,
      service: InterruptedTurnService(
        interruptions: sessionInterruptions,
        sessions: sessionRepository,
        chatHistory: chatHistoryService,
        mutations: sessionMutationDispatcher,
        clock: clock,
      ),
      restartNotices: restartNoticeService,
    );
    final oneOffTaskRepository = OneOffTaskRepository(dao: OneOffTaskDao(database: _database));
    final outsideSessionService = OutsideSessionService(
      oneOffTasks: oneOffTaskRepository,
      sessions: sessionRepository,
      projects: projectRepository,
      agents: _sesoriAgents,
      catalogImport: catalogImportService,
      filesystem: filesystemRepository,
    );
    final sesoriSetupService = SesoriSetupService(
      profiles: _sesoriProfiles,
      agents: _sesoriAgents,
      learning: learningService,
      pages: questionPageRepository,
      todos: todoRepository,
      sessions: sessionRepository,
      sessionCreation: sessionCreationService,
      notices: sessionNoticeService,
      plugins: _pluginLifecycleService,
      accounts: harnessAccountService,
      legacyTasks: legacyTaskAdoptionService,
      work: workListRepository,
      homeAccess: homeAccess,
      outsideSessions: outsideSessionService,
      gitBudget: SesoriSetupService.knownFolderGitBudget,
      briefWait: SesoriSetupService.openingBriefWait,
      knownFolders: KnownProjectFolderRepository(
        homeAccess: homeAccess,
        filesystem: const FilesystemApi(),
        git: gitCliApi,
      ),
    );
    final sesoriMessageHolds = SesoriMessageHoldTracker();
    final sesoriMessageService = SesoriMessageService(
      agents: _sesoriAgents,
      messages: SesoriMessageRepository(dao: sesoriToolRecordDao, clock: clock),
      notices: sessionNoticeService,
      work: workListService,
      holds: sesoriMessageHolds,
    );
    final inboxService = InboxService(
      agents: _sesoriAgents,
      profiles: _sesoriProfiles,
      pages: questionPageRepository,
      todos: todoRepository,
      pageDrafts: pageDraftService,
      validator: const PageSubmissionValidator(),
      notices: sessionNoticeService,
      answerNotices: const InboxAnswerNoticeBuilder(text: PageAnswerTextBuilder()),
      work: workListService,
      messages: sesoriMessageService,
      relays: InboxRelayRepository(dao: sesoriToolRecordDao, clock: clock),
      secrets: secretService,
      mcp: mcpRepository,
    );
    final secretRunService = SecretRunService(
      secrets: secretService,
      commands: SecretCommandRepository(shell: shellCommandApi),
      inbox: inboxService,
      agents: _sesoriAgents,
      sessions: sessionRepository,
      notices: keptNoticeService,
    );
    final dutyService = DutyService(
      agents: _sesoriAgents,
      sessions: sessionRepository,
      projectIdentity: projectCatalogIdentityCalculator,
      duties: dutyRepository,
      workList: workListService,
      notices: sessionNoticeService,
      learning: learningService,
      autoApproval: permissionAutoApprovalService,
      calculator: scheduledTaskOccurrenceCalculator,
      commands: scheduledCommandService,
      checkIns: checkInService,
      secrets: secretService,
      secretRuns: secretRunService,
      localTimeZone: () => readLocalTimeZone(environment: Platform.environment),
      clock: clock,
    );
    final dutyStateRepository = DutyStateRepository(
      files: const FilesystemApi(),
      directoryOf: sesoriDutyStateDirectory,
    );
    final agentWorktreeRepository = AgentWorktreeRepository(
      dao: SesoriAgentWorktreeDao(database: _database),
      gh: ghCliApi,
    );
    final agentWorktreeService = AgentWorktreeService(
      agents: _sesoriAgents,
      sessions: sessionRepository,
      interruptions: sessionInterruptions,
      work: workListRepository,
      projects: projectMutationService,
      projectIdentity: projectCatalogIdentityCalculator,
      worktrees: worktreeRepository,
      agentWorktrees: agentWorktreeRepository,
      calculator: const AgentWorktreeCleanupCalculator(),
      clock: clock,
    );
    final checkInTimer = CheckInTimerListener(
      service: checkInService,
      work: workListService,
      inbox: inboxService,
      loop: AgentWorkLoopService(
        profiles: _sesoriProfiles,
        agents: _sesoriAgents,
        work: workListRepository,
        interruptions: sessionInterruptions,
        continuations: sessionContinuations,
        oneOffTasks: oneOffTaskRepository,
        checkIns: checkInService,
        notices: sessionNoticeService,
        network: networkReachability,
        clock: clock,
      ),
    );
    final dutyScriptService = DutyScriptService(
      duties: dutyService,
      agents: _sesoriAgents,
      sessions: sessionRepository,
      states: dutyStateRepository,
      commands: scheduledCommandService,
      notices: keptNoticeService,
      autoApproval: permissionAutoApprovalService,
      network: networkReachability,
      secrets: secretService,
      secretRuns: secretRunService,
    );
    final restartImpactService = RestartImpactService(
      sessions: sessionRepository,
      agents: _sesoriAgents,
      oneOffTasks: oneOffTaskRepository,
      permissions: permissionRepository,
      questions: questionRepository,
      agentApprovals: agentApprovalRepository,
      secrets: secretService,
      secretRuns: secretRunService,
      dutyScripts: dutyScriptService,
    );
    _desktopUpdateRestartService?.provideRestartHold(hold: restartImpactService.hold);
    final desktopUpdateRestartPollListener = switch (_desktopUpdateRestartService) {
      final service? => DesktopUpdateRestartPollListener(service: service),
      null => null,
    };
    final scheduledTaskTimer = ScheduledTaskTimerListener(
      service: scheduledTaskRunService,
      duties: dutyService,
      scripts: dutyScriptService,
      worktrees: AgentWorktreeCleanupService(
        agentWorktrees: agentWorktreeRepository,
        agents: _sesoriAgents,
        worktrees: agentWorktreeService,
        clock: clock,
      ),
    );
    final issueReportService = IssueReportService(
      agents: _sesoriAgents,
      todos: todoRepository,
      projects: projectRepository,
      host: HostIdentityProvider(machineName: _bridgeRegistrationService.machineName),
      plugins: _pluginLifecycleService,
      inbox: inboxService,
    );
    final userNotificationService = UserNotificationService(
      agents: _sesoriAgents,
      todos: todoRepository,
      inbox: inboxService,
      push: pushDispatcher,
    );
    final lowDiskSpaceTimer = LowDiskSpaceTimerListener(
      service: LowDiskSpaceService(
        disk: DiskSpaceRepository(
          api: DiskSpaceApi.forPlatform(
            processRunner: _processRunner,
            platform: PlatformOs.fromOperatingSystem(operatingSystem: Platform.operatingSystem),
          ),
          homePath: resolveUserHomeDirectory(environment: Platform.environment) ?? Directory.current.path,
        ),
        profiles: _sesoriProfiles,
        agents: _sesoriAgents,
        notices: sessionNoticeService,
        notifications: userNotificationService,
      ),
    );
    final inboxHandledPushListener = InboxHandledPushListener(
      source: inboxService.handledItems.map((item) => (itemId: item.itemId, announcedAt: item.announcedAt)),
      dispatcher: pushDispatcher,
    );
    final inboxPushListener = InboxPushListener(
      source: Rx.merge([
        for (final (kind, items) in [
          (InboxPushKind.filed, inboxService.filedItems),
          (InboxPushKind.reminder, inboxService.remindedItems),
        ])
          items.map(
            (item) => (
              kind: kind,
              profileName: item.profileName,
              item: (kind: item.kind, itemId: item.itemId, profileId: item.profileId),
              announcedAt: item.announcedAt,
              title: item.title,
              priority: item.priority,
            ),
          ),
      ]),
      contentBuilder: pushContentBuilder,
      dispatcher: pushDispatcher,
    );
    final addedMcpSignInRepository = AddedMcpSignInRepository(
      api: AddedMcpSignInApi(
        limit: AddedMcpSignInApi.defaultLimit,
        lookup: InternetAddress.lookup,
      ),
      clock: clock,
    );
    final addedMcpServerService = AddedMcpServerService(
      servers: _addedMcpServers,
      connections: AddedMcpConnectionRepository(
        createClient: AddedMcpClient.new,
        useLimit: AddedMcpConnectionRepository.defaultUseLimit,
        idleLimit: AddedMcpConnectionRepository.defaultIdleLimit,
      ),
      tokens: AddedMcpTokenService(servers: _addedMcpServers, signIns: addedMcpSignInRepository, clock: clock),
      agents: _sesoriAgents,
      notices: sessionNoticeService,
    );
    final addedMcpSetupService = AddedMcpSetupService(
      agents: _sesoriAgents,
      servers: addedMcpServerService,
      inbox: inboxService,
      notices: sessionNoticeService,
      texts: const AddedMcpSetupTextBuilder(text: PageAnswerTextBuilder()),
    );
    final addedMcpSignInService = AddedMcpSignInService(
      signIns: addedMcpSignInRepository,
      servers: addedMcpServerService,
      setup: addedMcpSetupService,
      openLimit: AddedMcpSignInService.defaultOpenLimit,
    );
    final addedToolService = AddedToolService(agents: _sesoriAgents, servers: addedMcpServerService);
    final agentOutageService = AgentOutageService(
      agents: _sesoriAgents,
      outages: agentOutageRepository,
      sessions: sessionRepository,
      views: sessionViews,
      accounts: harnessAccountService,
      plugins: _pluginLifecycleService,
      notices: keptNoticeService,
      push: pushDispatcher,
      texts: const AgentOutageTextBuilder(),
    );
    final sesoriAgentService = SesoriAgentService(
      agents: _sesoriAgents,
      learning: learningService,
      setup: sesoriSetupService,
      sessionCreation: sessionCreationService,
      sessions: sessionRepository,
      options: sessionOptionsService,
      providers: providerRepository,
      projectIdentity: projectCatalogIdentityCalculator,
      projects: projectMutationService,
      notices: sessionNoticeService,
      keptNotices: keptNoticeService,
      outages: agentOutageService,
      messages: sesoriMessageService,
      work: workListService,
      addedTools: addedToolService,
      outsideSessions: outsideSessionService,
      sessionMutations: sessionMutationDispatcher,
      autoApproval: permissionAutoApprovalService,
      duties: dutyRepository,
      dutyStates: dutyStateRepository,
      secretRuns: secretRunService,
      secrets: secretService,
      profiles: _sesoriProfiles,
      pageImages: pageImageRepository,
      inbox: inboxService,
      continuations: sessionContinuationService,
      wakeUpAdoption: wakeUpAdoptionService,
      abort: sessionAbortService,
      sends: sessionSendService,
      prompts: sessionPromptService,
      harnessAccounts: harnessAccountService,
      handoffs: HarnessHandoffService(
        sessions: sessionRepository,
        history: chatHistoryService,
        transcripts: transcriptRepository,
        markdown: const SessionTranscriptMarkdownBuilder(),
        clock: clock,
        summaryTimeout: const Duration(minutes: 3),
      ),
      handoffRecords: HarnessHandoffRepository(dao: sesoriToolRecordDao, clock: clock),
      messageHolds: sesoriMessageHolds,
      clock: clock,
    );
    final oneOffTaskService = OneOffTaskService(
      tasks: oneOffTaskRepository,
      agents: _sesoriAgents,
      sessions: sessionRepository,
      interruptions: sessionInterruptions,
      continuations: sessionContinuations,
      agentService: sesoriAgentService,
      sessionCreation: sessionCreationService,
      history: chatHistoryService,
      notices: keptNoticeService,
      settings: _bridgeSettingsRepository,
      projectIdentity: projectCatalogIdentityCalculator,
      clock: clock,
    );
    final toolGroups = <SesoriToolGroup>[
      ScheduledTaskToolGroup(agent: scheduledTaskAgentService, formatter: const ScheduledTaskToolResultFormatter()),
      PageToolGroup(pages: agentPageService),
      WakeUpToolGroup(wakeUps: sessionWakeUpService),
      PullRequestMonitorToolGroup(
        watches: pullRequestWatchService,
        poller: PullRequestPollListener(service: pullRequestWatchService, host: pullRequestMonitorHost),
        reports: pullRequestReports,
        configDescriptions: const PullRequestConfigDescriptionBuilder(),
      ),
      AgentToolGroup(
        agents: sesoriAgentService,
        outsideSessions: outsideSessionService,
        worktrees: agentWorktreeService,
        outages: agentOutageService,
        oneOffTasks: oneOffTaskService,
      ),
      MessageToolGroup(messages: sesoriMessageService, outages: agentOutageService),
      WorkToolGroup(work: workListService),
      InboxToolGroup(
        inbox: inboxService,
        reports: issueReportService,
        notifications: userNotificationService,
        canPersistSecrets: secretService.canPersist,
      ),
      DutyToolGroup(duties: dutyService),
      LearningToolGroup(learning: learningService),
      SecretToolGroup(runs: secretRunService),
      AddedToolGroup(
        tools: addedToolService,
        texts: const AddedToolTextBuilder(),
        setup: addedMcpSetupService,
        serverTexts: const AddedServerTextBuilder(),
      ),
    ];
    // Launches grant groups by SesoriToolGroupIds before these are built.
    assert(
      const ListEquality<SesoriToolGroupId>().equals([
        for (final group in toolGroups) group.id,
      ], SesoriToolGroupIds.all),
      "The orchestrator's tool groups must match SesoriToolGroupIds.all, in order.",
    );
    // Plugins mark Sesori tool calls by sesoriToolNames, which cannot see these.
    assert(
      const SetEquality<String>().equals({
        SesoriMcpRequestDispatcher.getGuideTool,
        for (final group in toolGroups)
          for (final tool in group.tools) tool.name,
      }, issueReportsEnabled ? sesoriToolNames : sesoriToolNames.difference({"report_issue"})),
      "The orchestrator's tool groups must offer exactly sesoriToolNames.",
    );
    final toolGroupSettingsService = ToolGroupSettingsService(settings: _bridgeSettingsRepository, groups: toolGroups);
    final releaseTrackSettingsService = ReleaseTrackSettingsService(
      settings: _bridgeSettingsRepository,
      updatesItself: config.updatesItself,
    );
    final sesoriMcpRequestDispatcher = SesoriMcpRequestDispatcher(
      access: SesoriMcpAccessService(
        grants: _sesoriMcpGrants,
        sessions: sessionRepository,
        agents: _sesoriAgents,
        settings: _bridgeSettingsRepository,
      ),
      groups: toolGroups,
      drainTimeout: _requestDrainTimeout,
    );
    final normalizedPluginEvents = sessionEventDispatcher.events;
    final agentQuestionGuardListener = AgentQuestionGuardListener(
      source: normalizedPluginEvents,
      guard: SesoriGuardService(agents: _sesoriAgents, questions: questionRepository, notices: keptNoticeService),
    );
    final router = RequestRouter(
      handlers: [
        HealthCheckHandler(healthRepository: healthRepository),
        GetPluginManagementHandler(lifecycleService: _pluginLifecycleService),
        PostPluginAuthenticationHandler(lifecycleService: _pluginLifecycleService),
        PostPluginAuthenticationRedirectHandler(lifecycleService: _pluginLifecycleService),
        PostPluginAuthenticationCodeHandler(lifecycleService: _pluginLifecycleService),
        PostPluginAuthenticationUseCodeHandler(lifecycleService: _pluginLifecycleService),
        DeletePluginAuthenticationHandler(lifecycleService: _pluginLifecycleService),
        PostHarnessAccountHandler(harnessAccountService: harnessAccountService),
        PostHarnessAccountAuthenticationHandler(harnessAccountService: harnessAccountService),
        DeleteHarnessAccountHandler(harnessAccountService: harnessAccountService),
        PatchHarnessAccountHandler(harnessAccountService: harnessAccountService),
        GetHarnessAccountSessionCountHandler(harnessAccountService: harnessAccountService),
        PatchPluginIdleTimeoutHandler(lifecycleService: _pluginLifecycleService),
        GetBridgeSettingsHandler(
          settingsRepository: _bridgeSettingsRepository,
          toolGroupSettingsService: toolGroupSettingsService,
          releaseTrackSettingsService: releaseTrackSettingsService,
          sleepPreventionService: _sleepPreventionService,
        ),
        GetPullRequestRefreshSettingsHandler(settingsService: pullRequestRefreshSettingsService),
        PatchBridgeSettingsHandler(
          pullRequestRefreshSettingsService: pullRequestRefreshSettingsService,
          yoloSettingsService: yoloSettingsService,
          toolGroupSettingsService: toolGroupSettingsService,
          releaseTrackSettingsService: releaseTrackSettingsService,
          sleepPreventionService: _sleepPreventionService,
          checkInService: checkInService,
        ),
        PostMcpInventoryHandler(mcpRepository: mcpRepository),
        PostMcpEntryActionHandler(mcpService: mcpService),
        GetMcpAuthenticationHandler(service: mcpAuthenticationService),
        PostMcpAuthenticationHandler(service: mcpAuthenticationService),
        PostMcpAuthenticationContinueHandler(service: mcpAuthenticationService),
        PostMcpAuthenticationCancelHandler(service: mcpAuthenticationService),
        PostPluginLifecycleCommandHandler(lifecycleService: _pluginLifecycleService),
        GetPluginsHandler(lifecycleService: _pluginLifecycleService, bridgeIdProvider: _bridgeRegistrationService),
        GetWeeklyAllowancesHandler(repository: WeeklyAllowanceRepository(runtime: _pluginRuntime)),
        PostSessionOptionsHandler(
          service: sessionOptionsService,
          pluginIds: pluginComposition.sessionOptionsScopeById.keys.toSet(),
        ),
        GetCurrentProjectHandler(projectRepository: projectRepository),
        GetProjectsHandler(projectActivityService: projectActivityService),
        GetCommandsHandler(sessionRepository: sessionRepository),
        GetSessionStatusesHandler(sessionRepository: sessionRepository),
        GetChildSessionsHandler(sessionRepository: sessionRepository, sessionViews: sessionViews),
        GetSessionHandler(sessionViews: sessionViews, sessionRepository: sessionRepository),
        GetSessionAttachmentHandler(chatHistoryService: chatHistoryService),
        GetSessionMessagesHandler(
          chatHistoryService: chatHistoryService,
          sessionPromptService: sessionPromptService,
          streamingTextTracker: streamingTextTracker,
        ),
        GetSessionMessagesThroughHandler(chatHistoryService: chatHistoryService),
        GetSessionMessageWindowHandler(
          chatHistoryService: chatHistoryService,
          streamingTextTracker: streamingTextTracker,
        ),
        VoiceSummaryHandler(voiceSummaryService: voiceSummaryService),
        GetSessionPromptIndexHandler(chatHistoryService: chatHistoryService),
        GetSessionPromptPageHandler(chatHistoryService: chatHistoryService),
        SearchSessionPromptsHandler(chatHistoryService: chatHistoryService),
        SearchSessionHandler(chatSearchService: chatSearchService),
        GetSessionToolOutputHandler(chatHistoryService: chatHistoryService),
        GetSessionsHandler(sessionViews: sessionViews, sessionRepository: sessionRepository),
        GetSessionPageHandler(
          sessionViews: sessionViews,
          sessionRepository: sessionRepository,
          scheduledTasks: scheduledTaskRepository,
        ),
        CreateSessionHandler(sessionCreationService: sessionCreationService, sessionViews: sessionViews),
        RenameSessionHandler(sessionMutationDispatcher: sessionMutationDispatcher, sessionViews: sessionViews),
        SetSessionAutoContinuationHandler(service: sessionContinuationService),
        SetSessionApprovalOverrideHandler(yoloSettingsService: yoloSettingsService, sessionViews: sessionViews),
        SetSessionPinnedHandler(sessionMutationDispatcher: sessionMutationDispatcher, sessionViews: sessionViews),
        CancelSessionWakeUpHandler(wakeUps: sessionWakeUpService, sessionViews: sessionViews),
        StopPullRequestWatchHandler(watches: pullRequestWatchService, sessionViews: sessionViews),
        SetPullRequestWatchAutoMergeHandler(watches: pullRequestWatchService, sessionViews: sessionViews),
        GetPullRequestWatchesHandler(sessionViews: sessionViews),
        MoveSessionPinHandler(sessionMutationDispatcher: sessionMutationDispatcher, sessionViews: sessionViews),
        MarkSessionSeenHandler(sessionUnseenService: sessionUnseenService),
        UpdateSessionArchiveStatusHandler(
          sessionViews: sessionViews,
          sessionLifecycleService: sessionLifecycleService,
          sessionUnseenService: sessionUnseenService,
        ),
        DeleteSessionHandler(sessionDeletionService: sessionDeletionService),
        SendPromptHandler(sessionPromptService: sessionPromptService),
        RewindSessionHandler(sessionPromptService: sessionPromptService),
        ForkSessionHandler(sessionForkService: sessionForkService),
        SendToSessionHandler(sessionSendService: sessionSendService),
        GetQueuedPromptsHandler(sessionRepository: sessionRepository),
        CancelQueuedPromptHandler(sessionPromptService: sessionPromptService),
        RetryQueuedPromptHandler(sessionPromptService: sessionPromptService),
        AbortSessionHandler(sessionAbortService: sessionAbortService),
        StartSessionProcessHandler(sessionPromptService: sessionPromptService),
        GetSideChatsHandler(sideChatRepository: sideChatRepository),
        AskSideQuestionHandler(sideQuestionService: sideQuestionService),
        MergeSideChatHandler(sideChatMergeService: sideChatMergeService),
        GetScheduledTasksHandler(scheduledTaskService: scheduledTaskService),
        CreateScheduledTaskHandler(scheduledTaskService: scheduledTaskService),
        UpdateScheduledTaskHandler(scheduledTaskService: scheduledTaskService),
        SetScheduledTaskEnabledHandler(scheduledTaskService: scheduledTaskService),
        DeleteScheduledTaskHandler(scheduledTaskService: scheduledTaskService),
        GetScheduledTaskRunsHandler(scheduledTaskService: scheduledTaskService),
        RunScheduledTaskNowHandler(scheduledTaskRunService: scheduledTaskRunService),
        GetProvidersHandler(repository: providerRepository),
        PostAgentsHandler(repository: agentRepository),
        GetSessionQuestionsHandler(questionRepository: questionRepository, agentPageService: agentPageService),
        GetSessionExternalActionsHandler(service: pendingInteractionService),
        GetSessionFormsHandler(service: pendingInteractionService),
        GetSessionPermissionsHandler(
          permissionRepository: permissionRepository,
          permissionAutoApprovalService: permissionAutoApprovalService,
          scheduledTaskAgentService: scheduledTaskAgentService,
        ),
        ReplyToQuestionHandler(
          agentPageService: agentPageService,
          pendingInteractionService: pendingInteractionService,
        ),
        ReplyToExternalActionHandler(service: pendingInteractionService),
        ReplyToFormHandler(service: pendingInteractionService),
        DeclineFormHandler(service: pendingInteractionService),
        RejectQuestionHandler(
          agentPageService: agentPageService,
          pendingInteractionService: pendingInteractionService,
        ),
        LookupPageHandler(agentPageService: agentPageService),
        SubmitPageHandler(agentPageService: agentPageService),
        ReplyToPermissionHandler(
          scheduledTaskAgentService: scheduledTaskAgentService,
          pendingInteractionService: pendingInteractionService,
        ),
        StopAcceptingEditsHandler(permissionRepository: permissionRepository),
        StopBackgroundCommandHandler(sessionRepository: sessionRepository),
        RenameProjectHandler(projectRepository: projectRepository),
        CreateProjectHandler(projectMutationService: projectMutationService),
        OpenProjectHandler(projectMutationService: projectMutationService),
        HideProjectHandler(projectMutationService: projectMutationService),
        GetSesoriHandler(setup: sesoriSetupService),
        PostSesoriSetupHandler(setup: sesoriSetupService),
        PostSesoriProfileHandler(setup: sesoriSetupService),
        GetAgentsHandler(agents: sesoriAgentService),
        PostAgentPauseHandler(agents: sesoriAgentService),
        PostAgentResumeHandler(agents: sesoriAgentService),
        PostAgentModelHandler(agents: sesoriAgentService),
        PostAgentHarnessHandler(agents: sesoriAgentService),
        PostAgentAccountHandler(agents: sesoriAgentService),
        GetAgentWorkHandler(work: workListService),
        GetCalendarHandler(duties: dutyService),
        GetAgentSkillsHandler(learning: learningService),
        GetAgentWorktreesHandler(worktrees: agentWorktreeService),
        PostAgentWorktreeRemoveHandler(worktrees: agentWorktreeService),
        GetSkillsHandler(learning: learningService),
        UnshareSkillHandler(learning: learningService),
        GetInboxHandler(inbox: inboxService),
        GetInboxSettledPagesHandler(inbox: inboxService),
        GetInboxSettledTodosHandler(inbox: inboxService),
        OpenInboxPageHandler(inbox: inboxService),
        SetInboxItemReadHandler(inbox: inboxService),
        SnoozeInboxItemHandler(inbox: inboxService),
        SubmitInboxPageHandler(inbox: inboxService),
        ReturnInboxPageHandler(inbox: inboxService),
        RejectInboxPageHandler(inbox: inboxService),
        SettleTodoHandler(inbox: inboxService),
        AskTodoHandler(inbox: inboxService),
        AnswerApprovalHandler(inbox: inboxService, setup: addedMcpSetupService),
        GetSecretsHandler(runs: secretRunService),
        RemoveSecretHandler(runs: secretRunService),
        SetSecretAlwaysAllowedHandler(runs: secretRunService),
        AllowSecretForTimeHandler(runs: secretRunService),
        UpdateSecretHandler(runs: secretRunService),
        GetAddedMcpServersHandler(servers: addedMcpServerService),
        AddAddedMcpServerHandler(servers: addedMcpServerService),
        CancelAddedMcpServerAddHandler(servers: addedMcpServerService),
        RemoveAddedMcpServerHandler(servers: addedMcpServerService),
        StartAddedMcpSignInHandler(signIns: addedMcpSignInService),
        FinishAddedMcpSignInHandler(signIns: addedMcpSignInService),
        CancelAddedMcpSignInHandler(signIns: addedMcpSignInService),
        GetBaseBranchHandler(projectRepository: projectRepository),
        SetBaseBranchHandler(projectRepository: projectRepository),
        FilesystemSuggestionsHandler(filesystemRepository: filesystemRepository),
        ReadFilePreviewHandler(filesystemRepository: filesystemRepository),
        ReadFilePartHandler(filesystemRepository: filesystemRepository),
        CreateDirectoryHandler(filesystemRepository: filesystemRepository),
        StartCatalogImportHandler(service: catalogImportService),
        CancelCatalogImportHandler(service: catalogImportService),
        GetCatalogImportStatusesHandler(service: catalogImportService),
        // Only a Desktop-supervised bridge offers these; others answer 404.
        if (_desktopUpdateRestartService case final desktopUpdateRestartService?) ...[
          GetDesktopUpdateHandler(service: desktopUpdateRestartService),
          RestartDesktopToUpdateHandler(service: desktopUpdateRestartService),
          CancelDesktopRestartHandler(service: desktopUpdateRestartService),
        ],
        GetRestartImpactHandler(service: restartImpactService),
        GetHostUpdateHandler(service: _hostUpdateService),
        CheckHostUpdateHandler(service: _hostUpdateService),
        RestartHostUpdateHandler(service: _hostUpdateService),
      ],
    );
    final routedRequestDispatcher = RoutedRequestDispatcher(router: router, drainTimeout: _requestDrainTimeout);

    final session = OrchestratorSession._(
      pluginLifecycleService: _pluginLifecycleService,
      sesoriAgents: _sesoriAgents,
      harnessAccountService: harnessAccountService,
      harnessAccountsListener: HarnessAccountsListener(
        harnessAccountService: harnessAccountService,
        pluginLifecycleService: _pluginLifecycleService,
      ),
      sessionContinuationService: sessionContinuationService,
      sessionContinuationListener: sessionContinuationListener,
      sessionWakeUpTimer: sessionWakeUpTimer,
      oneOffTaskTimer: OneOffTaskTimerListener(service: oneOffTaskService),
      checkInTimer: checkInTimer,
      lowDiskSpaceTimer: lowDiskSpaceTimer,
      desktopUpdateRestartPollListener: desktopUpdateRestartPollListener,
      scheduledCommandService: scheduledCommandService,
      config: config,
      client: _client,
      pluginEvents: normalizedPluginEvents,
      pluginEventListener: pluginEventListener,
      sessionBindingCommitListener: sessionBindingCommitListener,
      keptPromptRemovalListener: keptPromptRemovalListener,
      sessionMutationListener: sessionMutationListener,
      chatHistoryListener: chatHistoryListener,
      chatHistoryActivityListener: chatHistoryActivityListener,
      sesoriMcpRequests: _sesoriMcpRequests,
      sesoriMcpRequestDispatcher: sesoriMcpRequestDispatcher,
      prMonitorProcessRunner: _prMonitorProcessRunner,
      toolGroups: toolGroups,
      inboxActionDecisionListener: InboxActionDecisionListener(
        decisions: inboxService.actionDecisions,
        agents: sesoriAgentService,
      ),
      addedMcpServerService: addedMcpServerService,
      addedMcpSignInService: addedMcpSignInService,
      secretRunService: secretRunService,
      secretExpiryListener: SecretExpiryListener(expired: secretService.expired, runs: secretRunService),
      secretRunAnswerListener: SecretRunAnswerListener(inbox: inboxService, runs: secretRunService),
      toolApprovalFilingListener: ToolApprovalFilingListener(
        toolApprovals: toolGroupApprovalService,
        inbox: inboxService,
      ),
      toolApprovalSettlementListener: ToolApprovalSettlementListener(
        inbox: inboxService,
        toolApprovals: toolGroupApprovalService,
      ),
      addedMcpSignInTodoListener: AddedMcpSignInTodoListener(servers: addedMcpServerService, inbox: inboxService),
      mcpSignInTodoListener: McpSignInTodoListener(
        completed: mcpAuthenticationService.completed,
        inbox: inboxService,
      ),
      workLinkPullRequestListener: WorkLinkPullRequestListener(
        settled: pullRequestWatchService.settled,
        work: workListService,
      ),
      skillBundleListener: SesoriSkillBundleListener(
        settings: _bridgeSettingsRepository,
        groups: toolGroups,
        skillBundles: _skillBundles,
      ),
      toolGroupApprovalService: toolGroupApprovalService,
      agentApprovalRepository: agentApprovalRepository,
      agentPageRepository: agentPageRepository,
      runningTurnListener: runningTurnListener,
      waitingPromptService: waitingPromptService,
      interruptedTurnListener: interruptedTurnListener,
      unreachableAgentListener: UnreachableAgentListener(
        source: sessionNoticeService.noticeReaches,
        events: sessionEventDispatcher.events,
        service: unreachableAgentService,
        sesori: UnreachableSesoriService(
          agents: _sesoriAgents,
          outages: agentOutageRepository,
          sessions: sessionRepository,
          plugins: _pluginLifecycleService,
          push: pushDispatcher,
          computerName: () => _bridgeRegistrationService.machineName,
        ),
      ),
      refusedTurnListener: RefusedTurnListener(
        events: sessionEventDispatcher,
        stoppedSessionIds: sessionAbortService.abortStartedSessions,
        plugins: _pluginLifecycleRepository,
        service: RefusedTurnService(
          agents: _sesoriAgents,
          notices: sessionNoticeService,
          waiting: waitingAnswerService,
          unreachable: unreachableAgentService,
          events: sessionEventDispatcher,
        ),
      ),
      missingToolsListener: MissingToolsListener(
        events: sessionEventDispatcher.events,
        stoppedSessions: sessionAbortService.abortStartedSessions,
        service: MissingToolsService(
          agents: _sesoriAgents,
          sessions: sessionRepository,
          grants: _sesoriMcpGrants,
          notices: sessionNoticeService,
          keptNotices: keptNoticeService,
        ),
      ),
      declinedFormListener: DeclinedFormListener(
        events: sessionEventDispatcher,
        service: DeclinedFormService(notices: sessionNoticeService),
      ),
      harnessAccountRemovalListener: HarnessAccountRemovalListener(
        harnessAccountService: harnessAccountService,
        agentOutageService: agentOutageService,
      ),
      agentOutageListener: AgentOutageListener(
        events: sessionEventDispatcher.events,
        stoppedSessions: sessionAbortService.abortStartedSessions,
        service: agentOutageService,
      ),
      agentOutageService: agentOutageService,
      sesoriDeliveryListener: SesoriDeliveryListener(
        readyPluginIds: _pluginLifecycleService.readyPluginIds,
        agents: sesoriAgentService,
        messages: sesoriMessageService,
        work: workListService,
        inbox: inboxService,
        legacyTasks: legacyTaskAdoptionService,
        keptNotices: keptNoticeService,
      ),
      sesoriAgentService: sesoriAgentService,
      workListService: workListService,
      legacyTaskAdoptionService: legacyTaskAdoptionService,
      wakeUpAdoptionService: wakeUpAdoptionService,
      agentQuestionGuardListener: agentQuestionGuardListener,
      sesoriSetupService: sesoriSetupService,
      chatHistoryService: chatHistoryService,
      streamingTextTracker: streamingTextTracker,
      sessionOptionsCreationRefreshListener: sessionOptionsCreationRefreshListener,
      sessionOptionsChangedRefreshListener: sessionOptionsChangedRefreshListener,
      sessionOptionsService: sessionOptionsService,
      sessionEventDispatcher: sessionEventDispatcher,
      connectionNotificationPolicies: _connectionNotificationPolicies,
      pluginRuntime: _pluginRuntime,
      interactionPushListener: interactionPushListener,
      firstSessionMilestones: firstSessionMilestoneService,
      turnUsageAnalytics: turnUsageAnalyticsService,
      firstSessionTurnListener: FirstSessionTurnListener(
        agents: _sesoriAgents,
        milestone: firstSessionMilestoneService,
      ),
      scheduledTaskActivity: scheduledTaskActivity,
      maintenanceListener: maintenanceListener,
      accessTokenProvider: _accessTokenProvider,
      tokenRefresher: _tokenRefresher,
      bridgeRegistrationService: _bridgeRegistrationService,
      deviceKeyDirectory: _deviceKeyDirectory,
      sessionEncryptor: sessionEncryptor,
      keyExchangeManager: keyExchangeManager,
      sseManager: sseManager,
      routedRequestDispatcher: routedRequestDispatcher,
      mapper: BridgeEventMapper(failureReporter: _failureReporter),
      sessionPromptService: sessionPromptService,
      catalogImportProgress: catalogImportService.progress,
      sessionOptionsCacheUpdates: sessionOptionsService.cacheUpdates,
      pluginManagementSnapshotTokens: _pluginLifecycleService.managementSnapshotTokens,
      pluginInstallProgress: _pluginLifecycleService.installProgress,
      pluginAuthenticationProgress: _pluginLifecycleService.authenticationProgress,
      mcpService: mcpService,
      mcpAuthenticationService: mcpAuthenticationService,
      scheduledTaskService: scheduledTaskService,
      scheduledTaskRunService: scheduledTaskRunService,
      dutyService: dutyService,
      dutyScriptService: dutyScriptService,
      pullRequestWatchesChanged: pullRequestWatchService.watchesChanged,
      scheduledTaskTimer: scheduledTaskTimer,
      scheduledTaskFailurePushListener: scheduledTaskFailurePushListener,
      inboxService: inboxService,
      secretService: secretService,
      inboxPushListener: inboxPushListener,
      inboxHandledPushListener: inboxHandledPushListener,
      localWireEventsController: localWireEventsController,
      bytesSentController: bytesSentController,
      failureReporter: _failureReporter,
      sessionRepository: sessionRepository,
      viewedSessionPluginWarmupListener: viewedSessionPluginWarmupListener,
      signInRecheckListener: SignInRecheckListener(pluginLifecycleRepository: _pluginLifecycleRepository),
      voiceSummaryService: voiceSummaryService,
      chatSearchService: chatSearchService,
      sessionUnseenService: sessionUnseenService,
      sessionViewTracker: sessionViewTracker,
      projectActivityService: projectActivityService,
      permissionAutoApprovalService: permissionAutoApprovalService,
      permissionApprovalRetryService: permissionApprovalRetryService,
      pendingInteractionService: pendingInteractionService,
      sessionAbortService: sessionAbortService,
      sessionOperationDispatcher: sessionOperationDispatcher,
      sessionMutationDispatcher: sessionMutationDispatcher,
      sessionCreationService: sessionCreationService,
      sessionSendService: sessionSendService,
      statusNotifier: _statusNotifier,
      desktopUpdateRestartService: _desktopUpdateRestartService,
      hostUpdateService: _hostUpdateService,
      reconnectBackoff: _reconnectBackoff,
      startupRetryService: _startupRetryService,
    );
    return (
      session: session,
      catalogImportService: catalogImportService,
      catalogHydrationListener: catalogHydrationListener,
      deletedSessionStorageCleanupService: deletedSessionStorageCleanupService,
      chatHistoryReconcileService: ChatHistoryReconcileService(
        sessionRepository: sessionRepository,
        chatHistoryService: chatHistoryService,
      ),
      scratchRepository: scratchRepository,
      promptPartDeliveryService: promptPartDeliveryService,
      scheduledCommandService: scheduledCommandService,
      routedRequestDispatcher: routedRequestDispatcher,
      sessionRepository: sessionRepository,
      sessionUnseenService: sessionUnseenService,
      sessionViewTracker: sessionViewTracker,
      chatSearchService: chatSearchService,
      chatSearchListener: ChatSearchListener(
        source: chatHistoryRepository.messagesWritten,
        chatSearchService: chatSearchService,
      ),
      chatHistoryService: chatHistoryService,
      runningTurnListener: runningTurnListener,
      restartNoticeService: restartNoticeService,
      waitingPromptService: waitingPromptService,
    );
  }

  static List<int> _generateRoomKey() {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
  }

  Future<LocalSessionEvent> _mapLocalMutation({
    required LocalSessionMutation mutation,
    required SessionViewService sessionViews,
  }) async {
    final session = switch (mutation) {
      SessionDeleted() || SessionContinuationUpdated() || SessionMessagesRewound() => mutation.session,
      SessionTitleUpdated() ||
      SessionApprovalOverrideUpdated() ||
      SessionPinnedUpdated() ||
      SessionAccountUpdated() ||
      SessionInterruptionUpdated() ||
      SessionArmingUpdated() ||
      SessionArchived() => await sessionViews.enrich(session: mutation.session),
    };
    return (
      pluginId: session.pluginId,
      events: switch (mutation) {
        SessionTitleUpdated() => [BridgeSseSessionUpdated(info: session.toJson(), titleChanged: true)],
        SessionContinuationUpdated() ||
        SessionApprovalOverrideUpdated() ||
        SessionPinnedUpdated() ||
        SessionAccountUpdated() ||
        SessionInterruptionUpdated() ||
        SessionArmingUpdated() => [
          BridgeSseSessionUpdated(info: session.toJson(), titleChanged: false),
        ],
        SessionDeleted() => [BridgeSseSessionDeleted(info: session.toJson())],
        // Open lists and session pages on other devices learn the archive from
        // the updated session. A backend may keep reporting an archived session
        // running or waiting, so the summary, which drops archived sessions, is
        // rebuilt at once too.
        SessionArchived() => [
          BridgeSseSessionUpdated(info: session.toJson(), titleChanged: false),
          const BridgeSseProjectUpdated(),
        ],
        // Each removal is stored and fanned out like a backend's own.
        SessionMessagesRewound(:final removedMessageIds) => [
          for (final messageId in removedMessageIds)
            BridgeSseMessageRemoved(sessionID: session.id, messageID: messageId, isUnreadNotice: false),
        ],
      },
    );
  }
}

bool _gitPathExists({required String gitPath}) {
  return FileSystemEntity.typeSync(gitPath) != FileSystemEntityType.notFound;
}

enum OrchestratorSessionStartResult() {
  ready,
  cancelled,
}

/// A running bridge session with immutable runtime state.
///
/// Created by [Orchestrator.create]. Call [start] once, capture
/// [waitUntilStopped] immediately, and use [cancel] to shut down gracefully.
class OrchestratorSession._({
  required final PluginLifecycleService _pluginLifecycleService,
  required final SesoriAgentRepository _sesoriAgents,
  required Stream<BridgeConnectionNotificationPolicy> connectionNotificationPolicies,
  required final BridgeConfig config,
  required final RelayClient _client,
  required final Stream<NormalizedSourcedBridgeEvent> _pluginEvents,
  required final PluginEventListener _pluginEventListener,
  required final SessionBindingCommitListener _sessionBindingCommitListener,
  required final HarnessAccountService _harnessAccountService,
  required final HarnessAccountsListener _harnessAccountsListener,
  required final KeptPromptRemovalListener _keptPromptRemovalListener,
  required final SessionMutationListener _sessionMutationListener,
  required final ChatHistoryListener _chatHistoryListener,
  required final ChatHistoryActivityListener _chatHistoryActivityListener,
  required Stream<SesoriMcpInboundRequest> sesoriMcpRequests,
  required final SesoriMcpRequestDispatcher _sesoriMcpRequestDispatcher,
  required final ProcessRunner _prMonitorProcessRunner,
  required final List<SesoriToolGroup> _toolGroups,
  required final SesoriSkillBundleListener _skillBundleListener,
  required final InboxActionDecisionListener _inboxActionDecisionListener,
  required final AddedMcpSignInTodoListener _addedMcpSignInTodoListener,
  required final McpSignInTodoListener _mcpSignInTodoListener,
  required final AddedMcpServerService _addedMcpServerService,
  required final AddedMcpSignInService _addedMcpSignInService,
  required final SecretRunService _secretRunService,
  required final SecretExpiryListener _secretExpiryListener,
  required final SecretRunAnswerListener _secretRunAnswerListener,
  required final ToolApprovalFilingListener _toolApprovalFilingListener,
  required final ToolApprovalSettlementListener _toolApprovalSettlementListener,
  required final WorkLinkPullRequestListener _workLinkPullRequestListener,
  required final ToolGroupApprovalService _toolGroupApprovalService,
  required final AgentApprovalRepository _agentApprovalRepository,
  required final AgentPageRepository _agentPageRepository,
  required final RunningTurnListener _runningTurnListener,
  required final WaitingPromptService _waitingPromptService,
  required final InterruptedTurnListener _interruptedTurnListener,
  required final UnreachableAgentListener _unreachableAgentListener,
  required final HarnessAccountRemovalListener _harnessAccountRemovalListener,
  required final AgentOutageListener _agentOutageListener,
  required final AgentOutageService _agentOutageService,
  required final RefusedTurnListener _refusedTurnListener,
  required final MissingToolsListener _missingToolsListener,
  required final DeclinedFormListener _declinedFormListener,
  required final SesoriDeliveryListener _sesoriDeliveryListener,
  required final SesoriAgentService _sesoriAgentService,
  required final WorkListService _workListService,
  required final LegacyTaskAdoptionService _legacyTaskAdoptionService,
  required final WakeUpAdoptionService _wakeUpAdoptionService,
  required final AgentQuestionGuardListener _agentQuestionGuardListener,
  required final SesoriSetupService _sesoriSetupService,
  required final ChatHistoryService _chatHistoryService,
  required final StreamingTextTracker _streamingTextTracker,
  required final SessionOptionsCreationRefreshListener _sessionOptionsCreationRefreshListener,
  required final SessionOptionsChangedRefreshListener _sessionOptionsChangedRefreshListener,
  required final SessionOptionsService _sessionOptionsService,
  required final SessionEventDispatcher _sessionEventDispatcher,
  required final PluginRuntime _pluginRuntime,
  required final InteractionPushListener _interactionPushListener,
  required final FirstSessionMilestoneService _firstSessionMilestones,
  required final TurnUsageAnalyticsService _turnUsageAnalytics,
  required final FirstSessionTurnListener _firstSessionTurnListener,
  required final ScheduledTaskActivityTracker _scheduledTaskActivity,
  required final MaintenancePushListener _maintenanceListener,
  required final AccessTokenProvider _accessTokenProvider,
  required final TokenRefresher _tokenRefresher,
  required final BridgeRegistrationService _bridgeRegistrationService,
  required final DeviceKeyDirectoryRepository _deviceKeyDirectory,
  required final SessionEncryptor _sessionEncryptor,
  required final KeyExchangeManager _keyExchangeManager,
  required final SSEManager _sseManager,
  required final RoutedRequestDispatcher _routedRequestDispatcher,
  required final BridgeEventMapper _mapper,
  required final SessionPromptService _sessionPromptService,
  required final SessionContinuationService _sessionContinuationService,
  required final SessionContinuationListener _sessionContinuationListener,
  required final SessionWakeUpTimerListener _sessionWakeUpTimer,
  required final OneOffTaskTimerListener _oneOffTaskTimer,
  required final CheckInTimerListener _checkInTimer,
  required final LowDiskSpaceTimerListener _lowDiskSpaceTimer,
  required final DesktopUpdateRestartPollListener? _desktopUpdateRestartPollListener,
  required final ScheduledCommandService _scheduledCommandService,
  required final McpService _mcpService,
  required final McpAuthenticationService _mcpAuthenticationService,
  required final ScheduledTaskService _scheduledTaskService,
  required final ScheduledTaskRunService _scheduledTaskRunService,
  required final DutyService _dutyService,
  required final DutyScriptService _dutyScriptService,
  required Stream<Set<String>> pullRequestWatchesChanged,
  required final ScheduledTaskTimerListener _scheduledTaskTimer,
  required final ScheduledTaskFailurePushListener _scheduledTaskFailurePushListener,
  required final InboxService _inboxService,
  required final SecretService _secretService,
  required final InboxPushListener _inboxPushListener,
  required final InboxHandledPushListener _inboxHandledPushListener,
  required Stream<CatalogImportProgress> catalogImportProgress,
  required Stream<SessionOptionsCacheUpdate> sessionOptionsCacheUpdates,
  required Stream<String> pluginManagementSnapshotTokens,
  required Stream<PluginInstallProgressUpdate> pluginInstallProgress,
  required Stream<PluginAuthenticationProgressUpdate> pluginAuthenticationProgress,
  required final StreamController<int> _bytesSentController,
  required final StreamController<SesoriSseEvent> _localWireEventsController,
  required final FailureReporter _failureReporter,
  required final SessionRepository _sessionRepository,
  required final ViewedSessionPluginWarmupListener _viewedSessionPluginWarmupListener,
  required final SignInRecheckListener _signInRecheckListener,
  required final VoiceSummaryService _voiceSummaryService,
  required final ChatSearchService _chatSearchService,
  required final SessionUnseenService _sessionUnseenService,
  required final SessionViewTracker _sessionViewTracker,
  required final ProjectActivityService _projectActivityService,
  required final PermissionAutoApprovalService _permissionAutoApprovalService,
  required final PermissionApprovalRetryService _permissionApprovalRetryService,
  required final PendingInteractionService _pendingInteractionService,
  required final SessionAbortService _sessionAbortService,
  required final SessionOperationDispatcher _sessionOperationDispatcher,
  required final SessionMutationDispatcher _sessionMutationDispatcher,
  required final SessionCreationService _sessionCreationService,
  required final SessionSendService _sessionSendService,
  required final ControlStatusNotifier? _statusNotifier,
  required final DesktopUpdateRestartService? _desktopUpdateRestartService,
  required final HostUpdateService _hostUpdateService,
  required final ReconnectBackoffPolicy _reconnectBackoff,
  required final BridgeStartupRetryService _startupRetryService,
}) {
  // ignore: cancel_subscriptions - cancelled by the failure-isolated session drain.
  final CompositeSubscription _subscriptions = CompositeSubscription();
  StreamSubscription<NormalizedSourcedBridgeEvent>? _normalizedEventSubscription;
  final Map<String, Future<void>> _pluginEventProcessingTails = <String, Future<void>>{};
  final PendingOperations _inFlightRelayCompletions = PendingOperations();

  /// Part captures dispatched without awaiting, kept observable so shutdown
  /// does not close the history database out from under a finalized write.
  final PendingOperations _pendingPartCaptures = PendingOperations();
  final Map<String, int> _inFlightRouteCounts = <String, int>{};
  Future<void> _projectsSummaryTail = Future<void>.value();
  final Random _backoffJitter = Random();
  Future<void>? _lifecycleFuture;

  /// Completes once every tool group's [SesoriToolGroup.start] has returned.
  Future<void>? _toolGroupsStarted;
  RelayConnection? _relayConnection;
  Future<void>? _shutdownRelayCloseFuture;

  bool _cancelled = false;

  /// When the first [cancel] was requested. Used only for shutdown timing
  /// diagnostics (the logger emits no timestamps, so durations are explicit).
  DateTime? _cancelRequestedAt;

  /// Completes when [cancel] is first called so reconnect waits wake promptly.
  final Completer<void> _shutdownCompleter = Completer<void>();
  final Completer<void> _firstPhoneConnectedCompleter = Completer<void>();

  this {
    connectionNotificationPolicies
        .listen((policy) => _client.updateConnectionNotificationPolicy(policy: policy))
        .addTo(_subscriptions);
    // The dispatcher turns every failure into a reply, and respond logs its own.
    sesoriMcpRequests
        .listen((request) async {
          await request.respond(
            reply: await _sesoriMcpRequestDispatcher.dispatch(token: request.token, body: request.body),
          );
        })
        .addTo(_subscriptions);
    _mcpAuthenticationService.changes
        .listen((_) => _enqueueWireEvent(const SesoriSseEvent.mcpAuthenticationChanged()))
        .addTo(_subscriptions);
    Rx.merge([_scheduledTaskService.changes, _scheduledTaskRunService.changes])
        .listen((_) => _enqueueWireEvent(const SesoriSseEvent.scheduledTasksChanged()))
        .addTo(_subscriptions);
    _inboxService.countChanges
        .listen(
          (counts) => _enqueueWireEvent(
            SesoriSseEvent.sesoriInboxCounts(
              profileId: counts.profileId,
              questions: counts.questions,
              todos: counts.todos,
              unread: counts.unread,
            ),
          ),
        )
        .addTo(_subscriptions);
    Rx.merge([
      _sesoriSetupService.profileChanges,
      _sesoriAgentService.orchestratorMoves,
      _sesoriAgentService.rosterChanges,
      _agentOutageListener.changes,
      _secretRunService.secretChanges,
      _addedMcpServerService.changes,
    ]).listen((_) => _enqueueWireEvent(const SesoriSseEvent.sesoriProfilesChanged())).addTo(_subscriptions);
    _hostUpdateService.changes
        .listen((status) => _enqueueWireEvent(SesoriSseEvent.hostUpdateChanged(status: status)))
        .addTo(_subscriptions);
    _desktopUpdateRestartService?.changes
        .listen((offer) => _enqueueWireEvent(SesoriSseEvent.desktopUpdateChanged(offer: offer)))
        .addTo(_subscriptions);
    _desktopUpdateRestartService?.idleRestarts
        .listen((update) => _enqueueWireEvent(SesoriSseEvent.desktopUpdateRestartStarted(update: update)))
        .addTo(_subscriptions);
    // The PR monitor cannot reach the session mutations, so its sessions'
    // marks follow from here, as wake-ups' do from their service.
    pullRequestWatchesChanged
        .listen((sessionIds) {
          for (final sessionId in sessionIds) {
            unawaited(_sessionMutationDispatcher.armingUpdated(sessionId: sessionId));
          }
          _enqueueWireEvent(const SesoriSseEvent.pullRequestWatchesChanged());
        })
        .addTo(_subscriptions);
    _workListService.listChanges
        .listen((agentId) => _enqueueWireEvent(SesoriSseEvent.workListChanged(agentId: agentId)))
        .addTo(_subscriptions);
    _mcpAuthenticationService.inventoryChanges
        .listen(
          (change) =>
              _enqueueWireEvent(SesoriSseEvent.mcpInventoryChanged(pluginId: change.pluginId, scope: change.scope)),
        )
        .addTo(_subscriptions);
    _mcpService.inventoryChanges
        .listen((change) {
          _enqueueWireEvent(SesoriSseEvent.mcpInventoryChanged(pluginId: change.pluginId, scope: change.scope));
        })
        .addTo(_subscriptions);
    catalogImportProgress
        .listen((progress) {
          _enqueueWireEvent(SesoriSseEvent.catalogImportProgress(progress: progress));
        })
        .addTo(_subscriptions);
    sessionOptionsCacheUpdates
        .listen((update) {
          _enqueueWireEvent(
            SesoriSseEvent.sessionOptionsUpdated(
              pluginId: update.pluginId,
              projectId: update.projectId,
            ),
          );
        })
        .addTo(_subscriptions);
    pluginManagementSnapshotTokens
        .listen((snapshotToken) {
          _enqueueWireEvent(SesoriSseEvent.pluginManagementChanged(snapshotToken: snapshotToken));
        })
        .addTo(_subscriptions);
    pluginInstallProgress
        .listen((update) {
          _enqueueWireEvent(
            SesoriSseEvent.pluginInstallProgress(
              pluginId: update.pluginId,
              phase: update.phase,
              percent: update.percent,
              receivedBytes: update.receivedBytes,
              totalBytes: update.totalBytes,
              message: update.message,
            ),
          );
        })
        .addTo(_subscriptions);
    pluginAuthenticationProgress
        .listen((update) {
          _enqueueWireEvent(
            SesoriSseEvent.pluginAuthenticationProgress(
              pluginId: update.pluginId,
              progress: update.progress,
            ),
          );
        })
        .addTo(_subscriptions);
    _sessionPromptService.promptDefaultsChanges
        .listen((change) {
          _enqueueWireEvent(
            SesoriSseEvent.sessionPromptDefaultsChanged(
              sessionID: change.sessionId,
              promptDefaults: change.promptDefaults,
            ),
          );
        })
        .addTo(_subscriptions);
  }

  /// Broadcast stream of byte counts emitted each time data is sent to a phone.
  ///
  /// Includes both API responses and SSE events. Subscribe to this stream to
  /// track bandwidth (e.g. with [BandwidthTracker]).
  Stream<int> get bytesSent => _bytesSentController.stream;
  Stream<SesoriSseEvent> get localWireEvents => _localWireEventsController.stream;

  /// Completes after the first phone finishes key exchange or resume and can
  /// send encrypted bridge traffic.
  Future<void> get firstPhoneConnected => _firstPhoneConnectedCompleter.future;
  RoutedRequestDispatcher get routedRequestDispatcher => _routedRequestDispatcher;

  /// Completes when [beginShutdown] starts the graceful shutdown, so the
  /// composition root can start the ordered shutdown coordinator (agent-work
  /// interrupt, backstop deadline) the moment the session begins tearing down.
  Future<void> get shutdownRequested => _shutdownCompleter.future;

  Future<OrchestratorSessionStartResult> start() {
    if (_lifecycleFuture != null) {
      return Future.error(StateError("OrchestratorSession has already started"), StackTrace.current);
    }

    // A v1.16 app can still make tasks once Sesori is set up; each becomes a
    // duty as soon as it is stored.
    _legacyTaskAdoptionService.adoptOnChanges().addTo(_subscriptions);
    _scheduledTaskFailurePushListener.start();
    _inboxPushListener.start();
    _inboxHandledPushListener.start();
    _normalizedEventSubscription = _pluginEvents.listen(
      (source) {
        unawaited(_processPluginEventInOrder(source));
      },
      onError: (Object e, StackTrace st) {
        Log.w("plugin event stream error", e, st);
        _reportFailure(
          error: e,
          stackTrace: st,
          uniqueIdentifier: "bridge.plugin.events",
          reason: "plugin event stream failure",
          information: const [],
        );
      },
      onDone: () {
        Log.w("plugin event stream closed");
      },
    );
    _sessionMutationListener.start();
    _chatHistoryListener.start();
    _runningTurnListener.start();
    // Before anything sends a notice.
    _unreachableAgentListener.start();
    _harnessAccountRemovalListener.start();
    _agentOutageListener.start();
    _refusedTurnListener.start();
    _missingToolsListener.start();
    _declinedFormListener.start();
    _sessionBindingCommitListener.start();
    _harnessAccountsListener.start();
    _pluginEventListener.start();
    _sessionOptionsCreationRefreshListener.start();
    _sessionOptionsChangedRefreshListener.start();
    _viewedSessionPluginWarmupListener.start();
    _signInRecheckListener.start();
    _chatHistoryActivityListener.start();
    _sessionContinuationListener.start();
    _scheduledTaskTimer.start();
    _sessionWakeUpTimer.start();
    _oneOffTaskTimer.start();
    _checkInTimer.start();
    _lowDiskSpaceTimer.start();
    _desktopUpdateRestartPollListener?.start();
    // Before the PR monitor starts polling, so no settled PR is missed.
    _workLinkPullRequestListener.start();
    _toolGroupsStarted = _startToolGroups();
    _skillBundleListener.start();
    // After the mutation listener, so a resolution's announcement reaches
    // clients.
    _interruptedTurnListener.start();
    _agentQuestionGuardListener.start();
    // Before _recoverSesori, whose deliveries emit the decisions a
    // restart left unclaimed.
    _inboxActionDecisionListener.start();
    _addedMcpSignInTodoListener.start();
    _mcpSignInTodoListener.start();
    _secretExpiryListener.start();
    // Answers are heard before any approval is filed; filing starts once the
    // approvals an earlier bridge left are withdrawn.
    _secretRunAnswerListener.start();
    _toolApprovalSettlementListener.start();
    unawaited(_toolApprovalFilingListener.start());
    // Withdraws the secret run approvals an earlier bridge left: their
    // secrets went with it. The duties' go first, quietly, as each duty asks
    // again when next due.
    unawaited(_dutyScriptService.start().then((_) => _secretRunService.start()));
    unawaited(_recoverSesori());
    final readiness = Completer<OrchestratorSessionStartResult>();
    final lifecycleFuture = Future<void>.microtask(
      () => _runLifecycle(readiness: readiness),
    );
    _lifecycleFuture = lifecycleFuture;
    lifecycleFuture.ignore();
    return readiness.future;
  }

  /// Repairs a profile whose orchestrator is missing, deletes the one-off
  /// duties that fired before one-offs deleted themselves, then delivers every
  /// opening notice, message, work-list change, inbox answer and reassignment request that
  /// waited across the restart, so a recovered orchestrator gets what was
  /// sent to it. What a harness refuses goes out once it is ready again.
  Future<void> _recoverSesori() async {
    try {
      await _sesoriSetupService.ensureOrchestrators();
    } on Object catch (error, stackTrace) {
      Log.w("Could not recover Sesori's orchestrators", error, stackTrace);
    }
    // Tasks a failed adoption left, or a v1.16 app made while this bridge was
    // off; the notice below asks the orchestrator to give them owners.
    await _legacyTaskAdoptionService.adoptPending();
    // Sesori's sessions use duties; the wake-up timer leaves theirs for this.
    await _wakeUpAdoptionService.adoptPending();
    try {
      await _dutyService.deleteFiredOneOffs();
    } on Object catch (error, stackTrace) {
      Log.w("Could not delete the one-off duties that already fired", error, stackTrace);
    }
    _sesoriDeliveryListener.start();
  }

  /// Starts the groups in order, so one that fails to start leaves the
  /// others working.
  Future<void> _startToolGroups() async {
    for (final group in _toolGroups) {
      try {
        await group.start();
      } on Object catch (error, stackTrace) {
        Log.e("Tool group ${group.id.value} failed to start", error, stackTrace);
      }
    }
  }

  Future<void> _disposeToolGroups() async {
    await _toolGroupsStarted;
    for (final group in _toolGroups) {
      try {
        await group.dispose();
      } on Object catch (error, stackTrace) {
        Log.w("Tool group ${group.id.value} failed to stop", error, stackTrace);
      }
    }
  }

  Future<void> waitUntilStopped() {
    final lifecycleFuture = _lifecycleFuture;
    if (lifecycleFuture == null) {
      return Future.error(StateError("OrchestratorSession has not started"), StackTrace.current);
    }
    return lifecycleFuture;
  }

  Future<void> _runLifecycle({
    required Completer<OrchestratorSessionStartResult> readiness,
  }) async {
    Object? firstError;
    StackTrace? firstStackTrace;

    try {
      await _startAndServe(readiness: readiness);
    } on Object catch (error, stackTrace) {
      if (!_cancelled) {
        firstError = error;
        firstStackTrace = stackTrace;
      }
    }

    try {
      await _teardown();
    } on Object catch (error, stackTrace) {
      firstError ??= error;
      firstStackTrace ??= stackTrace;
    }

    if (!readiness.isCompleted) {
      if (_cancelled) {
        readiness.complete(OrchestratorSessionStartResult.cancelled);
      } else {
        final error = firstError ?? StateError("OrchestratorSession stopped before becoming ready");
        final stackTrace = firstStackTrace ?? StackTrace.current;
        firstError = error;
        firstStackTrace = stackTrace;
        readiness.completeError(error, stackTrace);
      }
    }

    if (firstError case final error?) {
      Error.throwWithStackTrace(error, firstStackTrace ?? StackTrace.current);
    }
  }

  Future<void> _startAndServe({
    required Completer<OrchestratorSessionStartResult> readiness,
  }) async {
    final activePhoneIncarnations = <int, Object>{};

    // Before any client's request, so a new prompt goes out after the older ones.
    _keptPromptRemovalListener.start();
    await _sessionPromptService.recoverWaitingPrompts();

    Log.d("registering bridge with auth server...");
    await _startupRetryService.run(operation: _bridgeRegistrationService.ensureRegistered);
    Log.d("bridge registered");
    if (_cancelled) return;

    Log.d("connecting to relay...");
    final relayConnection = await _startupRetryService.run(operation: _client.connect);
    _relayConnection = relayConnection;
    Log.d("relay connected");
    if (_cancelled) {
      await _closeAndForgetRelayConnection(connection: relayConnection);
      return;
    }

    _maintenanceListener.start();
    _projectActivityService.changes
        .listen((change) {
          _enqueueWireEvent(
            SesoriSseEvent.projectUpdated(
              projectID: change.projectId,
              updatedAt: change.updatedAt,
            ),
          );
        })
        .addTo(_subscriptions);

    await _permissionAutoApprovalService.approvePending();
    final startupSummary = await _buildProjectsSummary();
    if (startupSummary != null) _feedLocalObservers(event: startupSummary, permissionAsker: null);
    _chatHistoryService.historyRefreshes
        .listen((refresh) {
          // An outside turn may have switched agent or model. Sent first, so
          // the refresh that follows already sees the new selection.
          if (refresh.replayedPromptDefaults case final promptDefaults?) {
            _enqueueWireEvent(
              SesoriSseEvent.sessionPromptDefaultsChanged(sessionID: refresh.sessionId, promptDefaults: promptDefaults),
            );
          }
          _enqueueWireEvent(SesoriSseEvent.sessionHistoryRefreshed(sessionID: refresh.sessionId));
        })
        .addTo(_subscriptions);
    _chatHistoryService.notSentRequests
        .listen((request) {
          _enqueueWireEvent(_mapper.buildMessageUpdatedEvent(message: request.info));
          for (final part in request.parts) {
            _enqueueWireEvent(_mapper.buildMessagePartEvent(part: part));
          }
        })
        .addTo(_subscriptions);
    _streamingTextTracker.servedParts
        .listen((part) => _enqueueWireEvent(_mapper.buildMessagePartEvent(part: part)))
        .addTo(_subscriptions);
    // An agent's task approval travels as an ordinary permission request,
    // and its session waits on the user until it settles.
    _agentApprovalRepository.events
        .listen((event) {
          final permissionEvent = switch (event) {
            AgentApprovalAsked(:final permission) => SesoriSseEvent.permissionAsked(
              requestID: permission.id,
              sessionID: permission.sessionID,
              displaySessionId: permission.displaySessionId,
              tool: permission.tool,
              description: permission.description,
              allowAlways: permission.allowAlways,
            ),
            AgentApprovalSettled(:final requestId, :final sessionId, :final displaySessionId, :final reply) =>
              SesoriSseEvent.permissionReplied(
                requestID: requestId,
                sessionID: sessionId,
                displaySessionId: displaySessionId,
                reply: reply.name,
              ),
          };
          final sessionId = switch (event) {
            AgentApprovalAsked(:final permission) => permission.sessionID,
            AgentApprovalSettled(:final sessionId) => sessionId,
          };
          unawaited(_deliverAgentRequestEvent(event: permissionEvent, sessionId: sessionId));
        })
        .addTo(_subscriptions);
    // A page travels as a marker question, and its session waits on the
    // user until the page is answered or dismissed.
    _agentPageRepository.events
        .listen((event) {
          final questionEvent = switch (event) {
            AgentPageAsked(:final page) => _questionAsked(question: page.toPendingQuestion()),
            AgentPageSettled(:final page, outcome: AgentPageAnswered()) => SesoriSseEvent.questionReplied(
              requestID: page.id,
              sessionID: page.sessionId,
              displaySessionId: page.displaySessionId,
            ),
            AgentPageSettled(:final page, outcome: AgentPageDismissed()) => SesoriSseEvent.questionRejected(
              requestID: page.id,
              sessionID: page.sessionId,
              displaySessionId: page.displaySessionId,
            ),
          };
          final sessionId = switch (event) {
            AgentPageAsked(:final page) || AgentPageSettled(:final page) => page.sessionId,
          };
          unawaited(_deliverAgentRequestEvent(event: questionEvent, sessionId: sessionId));
        })
        .addTo(_subscriptions);
    // A send starting or ending changes its source's row on every client.
    _sessionSendService.sendingChanges
        .listen((_) => unawaited(_buildAndEnqueueProjectsSummaryInOrder()))
        .addTo(_subscriptions);
    for (final queues in [_sessionSendService.queuedRequests, _waitingPromptService.queueChanges]) {
      queues
          .listen(
            (queue) => _enqueueWireEvent(
              _mapper.buildQueuedPromptsEvent(sessionId: queue.sessionId, prompts: queue.prompts),
            ),
          )
          .addTo(_subscriptions);
    }
    _sessionUnseenService.unseenChanges
        .listen((change) {
          _enqueueWireEvent(
            SesoriSseEvent.sessionUnseenChanged(
              projectID: change.projectId,
              sessionId: change.sessionId,
              unseen: change.unseen,
              projectHasUnseenChanges: change.projectHasUnseenChanges,
              lastUserActivityAt: change.lastUserActivityAt,
            ),
          );
        })
        .addTo(_subscriptions);
    // Live re-auth: when the token provider emits a token whose auth IDENTITY
    // differs from the one the relay socket is actually authenticated with
    // (supervised mode: a later GUI token pull observes an account switch;
    // standalone: a re-login as another user picked up by the next refresh),
    // drop the relay so the reconnect loop below re-authenticates on the fresh
    // token — the same path a relay-side disconnect drives, so both triggers
    // stay symmetric.
    //
    // Identity-gated on purpose: the relay validates the JWT once at connect
    // and never re-checks it for the lifetime of the socket, so a routine
    // same-user token rotation (TokenService refreshing near expiry during
    // metadata generation or push sends, or a routine GUI token pull)
    // keeps the open socket fully valid. Dropping it would disconnect every
    // phone mid-flight for nothing — see [_requiresRelayReauth].
    _accessTokenProvider.tokenStream
        .where(_requiresRelayReauth)
        .listen((token) => unawaited(_reauthenticateRelay()))
        .addTo(_subscriptions);

    Console.status("Relay:  ${config.relayURL}");
    // The desktop upgrade checks in .github/scripts wait for this exact line.
    Console.status("Waiting for relay events...");

    await _serveRelayConnections(
      readiness: readiness,
      initialConnection: relayConnection,
      activePhoneIncarnations: activePhoneIncarnations,
    );
  }

  Future<void> _teardown() async {
    _sessionEventDispatcher.beginShutdown();
    _routedRequestDispatcher.beginShutdown();
    _sessionCreationService.beginShutdown();
    _sessionSendService.beginShutdown();
    _voiceSummaryService.beginShutdown();
    _chatSearchService.beginShutdown();
    // First, so a tool call or group waiting on the user's Allow ends now
    // instead of holding up the drains below.
    _toolGroupApprovalService.dispose();
    final teardownSw = Stopwatch()..start();
    (Object, StackTrace)? firstTeardownFailure;

    Future<void> attempt(FutureOr<void> Function() action) async {
      try {
        await action();
      } on Object catch (error, stackTrace) {
        firstTeardownFailure ??= (error, stackTrace);
      }
    }

    final cancelRequestedAt = _cancelRequestedAt;
    final sinceCancelMs = cancelRequestedAt == null ? null : clock.now().difference(cancelRequestedAt).inMilliseconds;
    Log.i("Disconnecting...");
    Log.d(
      "[shutdown] session teardown begin "
      "(${sinceCancelMs == null ? "no cancel timestamp" : "${sinceCancelMs}ms since cancel()"}"
      "${_inFlightRelayWorkDiagnostic(separator: ", ")})",
    );
    await Future.wait([
      attempt(_subscriptions.cancel),
      attempt(_mcpAuthenticationService.dispose),
      attempt(_sessionContinuationListener.dispose),
      attempt(_scheduledTaskTimer.dispose),
      attempt(_sessionWakeUpTimer.dispose),
      attempt(_oneOffTaskTimer.dispose),
      attempt(_checkInTimer.dispose),
      attempt(_lowDiskSpaceTimer.dispose),
      attempt(() => _desktopUpdateRestartPollListener?.dispose()),
      attempt(_sessionBindingCommitListener.dispose),
      attempt(_harnessAccountsListener.dispose),
      attempt(_chatHistoryActivityListener.dispose),
      attempt(_runningTurnListener.dispose),
      attempt(_interruptedTurnListener.dispose),
      attempt(_unreachableAgentListener.dispose),
      attempt(_harnessAccountRemovalListener.dispose),
      attempt(() async {
        await _agentOutageListener.dispose();
        await _agentOutageService.dispose();
      }),
      attempt(_refusedTurnListener.dispose),
      attempt(_missingToolsListener.dispose),
      attempt(_declinedFormListener.dispose),
      attempt(_sesoriDeliveryListener.dispose),
      attempt(_agentQuestionGuardListener.dispose),
    ]);
    Log.v("[shutdown] event producers cancelled (+${teardownSw.elapsedMilliseconds}ms)");
    final drainSw = Stopwatch()..start();
    // Each dispatcher answers what is still running once its timeout passes,
    // and the relay completions end with those answers.
    await Future.wait([
      attempt(_routedRequestDispatcher.drain),
      attempt(_inFlightRelayCompletions.drain),
      attempt(_sesoriMcpRequestDispatcher.drain),
    ]);
    Log.i("[shutdown] request drain finished in ${drainSw.elapsedMilliseconds}ms");
    // Before the groups are disposed, because the PR monitor's dispose joins
    // its poll, which may be waiting on a `gh` that hangs. Its commands (`gh`
    // and the reply token command) only talk to GitHub, so killing one leaves
    // no local file half written; git and other commands run elsewhere and
    // finish.
    _prMonitorProcessRunner.close();
    // After the drain, so no tool call is still running in a group unless
    // the drain gave up on it, and before the database closes.
    await attempt(_disposeToolGroups);
    await Future.wait([
      attempt(_mcpService.dispose),
      attempt(_scheduledTaskService.dispose),
      attempt(_scheduledTaskRunService.dispose),
      attempt(_dutyService.dispose),
      attempt(_dutyScriptService.dispose),
      // Kills running commands so shutdown does not wait out their timeout.
      attempt(_scheduledCommandService.dispose),
      // Kills running secret commands too.
      attempt(_secretRunService.dispose),
      attempt(_addedMcpSignInService.dispose),
      attempt(_addedMcpServerService.dispose),
      attempt(_agentApprovalRepository.dispose),
      attempt(_agentPageRepository.dispose),
      attempt(_secretService.dispose),
    ]);
    Log.v(
      "[shutdown] routed requests and relay completions drained "
      "(+${teardownSw.elapsedMilliseconds}ms)",
    );
    await attempt(_sessionCreationService.drain);
    Log.v("[shutdown] late session titles drained (+${teardownSw.elapsedMilliseconds}ms)");
    // A harness finishes the message it was writing when the shutdown
    // interrupts its turn. That text is stored nowhere else, so plugin events
    // are heard until the interrupts are through.
    await attempt(() => _pluginRuntime.shutdownInterruptsSettled);
    await attempt(_pluginEventListener.dispose);
    Log.v("[shutdown] interrupted turns stored (+${teardownSw.elapsedMilliseconds}ms)");
    await attempt(() => Future.wait(_pluginEventProcessingTails.values));
    // Before the event stream closes: that ends a stored notice's wait for its
    // turn's end, and the next one stored would then still be sent during the
    // shutdown.
    _sessionOperationDispatcher.beginShutdown();
    await attempt(_sessionOperationDispatcher.dispose);
    Log.v("[shutdown] session operations drained (+${teardownSw.elapsedMilliseconds}ms)");
    await attempt(_keptPromptRemovalListener.dispose);
    await attempt(_waitingPromptService.dispose);
    await attempt(_sessionMutationDispatcher.dispose);
    await attempt(_sessionMutationListener.dispose);
    await attempt(_sessionEventDispatcher.dispose);
    // After the dispatcher, whose last events it stores.
    await attempt(_chatHistoryListener.dispose);
    await attempt(() async {
      await Future.wait(_pluginEventProcessingTails.values);
      // After the tails, because a processed event may have just dispatched
      // its capture.
      await _pendingPartCaptures.drain();
    });
    await attempt(() => _normalizedEventSubscription?.cancel());
    await Future.wait([
      attempt(_permissionAutoApprovalService.dispose),
      attempt(_permissionApprovalRetryService.dispose),
      attempt(_sessionPromptService.dispose),
      attempt(_sessionAbortService.dispose),
      attempt(_harnessAccountService.dispose),
    ]);
    await attempt(_pendingInteractionService.dispose);
    await Future.wait([
      attempt(_sessionOptionsCreationRefreshListener.dispose),
      attempt(_sessionOptionsChangedRefreshListener.dispose),
    ]);
    // After its listeners, so no refresh they were still draining announces
    // onto a closed stream.
    await attempt(_sessionOptionsService.dispose);
    await attempt(_projectActivityService.dispose);
    Log.v("[shutdown] project activity service disposed (+${teardownSw.elapsedMilliseconds}ms)");
    await attempt(_firstSessionMilestones.dispose);
    await attempt(_turnUsageAnalytics.dispose);
    await attempt(_scheduledTaskFailurePushListener.dispose);
    await attempt(_inboxPushListener.dispose);
    await attempt(_inboxHandledPushListener.dispose);
    await attempt(_inboxActionDecisionListener.dispose);
    await attempt(_addedMcpSignInTodoListener.dispose);
    await attempt(_mcpSignInTodoListener.dispose);
    await attempt(_secretExpiryListener.dispose);
    await attempt(_secretRunAnswerListener.dispose);
    await attempt(_toolApprovalFilingListener.dispose);
    await attempt(_toolApprovalSettlementListener.dispose);
    await attempt(_workLinkPullRequestListener.dispose);
    // After its push and decision listeners; the SSE subscription goes with
    // the session's.
    await attempt(_inboxService.dispose);
    Log.v("[shutdown] push listeners disposed (+${teardownSw.elapsedMilliseconds}ms)");
    await attempt(_maintenanceListener.dispose);
    await Future.wait([
      attempt(_viewedSessionPluginWarmupListener.dispose),
      attempt(_signInRecheckListener.dispose),
      attempt(_skillBundleListener.dispose),
    ]);
    Log.v("[shutdown] maintenance + view listeners disposed (+${teardownSw.elapsedMilliseconds}ms)");
    // Plugin teardown is owned by BridgePlugin.shutdown(), run as the
    // shutdown coordinator's ordered step.
    Log.v("stopping sse manager...");
    await attempt(_sseManager.stop);
    Log.v("sse manager stopped (+${teardownSw.elapsedMilliseconds}ms)");
    await Future.wait([
      attempt(_localWireEventsController.close),
      attempt(_streamingTextTracker.dispose),
      attempt(_bytesSentController.close),
    ]);
    await attempt(() async {
      Log.v("closing relay client...");
      await (_shutdownRelayCloseFuture ??= _closeRelayConnection());
      Log.v("relay client closed (+${teardownSw.elapsedMilliseconds}ms)");
    });
    Log.d("[shutdown] session teardown complete (${teardownSw.elapsedMilliseconds}ms total)");
    if (firstTeardownFailure case (final error, final stackTrace)) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _serveRelayConnections({
    required Completer<OrchestratorSessionStartResult> readiness,
    required RelayConnection initialConnection,
    required Map<int, Object> activePhoneIncarnations,
  }) async {
    var connection = initialConnection;
    while (!_cancelled) {
      final iterator = StreamIterator<RelayClientMessage>(
        _client.read(connection: connection),
      );
      final firstRead = iterator.moveNext();
      if (!readiness.isCompleted) {
        _startupRetryService.markReady();
        readiness.complete(OrchestratorSessionStartResult.ready);
      }

      try {
        try {
          await _runRelayLoop(
            iterator: iterator,
            firstRead: firstRead,
            connection: connection,
            activePhoneIncarnations: activePhoneIncarnations,
          );
        } on Object catch (error, stackTrace) {
          if (_cancelled) break;
          Log.w("relay loop ended", error, stackTrace);
        }
      } finally {
        try {
          await iterator.cancel();
        } on Object catch (error, stackTrace) {
          Log.w("Failed to cancel relay read iterator", error, stackTrace);
        }
      }

      if (_cancelled) {
        break;
      }

      // 1001 with no reason is the local ping timeout (no pong within the ping
      // interval); anything else came from the relay's close frame.
      Log.w(
        "Relay connection lost (closeCode=${_client.closeCode(connection: connection)} "
        "closeReason=${_client.closeReason(connection: connection)}). Reconnecting...",
      );
      _sseManager.orphanAll();
      activePhoneIncarnations.clear();
      // Every phone connection died with the relay link; drop their view
      // declarations so no session stays "watched" by a ghost connection.
      // Phones re-assert their current view on reconnect.
      _sessionViewTracker.clearAll();

      if (_client.closeCode(connection: connection) == RelayCloseCodes.bridgeRevoked) {
        Log.w("Relay reports this bridge as revoked — re-registering with a fresh bridge id");
        await _bridgeRegistrationService.handleBridgeRevoked();
      }

      // Another bridge with this bridge's id took over its relay connection.
      // Bridges with different ids never displace this one, but a copy
      // elsewhere sharing this id (a copied data directory or a cloned
      // machine) can, so reconnect only on a long backoff so the two
      // always-on copies don't tight-loop kicking each other (ADR A22);
      // headless/VM failover is preserved because we still retry, just
      // slowly. The GUI is told separately via ControlStatusNotifier (it observes the same replaced-close on the
      // connection-state stream); this loop owns only the backoff policy.
      final takenOver = _client.closeCode(connection: connection) == RelayCloseCodes.bridgeReplaced;
      if (takenOver) {
        Console.warning(
          "Another bridge with this bridge's id (for example on a cloned machine) "
          "took over the relay connection. Retrying on a long backoff — stop the other copy to reclaim it.",
        );
      }

      var backoff = _initialBackoff(takenOver: takenOver);
      while (!_cancelled) {
        await _backoffDelay(backoff);
        if (_cancelled) {
          return;
        }

        // Don't reconnect without a usable token: in supervised mode a
        // signed-out / mid-login GUI yields no token, and reconnecting would
        // re-authenticate the relay from a stale cached token. Back off and
        // retry — a later successful refresh pull recovers.
        if (!await _refreshAccessToken()) {
          Log.w("No access token available — deferring reconnect (retrying in $backoff)");
          backoff = _nextBackoff(backoff, takenOver: takenOver);
          continue;
        }

        try {
          await _bridgeRegistrationService.ensureRegistered();
          if (_cancelled) {
            return;
          }
          await _closeAndForgetRelayConnection(connection: connection);
          if (_cancelled) {
            return;
          }
          final reconnected = await _client.connect();
          if (_cancelled) {
            await _client.closeIfCurrent(connection: reconnected);
            return;
          }
          connection = reconnected;
          _relayConnection = reconnected;
        } on Object catch (error, stackTrace) {
          Log.w("Reconnect failed (retrying in $backoff)", error, stackTrace);
          backoff = _nextBackoff(backoff, takenOver: takenOver);
          continue;
        }

        backoff = _initialBackoff(takenOver: takenOver);
        Log.i("Reconnected to relay");
        break;
      }
    }
  }

  void beginShutdown() {
    _startupRetryService.cancel();
    _routedRequestDispatcher.beginShutdown();
    _sessionCreationService.beginShutdown();
    _sessionSendService.beginShutdown();
    _voiceSummaryService.beginShutdown();
    _chatSearchService.beginShutdown();
    _permissionApprovalRetryService.stop();
    if (_cancelRequestedAt == null) {
      _cancelRequestedAt = clock.now();
      Log.d(
        "[shutdown] cancel() requested"
        "${_inFlightRelayWorkDiagnostic(separator: " — ")}",
      );
    } else {
      Log.v("[shutdown] cancel() again (already shutting down)");
    }
    _cancelled = true;
    if (!_shutdownCompleter.isCompleted) {
      _shutdownCompleter.complete();
    }
    _shutdownRelayCloseFuture ??= _closeRelayConnection();
    unawaited(_shutdownRelayCloseFuture);
  }

  Future<void> cancel() async {
    beginShutdown();
    final sw = Stopwatch()..start();
    final shutdownRelayCloseFuture = _shutdownRelayCloseFuture;
    if (shutdownRelayCloseFuture == null) {
      throw StateError("Relay shutdown was not started");
    }
    await shutdownRelayCloseFuture;
    Log.d("[shutdown] cancel(): relay client closed in ${sw.elapsedMilliseconds}ms");
  }

  Future<void> _closeRelayConnection() async {
    final connection = _relayConnection;
    if (connection == null) {
      await _client.cancelPendingConnection();
      return;
    }
    await _closeAndForgetRelayConnection(connection: connection);
  }

  /// Closes [connection] if it is still the client's current one and stops
  /// tracking it, so no later send reuses a connection that is going away.
  Future<void> _closeAndForgetRelayConnection({required RelayConnection connection}) {
    final closeFuture = _client.closeIfCurrent(connection: connection);
    if (identical(_relayConnection, connection)) {
      _relayConnection = null;
    }
    return closeFuture;
  }

  void _trackRelayCompletion({
    required Future<void> completion,
    required RouteIdentity? routeIdentity,
  }) {
    final routeLabel = routeIdentity?.diagnosticLabel;
    if (routeLabel != null) {
      _inFlightRouteCounts.update(routeLabel, (count) => count + 1, ifAbsent: () => 1);
    }

    _inFlightRelayCompletions
        .track(
          operation: () async {
            try {
              await completion;
            } finally {
              if (routeLabel != null) {
                // Counted up above before this completion was tracked.
                if (_inFlightRouteCounts[routeLabel] case final count? when count > 1) {
                  _inFlightRouteCounts[routeLabel] = count - 1;
                } else {
                  _inFlightRouteCounts.remove(routeLabel);
                }
              }
            }
          }(),
        )
        .ignore();
  }

  String _inFlightRelayWorkDiagnostic({required String separator}) {
    if (_inFlightRelayCompletions.isEmpty) return "";
    final routes = [
      for (final MapEntry(key: label, value: count) in _inFlightRouteCounts.entries)
        count == 1 ? label : "$label x$count",
    ];
    return "$separator${_inFlightRelayCompletions.length} in-flight relay completion(s)"
        "${routes.isEmpty ? "" : ": ${routes.join(", ")}"}";
  }

  Future<void> _processPluginEventInOrder(NormalizedSourcedBridgeEvent source) {
    final previous = _pluginEventProcessingTails[source.pluginId] ?? Future<void>.value();
    final release = Completer<void>();
    _pluginEventProcessingTails[source.pluginId] = release.future;
    return () async {
      await previous;
      try {
        if (!_isCurrentSource(
          pluginId: source.pluginId,
          generation: source.generation,
          allowDuringStop: source.allowDuringStop,
        )) {
          return;
        }
        await _processPluginEvent(source);
      } finally {
        final consumed = source.terminalHandoffConsumed;
        if (consumed != null && !consumed.isCompleted) consumed.complete();
        release.complete();
      }
    }();
  }

  Future<void> _processPluginEvent(NormalizedSourcedBridgeEvent source) async {
    final pluginId = source.pluginId;
    final generation = source.generation;
    final allowDuringStop = source.allowDuringStop;
    final (payload, terminalHandoff) = switch (source.event) {
      NormalizedTerminalHandoff(:final payload) => (payload, true),
      final NormalizedBridgePayload payload => (payload, false),
    };
    final eventType = switch (payload) {
      NormalizedOtherEvent(:final event) => event.runtimeType,
      NormalizedStatusEvent() ||
      NormalizedMessageEvent() ||
      NormalizedQueuedPromptsEvent() ||
      NormalizedQuotaInterruptionEvent() => payload.runtimeType,
    };
    try {
      Log.v("[sse] plugin event arrived: $eventType");
      final BridgeSseEvent event;
      switch (payload) {
        case NormalizedStatusEvent(:final sessionId, :final status):
          await _deliverNormalized(
            event: _mapper.buildSessionStatusEvent(sessionId: sessionId, status: status),
            pluginId: pluginId,
            generation: generation,
            allowDuringStop: allowDuringStop,
          );
          return;
        case NormalizedQueuedPromptsEvent(:final sessionId, :final prompts):
          await _deliverNormalized(
            event: _mapper.buildQueuedPromptsEvent(sessionId: sessionId, prompts: prompts),
            pluginId: pluginId,
            generation: generation,
            allowDuringStop: allowDuringStop,
          );
          return;
        case NormalizedQuotaInterruptionEvent(
          :final sessionId,
          :final errorMessageId,
          :final observedAt,
          :final resetAt,
        ):
          if (!terminalHandoff && generation != null) {
            await _sessionContinuationService.observeQuota(
              sessionId: sessionId,
              pluginId: pluginId,
              generation: generation,
              errorMessageId: errorMessageId,
              observedAt: observedAt,
              resetAt: resetAt,
            );
          }
          return;
        case NormalizedMessageEvent(:final message):
          if (message is MessageUser && !terminalHandoff && generation != null) {
            // Not tied to a running harness: the message can outlive its stop.
            await _sessionContinuationService.cancelPending(sessionId: message.sessionID);
          }
          await _deliverNormalized(
            event: _mapper.buildMessageUpdatedEvent(message: _sessionRepository.stampNotSentRequest(message: message)),
            pluginId: pluginId,
            generation: generation,
            allowDuringStop: allowDuringStop,
          );
          return;
        case NormalizedOtherEvent(event: final other):
          event = other;
      }

      if (event is BridgeSseSessionPromptDefaultsChanged && !terminalHandoff && generation != null) {
        await _sessionContinuationService.observeSupersedingActivity(
          sessionId: event.sessionID,
          pluginId: pluginId,
          generation: generation,
        );
      }
      if (event is BridgeSsePermissionReplied) {
        final wasShown = _permissionApprovalRetryService.settled(
          key: (pluginId: pluginId, sessionId: event.sessionID, requestId: event.requestID),
        );
        final wasAutoApproved = _permissionAutoApprovalService.consumeReply(
          requestId: event.requestID,
          sessionId: event.sessionID,
        );
        // A request the clients were shown needs its reply, or it stays listed.
        if (wasAutoApproved && !wasShown) return;
      }

      if (event is BridgeSsePermissionAsked &&
          await _permissionAutoApprovalService.isYolo(sessionId: event.sessionID)) {
        if (_cancelled) return;
        final YoloApproval approval;
        try {
          approval = await _permissionAutoApprovalService.approve(
            requestId: event.requestID,
            sessionId: event.sessionID,
          );
        } on Object catch (error, stackTrace) {
          Log.w("[permissions] auto-approving request ${event.requestID} failed; retrying", error, stackTrace);
          _retryUnapprovedPermission(
            event: event,
            pluginId: pluginId,
            generation: generation,
            allowDuringStop: allowDuringStop,
          );
          return;
        }
        switch (approval) {
          case YoloApproval.approved || YoloApproval.disposed:
            return;
          case YoloApproval.inFlight:
            // Another approval may still fail; the retry owns the request
            // until it is answered.
            _retryUnapprovedPermission(
              event: event,
              pluginId: pluginId,
              generation: generation,
              allowDuringStop: allowDuringStop,
            );
            return;
          case YoloApproval.notYolo:
          // YOLO was switched off meanwhile: shown like any other request.
        }
      }

      if (event is BridgeSseServerConnected) {
        await _projectActivityService.reconcile(pluginId: pluginId).catchError((Object e, StackTrace st) {
          Log.w("ProjectActivityService: server-connected reconciliation failed", e, st);
        });
        await _permissionAutoApprovalService.approvePending();
      }

      if (event is BridgeSseProjectUpdated && !terminalHandoff) {
        await _permissionAutoApprovalService.approvePending();
      }

      // An ended turn can strand tool parts in a non-terminal state — a
      // permission never answered, an abort, a backend process death. The
      // backend will never complete them, so finalize the stored snapshots and
      // tell subscribers before the idle event lands. A history import that
      // waited for the turn runs after them.
      if (event case BridgeSseSessionIdle(:final sessionID)) {
        await _finalizeOpenToolParts(
          sessionId: sessionID,
          pluginId: pluginId,
          generation: generation,
          allowDuringStop: allowDuringStop,
        );
        _chatHistoryService.reimportAfterTurn(sessionId: sessionID);
      }

      final refreshProjectsSummary = event is BridgeSseProjectUpdated || event is BridgeSseSessionDeleted;
      final SseEventDelivery? delivery;
      if (event is BridgeSseMessagePartUpdated) {
        delivery = await _captureAndShapePart(
          part: event.part,
          shouldCapture: () => _isCurrentSource(
            pluginId: pluginId,
            generation: generation,
            allowDuringStop: allowDuringStop,
          ),
        );
      } else {
        bool shouldCapture() => _isCurrentSource(
          pluginId: pluginId,
          generation: generation,
          allowDuringStop: allowDuringStop,
        );
        if (event case BridgeSseMessageRemoved(:final sessionID, :final messageID)) {
          await _chatHistoryService.captureMessageRemoved(
            sessionId: sessionID,
            messageId: messageID,
            shouldCapture: shouldCapture,
          );
        }
        if (event case BridgeSseMessagePartRemoved(:final sessionID, :final messageID, :final partID)) {
          await _chatHistoryService.capturePartRemoved(
            sessionId: sessionID,
            messageId: messageID,
            partId: partID,
            shouldCapture: shouldCapture,
          );
        }
        final sesoriEvent = event is BridgeSseProjectUpdated ? null : _mapper.map(event: event, pluginId: pluginId);
        delivery = sesoriEvent == null ? null : SseEventDelivery.uniform(event: sesoriEvent);
      }
      if (!_isCurrentSource(
        pluginId: pluginId,
        generation: generation,
        allowDuringStop: allowDuringStop,
      )) {
        return;
      }
      if (delivery != null) {
        await _deliverSseEvent(
          delivery: delivery,
          pluginId: pluginId,
          generation: generation,
          allowDuringStop: allowDuringStop,
        );
      } else if (!refreshProjectsSummary) {
        Log.v("[sse] mapping returned null — event dropped");
      }

      // Both trigger types mean activity changed. Rebuild from repository data
      // after delivering session.deleted so clients observe deletion first.
      if (refreshProjectsSummary) {
        if (!_isCurrentSource(
          pluginId: pluginId,
          generation: generation,
          allowDuringStop: allowDuringStop,
        )) {
          return;
        }
        await _buildAndDeliverProjectsSummaryInOrder(
          pluginId: pluginId,
          generation: generation,
          allowDuringStop: allowDuringStop,
        );
      }
    } catch (e, st) {
      Log.e("[sse] error processing event $eventType", e, st);
      _reportFailure(
        error: e,
        stackTrace: st,
        uniqueIdentifier: "sse_event_processing:$eventType",
        reason: "Failed to process SSE event",
        information: [eventType.toString()],
      );
    }
  }

  /// Retries a permission YOLO failed to approve; when the retries stop
  /// without an answer, shows it to the clients, then tells Sesori.
  void _retryUnapprovedPermission({
    required BridgeSsePermissionAsked event,
    required String pluginId,
    required int? generation,
    required bool allowDuringStop,
  }) {
    final permission = UnapprovedPermission(
      pluginId: pluginId,
      requestId: event.requestID,
      sessionId: event.sessionID,
      rootSessionId: event.displaySessionId ?? event.sessionID,
      tool: event.tool,
      description: event.description,
    );
    Future<void> showUnapproved() async {
      final outcome = await _permissionApprovalRetryService.retry(permission: permission);
      if (!outcome.surfaces || _cancelled) return;
      final sesoriEvent = _mapper.map(event: event, pluginId: pluginId);
      // Answered meanwhile: showing it now would list an answered request.
      if (!_permissionApprovalRetryService.stillWaits(key: permission.key)) return;
      if (!_isCurrentSource(pluginId: pluginId, generation: generation, allowDuringStop: allowDuringStop)) {
        // The plugin restarted meanwhile; it asks again if the request still
        // waits, and Sesori hears about it then.
        Log.w("[permissions] not showing request ${permission.requestId}: plugin $pluginId restarted meanwhile");
        return;
      }
      if (sesoriEvent == null) return;
      await _deliverNormalized(
        event: sesoriEvent,
        pluginId: pluginId,
        generation: generation,
        allowDuringStop: allowDuringStop,
      );
      _permissionApprovalRetryService.tellSesori(permission: permission, outcome: outcome);
    }

    unawaited(
      showUnapproved().catchError((Object error, StackTrace stackTrace) {
        Log.e("[permissions] could not show unapproved request ${permission.requestId}", error, stackTrace);
      }),
    );
  }

  /// Delivers a public event built from an already-normalized shared value,
  /// after the same current-source check the plugin-shaped path applies.
  Future<void> _deliverNormalized({
    required SesoriSseEvent event,
    required String pluginId,
    required int? generation,
    required bool allowDuringStop,
  }) async {
    if (!_isCurrentSource(pluginId: pluginId, generation: generation, allowDuringStop: allowDuringStop)) return;
    await _deliverSseEvent(
      delivery: SseEventDelivery.uniform(event: event),
      pluginId: pluginId,
      generation: generation,
      allowDuringStop: allowDuringStop,
    );
  }

  /// Finalizes tool parts stranded by the ended turn and delivers each
  /// rewritten part to subscribers as an ordinary part update.
  Future<void> _finalizeOpenToolParts({
    required String sessionId,
    required String pluginId,
    required int? generation,
    required bool allowDuringStop,
  }) async {
    final List<CapturedPartShapes> finalized;
    try {
      finalized = await _chatHistoryService.finalizeOpenToolParts(sessionId: sessionId);
    } catch (e, st) {
      Log.w("failed to finalize open tool parts for session $sessionId", e, st);
      return;
    }
    for (final shapes in finalized) {
      await _deliverSseEvent(
        delivery: SseEventDelivery.attachmentShaped(
          inlineEvent: _mapper.buildMessagePartEvent(part: shapes.inlinePart),
          storedReferenceEvent: _mapper.buildMessagePartEvent(part: shapes.storedReferencePart),
        ),
        pluginId: pluginId,
        generation: generation,
        allowDuringStop: allowDuringStop,
      );
    }
  }

  /// Stores one finalized part and returns the event shapes its subscribers
  /// may receive, or null when the part is not visible on the wire.
  ///
  /// Capture is the Orchestrator's job for every part, not only image-bearing
  /// ones: the parts of one message must enter the session queue in the order
  /// the plugin emitted them, and only this path observes that order once an
  /// image part has to be awaited.
  Future<SseEventDelivery?> _captureAndShapePart({
    required PluginMessagePart part,
    required bool Function() shouldCapture,
  }) async {
    if (part.type == PluginMessagePartType.unknown) return null;
    final visiblePart = part.withoutSystemContext();
    if (visiblePart == null) return null;
    final sharedPart = await _chatHistoryService.withSesoriMessageText(
      part: _mapper.mapMessagePart(part: visiblePart).withoutNoticeFrame(),
    );
    final visible = _mapper.isMessagePartVisible(part: visiblePart);
    if (!_chatHistoryService.requiresAwaitedAttachmentCapture(part: sharedPart)) {
      // Deliberately not awaited: an ordinary part's wire shape does not depend
      // on its write, and the queue it just joined preserves the order.
      final capture = _chatHistoryService.capturePart(sessionId: sharedPart.sessionID, part: sharedPart);
      unawaited(_pendingPartCaptures.track(operation: capture));
      return visible ? SseEventDelivery.uniform(event: _mapper.buildMessagePartEvent(part: sharedPart)) : null;
    }

    final captured = await _chatHistoryService.capturePartForDelivery(
      sessionId: sharedPart.sessionID,
      part: sharedPart,
      shouldCapture: shouldCapture,
    );
    if (!visible) return null;
    return switch (captured) {
      CapturedPartShapes(:final inlinePart, :final storedReferencePart) => SseEventDelivery.attachmentShaped(
        inlineEvent: _mapper.buildMessagePartEvent(part: inlinePart),
        storedReferenceEvent: _mapper.buildMessagePartEvent(part: storedReferencePart),
      ),
      // The write did not land, so no identifier is addressable. Metadata keeps
      // every subscriber within the released aggregate wire budget without
      // relying on unavailable stored sibling state.
      CapturedPartUnavailable(:final inlineFallbackPart) => SseEventDelivery.uniform(
        event: _mapper.buildMessagePartEvent(part: inlineFallbackPart),
      ),
    };
  }

  Future<void> _deliverSseEvent({
    required SseEventDelivery delivery,
    required String pluginId,
    required int? generation,
    required bool allowDuringStop,
  }) {
    return _deliverToConsumers(
      delivery: delivery,
      permissionAsker: (name: _pluginLifecycleService.displayName(pluginId: pluginId), viaSesori: false),
      isCurrent: () => _isCurrentSource(pluginId: pluginId, generation: generation, allowDuringStop: allowDuringStop),
    );
  }

  /// Delivers an event the bridge raised itself, which no plugin generation
  /// can make stale.
  Future<void> _deliverBridgeEvent({required SesoriSseEvent event, required PushPermissionAsker? permissionAsker}) {
    return _deliverToConsumers(
      delivery: SseEventDelivery.uniform(event: event),
      permissionAsker: permissionAsker,
      isCurrent: () => !_cancelled,
    );
  }

  /// Feeds local observers, the wire, unseen activity and project activity,
  /// while [isCurrent] holds.
  Future<void> _deliverToConsumers({
    required SseEventDelivery delivery,
    required PushPermissionAsker? permissionAsker,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrent()) return;
    // Bridge-local consumers observe the released inline shape; only the wire
    // is shaped per subscriber.
    final event = delivery.inlineEvent;
    final upsertSessionId = switch (event) {
      SesoriSessionCreated(:final info) || SesoriSessionUpdated(:final info) => info.id,
      SesoriServerConnected() ||
      SesoriServerHeartbeat() ||
      SesoriServerInstanceDisposed() ||
      SesoriGlobalDisposed() ||
      SesoriCatalogImportProgress() ||
      SesoriPluginManagementChanged() ||
      SesoriMcpInventoryChanged() ||
      SesoriMcpAuthenticationChanged() ||
      SesoriScheduledTasksChanged() ||
      SesoriPullRequestWatchesChanged() ||
      SesoriWorkListChanged() ||
      SesoriInboxCounts() ||
      SesoriProfilesChanged() ||
      SesoriDesktopUpdateChanged() ||
      SesoriDesktopUpdateRestartStarted() ||
      SesoriHostUpdateChanged() ||
      SesoriPluginInstallProgress() ||
      SesoriWeeklyAllowanceChanged() ||
      SesoriPluginAuthenticationProgress() ||
      SesoriSessionOptionsUpdated() ||
      SesoriSessionDeleted() ||
      SesoriSessionError() ||
      SesoriSessionCompacted() ||
      SesoriSessionHistoryRefreshed() ||
      SesoriSessionPromptSettled() ||
      SesoriSessionPromptDefaultsChanged() ||
      SesoriSessionEditsAutoAccepted() ||
      SesoriSessionStatus() ||
      SesoriCommandExecuted() ||
      SesoriSessionQueuedPrompts() ||
      SesoriMessageUpdated() ||
      SesoriMessageRemoved() ||
      SesoriMessagePartUpdated() ||
      SesoriMessagePartDelta() ||
      SesoriMessagePartRemoved() ||
      SesoriPermissionAsked() ||
      SesoriPermissionReplied() ||
      SesoriPermissionUpdated() ||
      SesoriQuestionAsked() ||
      SesoriQuestionReplied() ||
      SesoriQuestionRejected() ||
      SesoriTodoUpdated() ||
      SesoriProjectsSummary() ||
      SesoriProjectUpdated() ||
      SesoriVcsBranchUpdated() ||
      SesoriSessionUnseenChanged() ||
      SesoriFileEdited() ||
      SesoriInstallationUpdateAvailable() ||
      SesoriTuiToastShow() => null,
    };
    if (upsertSessionId != null &&
        _sessionMutationDispatcher.shouldSuppressEventsForSession(sessionId: upsertSessionId)) {
      Log.v("[sse] dropping ${event.runtimeType} for a deleting or deleted session");
      return;
    }
    Log.v(
      "[sse] mapped to: ${event.runtimeType} — enqueuing (subscribers: ${_sseManager.subscriberCount})",
    );
    _feedLocalObservers(event: event, permissionAsker: permissionAsker);
    // A newly announced root must be queryable as soon as a phone receives
    // the event; unlike other activity, its binding is mandatory first.
    if (event is SesoriSessionCreated) {
      await _routeUnseenActivity(event);
    }
    if (!isCurrent()) return;
    if (upsertSessionId != null &&
        _sessionMutationDispatcher.shouldSuppressEventsForSession(sessionId: upsertSessionId)) {
      return;
    }
    _streamingTextTracker.observe(event: event);
    _enqueueDelivery(delivery);
    if (event is! SesoriSessionCreated) {
      try {
        await _routeUnseenActivity(event);
      } catch (e, st) {
        Log.w("failed to route unseen activity for ${event.runtimeType}", e, st);
      }
    }
    try {
      await _projectActivityService.handleEvent(event: event);
    } catch (e, st) {
      Log.w("failed to route project activity for ${event.runtimeType}", e, st);
    }
  }

  /// Delivers an event of an agent's approval or page, then the projects
  /// summary, whose needs-you state it changed.
  Future<void> _deliverAgentRequestEvent({required SesoriSseEvent event, required String sessionId}) async {
    try {
      final permissionAsker = (name: await _askerName(sessionId: sessionId), viaSesori: true);
      await _deliverBridgeEvent(event: event, permissionAsker: permissionAsker);
    } on Object catch (error, stackTrace) {
      Log.w("failed to deliver an agent request event", error, stackTrace);
    }
    await _buildAndEnqueueProjectsSummaryInOrder();
  }

  /// The agent whose session is [sessionId], else the harness it runs on.
  Future<String?> _askerName({required String sessionId}) async {
    final agent = await _sesoriAgents.agentForSession(sessionId: sessionId);
    if (agent != null) return agent.name;
    final scope = await _sessionRepository.findSessionOptionsScope(sessionId: sessionId);
    return scope == null ? null : _pluginLifecycleService.displayName(pluginId: scope.pluginId);
  }

  SesoriSseEvent _questionAsked({required PendingQuestion question}) {
    return SesoriSseEvent.questionAsked(
      id: question.id,
      sessionID: question.sessionID,
      displaySessionId: question.displaySessionId,
      questions: question.questions,
      interactionKind: question.interactionKind,
    );
  }

  Future<void> _buildAndDeliverProjectsSummaryInOrder({
    required String pluginId,
    required int? generation,
    required bool allowDuringStop,
  }) {
    return _enqueueProjectsSummaryInOrder(
      operation: () async {
        if (!_isCurrentSource(pluginId: pluginId, generation: generation, allowDuringStop: allowDuringStop)) return;
        final summary = await _buildProjectsSummary();
        if (summary != null) {
          await _deliverSseEvent(
            delivery: SseEventDelivery.uniform(event: summary),
            pluginId: pluginId,
            generation: generation,
            allowDuringStop: allowDuringStop,
          );
        }
      },
    );
  }

  /// Rebuilds and sends the projects summary for a change the bridge made
  /// itself, outside any plugin's events.
  Future<void> _buildAndEnqueueProjectsSummaryInOrder() {
    return _enqueueProjectsSummaryInOrder(
      operation: () async {
        if (_cancelled) return;
        final summary = await _buildProjectsSummary();
        if (_cancelled || summary == null) return;
        _feedLocalObservers(event: summary, permissionAsker: null);
        _enqueueWireEvent(summary);
      },
    );
  }

  Future<void> _enqueueProjectsSummaryInOrder({required Future<void> Function() operation}) {
    final previous = _projectsSummaryTail;
    final release = Completer<void>();
    _projectsSummaryTail = release.future;
    return () async {
      await previous;
      try {
        await operation();
      } on Object catch (error, stackTrace) {
        // Never throws: a failed summary must not end the bridge, and the
        // next change sends a fresh one.
        Log.w("Could not send the projects summary: ${error.runtimeType}", null, stackTrace);
      } finally {
        release.complete();
      }
    }();
  }

  bool _isCurrentSource({
    required String pluginId,
    required int? generation,
    required bool allowDuringStop,
  }) {
    if (generation == null) return true;
    return _pluginRuntime.isCurrentEvent(
      pluginId: pluginId,
      generation: generation,
      allowDuringStop: allowDuringStop,
    );
  }

  void _enqueueWireEvent(SesoriSseEvent event) => _enqueueDelivery(SseEventDelivery.uniform(event: event));

  void _enqueueDelivery(SseEventDelivery delivery) {
    _sseManager.enqueueEvent(delivery: delivery);
    // The local debug stream has no capability surface of its own, so it keeps
    // the released inline shape.
    if (!_localWireEventsController.isClosed) _localWireEventsController.add(delivery.inlineEvent);
  }

  /// Builds the projects-summary SSE event: fetches the activity summary with
  /// the bridge's session→project attribution applied (so a derived plugin's
  /// worktree session badges land on the stored parent project) and wraps it
  /// via the pure mapper. Failures are recorded and yield null so the SSE
  /// pipeline keeps flowing — the summary refreshes on the next trigger.
  Future<SesoriSseEvent?> _buildProjectsSummary() async {
    try {
      return _mapper.buildProjectsSummaryEvent(
        projects: _sessionSendService.markSending(
          // Agent approvals and pages keep their sessions awaiting input,
          // even when the harness has gone idle, so the app keeps them on its
          // attention list.
          projects: await _sessionRepository.markAwaitingInput(
            projects: await _sessionRepository.getProjectActivitySummaries(),
            rootSessionIds: {
              ..._agentApprovalRepository.awaitingRootSessionIds,
              ...await _agentPageRepository.awaitingRootSessionIds(),
            },
          ),
        ),
      );
    } catch (e, st) {
      Log.e("[sse] error building projects summary", e, st);
      _reportFailure(
        error: e,
        stackTrace: st,
        uniqueIdentifier: "sse_projects_summary",
        reason: "Failed to build projects summary event",
        information: const [],
      );
      return null;
    }
  }

  /// Feeds an outgoing event to the in-process observers: question and permission pushes,
  /// the first-session milestone and, for a projects summary, the desktop
  /// status notifier and a restart that waits. [permissionAsker] is who a
  /// permission's push names.
  void _feedLocalObservers({required SesoriSseEvent event, required PushPermissionAsker? permissionAsker}) {
    _interactionPushListener.handleSseEvent(event: event, permissionAsker: permissionAsker);
    _firstSessionTurnListener.handleSseEvent(event: event);
    _scheduledTaskActivity.recordEvent(event: event);
    if (event is SesoriProjectsSummary) {
      _statusNotifier?.handleProjectsSummary(summary: event);
      _desktopUpdateRestartService?.handleActivityChanged();
    }
  }

  /// Records a non-fatal failure without waiting for the report, logging a
  /// failed report instead of letting it escape as an unhandled error.
  void _reportFailure({
    required Object error,
    required StackTrace stackTrace,
    required String uniqueIdentifier,
    required String reason,
    required List<Object> information,
  }) {
    unawaited(
      _failureReporter
          .recordFailure(
            error: error,
            stackTrace: stackTrace,
            uniqueIdentifier: uniqueIdentifier,
            fatal: false,
            reason: reason,
            information: information,
          )
          .catchError((Object reportError, StackTrace reportStackTrace) {
            Log.w("failed to report $uniqueIdentifier failure", reportError, reportStackTrace);
          }),
    );
  }

  /// Feeds an already-mapped [SesoriSseEvent] into the unseen-changes tracking.
  /// Only message activity, pending input requests, and session lifecycle
  /// events matter; everything else is ignored. A user-authored message (or a
  /// question/permission reply) advances the "last user message" timestamp in
  /// addition to general activity.
  ///
  /// Streamed part/delta events are deliberately NOT activity: `message.updated`
  /// fires when a message is created and when it completes, which is sufficient
  /// granularity for a bold indicator and keeps per-token deltas out of the
  /// write path.
  Future<void> _routeUnseenActivity(SesoriSseEvent event) async {
    switch (event) {
      case SesoriSessionCreated(:final info):
        await _sessionUnseenService.recordSessionCreated(
          sessionId: info.id,
          parentId: info.parentID,
          occurredAt: info.time?.created,
        );
      case SesoriSessionDeleted(:final info):
        await _sessionUnseenService.recordSessionDeleted(sessionId: info.id, projectId: info.projectID);
      case SesoriMessageUpdated(:final info):
        await _sessionUnseenService.recordActivity(
          sessionId: info.sessionID,
          isUserMessage: info is MessageUser,
          occurredAt: info.time?.created,
        );
      // For child/subagent requests, `displaySessionId` is the root session the
      // UI surfaces the request under and the owner of its unseen state.
      case SesoriQuestionAsked(:final sessionID, :final displaySessionId):
        await _sessionUnseenService.recordActivity(
          sessionId: displaySessionId ?? sessionID,
          isUserMessage: false,
          occurredAt: null,
        );
      case SesoriPermissionAsked(:final sessionID, :final displaySessionId):
        await _sessionUnseenService.recordActivity(
          sessionId: displaySessionId ?? sessionID,
          isUserMessage: false,
          occurredAt: null,
        );
      // Question replied/rejected and permission replied are all user responses
      // to a pending prompt, so they advance the user-interaction timestamp and
      // clear the unseen state.
      case SesoriQuestionReplied(:final sessionID, :final displaySessionId):
        await _sessionUnseenService.recordActivity(
          sessionId: displaySessionId ?? sessionID,
          isUserMessage: true,
          occurredAt: null,
        );
      case SesoriQuestionRejected(:final sessionID, :final displaySessionId):
        await _sessionUnseenService.recordActivity(
          sessionId: displaySessionId ?? sessionID,
          isUserMessage: true,
          occurredAt: null,
        );
      case SesoriPermissionReplied(:final sessionID, :final displaySessionId):
        await _sessionUnseenService.recordActivity(
          sessionId: displaySessionId ?? sessionID,
          isUserMessage: true,
          occurredAt: null,
        );
      case SesoriServerConnected() ||
          SesoriServerHeartbeat() ||
          SesoriServerInstanceDisposed() ||
          SesoriGlobalDisposed() ||
          SesoriCatalogImportProgress() ||
          SesoriPluginManagementChanged() ||
          SesoriMcpInventoryChanged() ||
          SesoriMcpAuthenticationChanged() ||
          SesoriScheduledTasksChanged() ||
          SesoriPullRequestWatchesChanged() ||
          SesoriWorkListChanged() ||
          SesoriInboxCounts() ||
          SesoriProfilesChanged() ||
          SesoriDesktopUpdateChanged() ||
          SesoriDesktopUpdateRestartStarted() ||
          SesoriHostUpdateChanged() ||
          SesoriPluginInstallProgress() ||
          SesoriWeeklyAllowanceChanged() ||
          SesoriPluginAuthenticationProgress() ||
          SesoriSessionOptionsUpdated() ||
          SesoriSessionUpdated() ||
          SesoriSessionError() ||
          SesoriSessionCompacted() ||
          SesoriSessionHistoryRefreshed() ||
          SesoriSessionPromptSettled() ||
          SesoriSessionPromptDefaultsChanged() ||
          SesoriSessionEditsAutoAccepted() ||
          SesoriSessionStatus() ||
          SesoriCommandExecuted() ||
          SesoriSessionQueuedPrompts() ||
          SesoriMessageRemoved() ||
          SesoriMessagePartUpdated() ||
          SesoriMessagePartDelta() ||
          SesoriMessagePartRemoved() ||
          SesoriPermissionUpdated() ||
          SesoriTodoUpdated() ||
          SesoriProjectsSummary() ||
          SesoriProjectUpdated() ||
          SesoriVcsBranchUpdated() ||
          SesoriSessionUnseenChanged() ||
          SesoriFileEdited() ||
          SesoriInstallationUpdateAvailable() ||
          SesoriTuiToastShow():
        // Not an unseen-relevant event.
        break;
    }
  }

  /// Force-refreshes the access token before a relay reconnect. Returns whether
  /// the reconnect may proceed.
  ///
  /// Returns `false` when the token is genuinely unavailable: either a
  /// [ControlTokenUnavailableException] (supervised mode — the GUI reported
  /// signed-out / mid-login and the service invalidated its cache), or any other
  /// refresh failure with NO usable cached token to fall back on (e.g. standalone
  /// [TokenService] whose token store was deleted on logout). In both cases the
  /// caller MUST NOT reconnect — there is no safe token to authenticate with.
  ///
  /// Returns `true` when a refresh succeeds, or when a refresh fails for a reason
  /// other than unavailability AND a usable cached token still exists (e.g.
  /// standalone [TokenService] hitting a transiently-down auth-refresh endpoint
  /// while its cached JWT is still valid) — so the reconnect proceeds with that
  /// cached token, preserving the pre-existing standalone resilience.
  ///
  /// Rethrows a 401 [TokenRefreshException]: the auth server rejected the
  /// refresh token itself (expired or revoked), so no retry can succeed, and
  /// reconnecting with the cached token would only get the relay's auth-failure
  /// close and loop. Ending the session stops the bridge so the next start signs
  /// in again.
  Future<bool> _refreshAccessToken() async {
    try {
      await _tokenRefresher.getAccessToken(forceRefresh: true);
      Log.i("Access token refreshed successfully");
      return true;
    } on ControlTokenUnavailableException catch (error, stackTrace) {
      Log.w("No access token available for reconnect", error, stackTrace);
      return false;
    } catch (e, st) {
      if (e is TokenRefreshException && e.statusCode == 401) rethrow;
      // The refresh failed for some other reason. Only reconnect if a usable
      // cached token actually exists — reading it throws when the cache is empty
      // or sign-out-invalidated, in which case there is nothing safe to reconnect
      // with and we must defer like the unavailable case above.
      final String cachedToken;
      try {
        cachedToken = _accessTokenProvider.accessToken;
      } on Object {
        Log.w("Token refresh failed and no cached token is available; deferring reconnect", e, st);
        return false;
      }
      if (cachedToken.isEmpty) {
        Log.w("Token refresh failed and the cached token is empty; deferring reconnect", e, st);
        return false;
      }
      Log.w("Token refresh failed; reconnecting with the cached token", e, st);
      return true;
    }
  }

  /// Whether a freshly emitted [token] warrants dropping the live relay socket
  /// to re-authenticate.
  ///
  /// The relay checks the JWT once at connect and never again, keyed on the
  /// `userId` claim — so an open socket authenticated as the same user stays
  /// fully valid no matter how many times the token rotates. Re-auth is needed
  /// only when the socket's authenticated identity no longer matches the token
  /// the provider now holds:
  ///
  /// - the last connect sent no auth at all (its connection-scoped
  ///   [RelayClient.lastAuthedToken] is
  ///   null — also covers a push landing in the gap between connect() and this
  ///   subscription on a never-authed socket);
  /// - the `userId` claim differs (supervised account switch, standalone
  ///   re-login as another user);
  /// - either token's identity can't be parsed — we can't prove the rotation
  ///   kept the same identity, so re-auth conservatively.
  ///
  /// An identical token (routine unchanged pull, or the reconnect path's own
  /// force-pull re-emitting the token it just authenticated with) never
  /// re-auths.
  bool _requiresRelayReauth(String token) {
    final connection = _relayConnection;
    if (connection == null) return false;
    final String? lastAuthed = _client.lastAuthedToken(connection: connection);
    if (lastAuthed == null) return true;
    if (token == lastAuthed) return false;
    final String? newUserId = parseJwtUserId(token);
    final String? authedUserId = parseJwtUserId(lastAuthed);
    if (newUserId == null || authedUserId == null) return true;
    return newUserId != authedUserId;
  }

  /// Live re-auth trigger: the token provider emitted a token for a different
  /// auth identity while the relay was connected, so the open socket is still
  /// authenticated as the old identity. Closing the relay ends the active read
  /// loop, after which the serving loop's reconnect block force-pulls the new token and
  /// reconnects — the same path a relay-side drop drives. No-op once cancelled
  /// so a token emit during shutdown can't fight teardown.
  Future<void> _reauthenticateRelay() async {
    if (_cancelled) return;
    final connection = _relayConnection;
    if (connection == null) return;
    // If the socket has already closed (closeCode is set), the read loop is
    // about to end on its own and the reconnect block will inspect the close
    // code. Don't deliberately detach it here, which would mask a bridgeRevoked
    // close and skip re-registration. Let the natural drop path handle it; the
    // fresh token is picked up on reconnect.
    if (_client.closeCode(connection: connection) != null) {
      Log.d("Token updated while the relay was already closing — letting the drop path reconnect");
      return;
    }
    Log.i("Access token updated while connected — re-authenticating relay");
    try {
      await _closeRelayConnection();
    } on Object catch (error, stackTrace) {
      // Best-effort: if the close fails the read loop still ends on the broken
      // socket and the reconnect block recovers, so log and continue.
      Log.w("Failed to close relay for token re-auth", error, stackTrace);
    }
  }

  /// Resolves an inspected key exchange against the account's device-key
  /// directory. A signed exchange must name an enrolled device key and never
  /// falls back to legacy; an unsigned one is served only while the account
  /// accepts legacy clients. Fails closed: a directory that cannot be read
  /// rejects the exchange.
  Future<KeyExchangeDecision> _decideKeyExchange({required KeyExchangeClaim claim, required int connID}) async {
    try {
      switch (claim) {
        case InvalidKeyExchangeClaim():
          return const RejectKeyExchange(reason: KeyExchangeRejectedReason.invalidSignature);
        case SignedKeyExchangeClaim(:final encodedDeviceKey):
          if (!await _deviceKeyDirectory.isEnrolled(deviceKey: encodedDeviceKey)) {
            return const RejectKeyExchange(reason: KeyExchangeRejectedReason.unknownDeviceKey);
          }
          return AcceptSignedKeyExchange(claim: claim);
        // COMPATIBILITY 2026-12-14 (v2.0.0): v1.16 apps cannot sign. Remove once legacy clients are refused for good
        // (sesori-1x-removal).
        case LegacyKeyExchangeClaim():
          if (await _deviceKeyDirectory.legacyClientsRefused()) {
            return const RejectKeyExchange(reason: KeyExchangeRejectedReason.legacyClientRefused);
          }
          // One line per legacy exchange, so the share of v1.16 apps is visible
          // before legacy clients are refused.
          Log.w("serving a legacy (unsigned) key exchange to connID=$connID (v1.16 app)");
          return AcceptLegacyKeyExchange(claim: claim);
      }
    } on Object catch (error, stackTrace) {
      Log.w("device-key directory unavailable; rejecting the key exchange from connID=$connID", error, stackTrace);
      return const RejectKeyExchange(reason: KeyExchangeRejectedReason.directoryUnavailable);
    }
  }

  Future<void> _runRelayLoop({
    required StreamIterator<RelayClientMessage> iterator,
    required Future<bool> firstRead,
    required RelayConnection connection,
    required Map<int, Object> activePhoneIncarnations,
  }) async {
    // Frames parked behind a handshake still resolving, per connection. Owned
    // by this relay connection: cleared when the loop ends, so no handshake
    // or parked frame outlives a relay reconnect.
    final pendingHandshakes = <int, List<Uint8List>>{};
    // A handshake reply that fails to send ends this loop, as it did when the
    // handshake ran inline: the failure is kept and the read is cancelled.
    (Object, StackTrace)? handshakeFailure;
    try {
      var hasMessage = await firstRead;
      while (hasMessage) {
        processMessage:
        {
          final msg = iterator.current;
          if (_cancelled) {
            return;
          }

          Log.v("relay msg: isText=${msg.isText} len=${msg.data.length}");

          if (msg.isText) {
            final Map<String, dynamic> controlJson;
            final RelayControlMessage control;
            try {
              controlJson = jsonDecodeMap(utf8.decode(msg.data));
              control = RelayControlMessage.fromJson(controlJson);
            } on Object catch (error, stackTrace) {
              Log.w("failed to parse relay control message", error, stackTrace);
              break processMessage;
            }

            switch (control) {
              case PhoneConnectedMessage(:final connId):
                Log.v("phone_connected connID=$connId");
              case PhoneDisconnectedMessage(:final connId):
                Log.v("phone_disconnected connID=$connId");
                activePhoneIncarnations.remove(connId);
                pendingHandshakes.remove(connId);
                _sseManager.unsubscribe(connID: connId);
                _sessionViewTracker.releaseConnection(connID: connId);
              case UnknownRelayControlMessage():
                // The relay deploys on its own schedule, so a newer relay can
                // send control types this bridge does not know yet.
                Log.d("ignoring relay control message of unknown type ${controlJson["type"]}");
            }
            break processMessage;
          }

          if (msg.data.length < 2) {
            Log.v("binary too short: ${msg.data.length}");
            break processMessage;
          }

          final connID = ByteData.sublistView(msg.data).getUint16(0, Endian.big);
          final payload = Uint8List.sublistView(msg.data, 2);
          if (payload.isEmpty) {
            Log.v("empty payload for connID=$connID");
            break processMessage;
          }

          Log.v("binary: connID=$connID payloadLen=${payload.length} firstByte=0x${payload[0].toRadixString(16)}");

          // Frames of a connection whose handshake is still resolving wait
          // behind it, in order.
          if (pendingHandshakes[connID] case final parked?) {
            parked.add(payload);
            break processMessage;
          }
          if (payload[0] == RelayProtocol.jsonStartByte) {
            // A key exchange can wait on the device-key directory, so it
            // resolves off this loop and other connections keep flowing.
            final parked = <Uint8List>[payload];
            pendingHandshakes[connID] = parked;
            unawaited(
              _drainHandshake(
                connection: connection,
                connID: connID,
                parked: parked,
                pendingHandshakes: pendingHandshakes,
                activePhoneIncarnations: activePhoneIncarnations,
              ).onError<Object>((error, stackTrace) {
                handshakeFailure ??= (error, stackTrace);
                unawaited(iterator.cancel());
              }),
            );
            break processMessage;
          }

          await _processEncryptedFrame(
            connection: connection,
            connID: connID,
            payload: payload,
            activePhoneIncarnations: activePhoneIncarnations,
            isCurrent: () => !_cancelled,
          );
        }
        hasMessage = await iterator.moveNext();
      }
      if (handshakeFailure case (final error, final stackTrace)) {
        Error.throwWithStackTrace(error, stackTrace);
      }
    } finally {
      pendingHandshakes.clear();
    }
  }

  /// Runs a connection's handshake and then the frames parked behind it, in
  /// order, until none are left or the connection goes away
  /// (`phone_disconnected` drops its entry from [pendingHandshakes]).
  Future<void> _drainHandshake({
    required RelayConnection connection,
    required int connID,
    required List<Uint8List> parked,
    required Map<int, List<Uint8List>> pendingHandshakes,
    required Map<int, Object> activePhoneIncarnations,
  }) async {
    bool isCurrent() => !_cancelled && identical(pendingHandshakes[connID], parked);
    try {
      while (parked.isNotEmpty && isCurrent()) {
        final payload = parked.removeAt(0);
        if (payload[0] != RelayProtocol.jsonStartByte) {
          await _processEncryptedFrame(
            connection: connection,
            connID: connID,
            payload: payload,
            activePhoneIncarnations: activePhoneIncarnations,
            isCurrent: isCurrent,
          );
          continue;
        }
        final reply = await _resolveKeyExchange(connID: connID, payload: payload);
        if (reply == null || !isCurrent()) continue;
        _sendKeyExchangeReply(
          connection: connection,
          connID: connID,
          reply: reply,
          activePhoneIncarnations: activePhoneIncarnations,
        );
      }
    } finally {
      if (identical(pendingHandshakes[connID], parked)) pendingHandshakes.remove(connID);
    }
  }

  /// Parses a plaintext frame and builds the key-exchange reply, or returns
  /// null when the frame is not a key exchange that can be answered.
  Future<KeyExchangeReply?> _resolveKeyExchange({required int connID, required Uint8List payload}) async {
    RelayMessage relayMessage;
    try {
      relayMessage = RelayMessage.fromJson(jsonDecodeMap(utf8.decode(payload)));
    } on Object catch (error, stackTrace) {
      Log.w("failed to parse plaintext relay JSON from connID=$connID", error, stackTrace);
      return null;
    }
    if (relayMessage is! RelayKeyExchange) {
      Log.v("not a key exchange, skipping");
      return null;
    }

    final bridgeId = _bridgeRegistrationService.bridgeId;
    if (bridgeId == null) {
      Log.w("ignoring key exchange from connID=$connID: this bridge is not registered");
      return null;
    }

    try {
      final claim = await _keyExchangeManager.inspect(message: relayMessage);
      return await _keyExchangeManager.respond(
        decision: await _decideKeyExchange(claim: claim, connID: connID),
        bridgeId: bridgeId,
      );
    } catch (e, st) {
      Log.e("failed key exchange for connId $connID", e, st);
      return null;
    }
  }

  void _sendKeyExchangeReply({
    required RelayConnection connection,
    required int connID,
    required KeyExchangeReply reply,
    required Map<int, Object> activePhoneIncarnations,
  }) {
    switch (reply) {
      case KeyExchangeRejectedReply(:final payload, :final reason):
        Log.w("rejected key exchange from connID=$connID: ${reason.name}");
        try {
          _sendIfCurrent(connection: connection, connID: connID, payload: payload);
        } on Object catch (error, stackTrace) {
          if (_cancelled) {
            throw StateError("cancelled");
          }
          Log.w("failed to send key_exchange_rejected to connID=$connID", error, stackTrace);
        }
        return;
      case KeyExchangeReadyReply():
        Log.d("key exchange OK, sending ready to connID=$connID");
    }

    try {
      final outcome = _sendIfCurrent(
        connection: connection,
        connID: connID,
        payload: reply.payload,
      );
      if (outcome == RelaySendOutcome.stale) {
        throw StateError("relay connection changed before key exchange completed");
      }
      Log.i("phone connID=$connID activated (key exchange)");
    } on Object catch (error, stackTrace) {
      if (_cancelled) {
        throw StateError("cancelled");
      }
      Error.throwWithStackTrace(
        _HandshakeReplySendException(reply: "ready", connID: connID, cause: error),
        stackTrace,
      );
    }

    _markPhoneConnected(connID: connID, activePhoneIncarnations: activePhoneIncarnations);
  }

  Future<void> _processEncryptedFrame({
    required RelayConnection connection,
    required int connID,
    required Uint8List payload,
    required Map<int, Object> activePhoneIncarnations,
    required bool Function() isCurrent,
  }) async {
    Log.v(
      "checking protocolVersion: payload[0]=0x${payload[0].toRadixString(16)} expected=0x${protocolVersion.toRadixString(16)}",
    );
    if (payload[0] == protocolVersion) {
      List<int>? decrypted;
      (Object, StackTrace)? decryptFailure;
      try {
        decrypted = await unframe(payload, encryptor: _sessionEncryptor);
      } on Object catch (error, stackTrace) {
        decryptFailure = (error, stackTrace);
      }
      // A parked frame can outlive its relay connection or phone while it
      // decrypts; it must not touch the next connection's state.
      if (!isCurrent()) return;

      final phoneIncarnation = activePhoneIncarnations[connID];
      if (phoneIncarnation != null) {
        if (decrypted == null) {
          Log.w("failed to decrypt from connId $connID", decryptFailure?.$1, decryptFailure?.$2);
          return;
        }
        Log.v("decrypted OK from connID=$connID, handling...");
        _handleDecryptedMessage(
          connection: connection,
          connID: connID,
          decrypted: decrypted,
          phoneIncarnation: phoneIncarnation,
          activePhoneIncarnations: activePhoneIncarnations,
        );
        Log.v("handled message from connID=$connID");
        return;
      }

      if (decrypted == null) {
        // Expected after a bridge restart: the room key is per run, so a
        // phone still holding the previous key must re-run key exchange.
        Log.d("not active, decrypt failed for connID=$connID — sending rekeyRequired");
        final rekeyRequired = jsonEncode(
          const RelayMessage.rekeyRequired().toJson(),
        );
        try {
          _sendIfCurrent(
            connection: connection,
            connID: connID,
            payload: Uint8List.fromList(utf8.encode(rekeyRequired)),
          );
        } on Object catch (error, stackTrace) {
          if (_cancelled) {
            throw StateError("cancelled");
          }
          Log.w("failed to send rekeyRequired to connID=$connID", error, stackTrace);
        }
        return;
      }

      RelayMessage parsedMessage;
      try {
        parsedMessage = RelayMessage.fromJson(
          jsonDecodeMap(utf8.decode(decrypted)),
        );
      } on Object catch (error, stackTrace) {
        Log.w("failed to parse decrypted relay message from inactive connID=$connID", error.runtimeType, stackTrace);
        return;
      }

      if (parsedMessage is! RelayResume) {
        return;
      }

      final ackJSON = utf8.encode(
        jsonEncode(const RelayMessage.resumeAck().toJson()),
      );
      Uint8List encryptedAck;
      try {
        encryptedAck = await frame(ackJSON, encryptor: _sessionEncryptor);
      } on Object catch (error, stackTrace) {
        Log.w("failed to encrypt resume ack for connID=$connID", error, stackTrace);
        return;
      }
      if (!isCurrent()) return;

      try {
        final outcome = _sendIfCurrent(
          connection: connection,
          connID: connID,
          payload: encryptedAck,
        );
        if (outcome == RelaySendOutcome.stale) {
          throw StateError("relay connection changed before resume completed");
        }
      } on Object catch (error, stackTrace) {
        if (_cancelled) {
          throw StateError("cancelled");
        }
        Error.throwWithStackTrace(
          _HandshakeReplySendException(reply: "resume ack", connID: connID, cause: error),
          stackTrace,
        );
      }

      Log.i("phone connID=$connID activated (resume)");
      _markPhoneConnected(connID: connID, activePhoneIncarnations: activePhoneIncarnations);
    }
  }

  void _markPhoneConnected({
    required int connID,
    required Map<int, Object> activePhoneIncarnations,
  }) {
    activePhoneIncarnations[connID] = Object();
    if (!_firstPhoneConnectedCompleter.isCompleted) {
      _firstPhoneConnectedCompleter.complete();
    }
  }

  void _handleDecryptedMessage({
    required RelayConnection connection,
    required int connID,
    required List<int> decrypted,
    required Object phoneIncarnation,
    required Map<int, Object> activePhoneIncarnations,
  }) {
    RelayMessage msg;
    try {
      msg = RelayMessage.fromJson(
        jsonDecodeMap(utf8.decode(decrypted)),
      );
    } on Object catch (error, stackTrace) {
      Log.w("failed to parse encrypted relay message from connID=$connID", error.runtimeType, stackTrace);
      return;
    }

    Log.v("decrypted msg type: ${msg.runtimeType}");

    switch (msg) {
      case final RelayRequest req:
        Log.v("RelayRequest: ${req.method} ${req.path}");
        final dispatch = _routedRequestDispatcher.dispatch(request: req);
        switch (dispatch) {
          case final RoutedRequestShutdownRejected rejected:
            _trackRelayCompletion(
              completion: _completeShutdownRejection(
                connection: connection,
                connID: connID,
                response: rejected.response,
                phoneIncarnation: phoneIncarnation,
                activePhoneIncarnations: activePhoneIncarnations,
              ),
              routeIdentity: null,
            );
          case final RoutedRequestAccepted accepted:
            final pendingRoute = accepted.pendingRequest;
            _trackRelayCompletion(
              completion: _completeRoutedRequest(
                connection: connection,
                connID: connID,
                pendingRoute: pendingRoute,
                deflateResponse: req.acceptsDeflatedResponse,
                phoneIncarnation: phoneIncarnation,
                activePhoneIncarnations: activePhoneIncarnations,
              ),
              routeIdentity: pendingRoute.routeIdentity,
            );
        }
      case final RelaySseSubscribe subscribe:
        Log.v(
          "SseSubscribe: path=${subscribe.path} attachments=${subscribe.attachmentDelivery.name} "
          "deflated=${subscribe.acceptsDeflatedEvents}",
        );
        try {
          _sseManager.subscribePath(
            connID: connID,
            path: subscribe.path,
            client: _client,
            connection: connection,
            attachmentDelivery: subscribe.attachmentDelivery,
            deflateEvents: subscribe.acceptsDeflatedEvents,
          );
          _trackRelayCompletion(
            completion: _completeInitialProjectsSummary(connID: connID),
            routeIdentity: null,
          );
        } on Object catch (error, stackTrace) {
          Log.e("sse subscribe failed for connId $connID", error, stackTrace);
        }
      case RelaySseUnsubscribe():
        Log.v("SseUnsubscribe connID=$connID");
        _sseManager.unsubscribe(connID: connID);
      case RelaySessionView(:final sessionId):
        Log.v("SessionView connID=$connID sessionId=$sessionId");
        _sessionViewTracker.setViewing(connID: connID, sessionId: sessionId);
      // COMPATIBILITY 2026-10-25 (v1.10.0): Apps older than v1.10.1 still send project_view, and it no longer has any
      // effect. Remove once public apps older than v1.10.1 are unsupported.
      case RelayProjectView():
        break;
      case RelayResponse() ||
          RelaySseEvent() ||
          RelayKeyExchange() ||
          RelayReady() ||
          RelayResume() ||
          RelayResumeAck() ||
          RelayRekeyRequired() ||
          RelayKeyExchangeRejected() ||
          RelayBridgeConnectionNotificationPolicy() ||
          RelayBridgeConnectionObserved() ||
          AuthRelayMessage():
        Log.v("unhandled msg type: ${msg.runtimeType}");
    }
  }

  Future<void> _completeRoutedRequest({
    required RelayConnection connection,
    required int connID,
    required PendingRoutedRequest pendingRoute,
    required bool deflateResponse,
    required Object phoneIncarnation,
    required Map<int, Object> activePhoneIncarnations,
  }) async {
    final routeIdentity = pendingRoute.routeIdentity;
    final routeSw = Stopwatch()..start();
    final RelayResponse response;
    try {
      response = await pendingRoute.completion;
    } on Object catch (error, stackTrace) {
      if (_cancelled) {
        Log.w("[shutdown] route ${routeIdentity.diagnosticLabel} failed while draining", error, stackTrace);
      } else {
        Log.e("route ${routeIdentity.diagnosticLabel} failed for connId $connID", error, stackTrace);
      }
      return;
    }

    if (routeSw.elapsedMilliseconds > 1000) {
      Log.d(
        "slow route ${routeIdentity.diagnosticLabel} for connId $connID "
        "took ${routeSw.elapsedMilliseconds}ms (cancelled=$_cancelled)",
      );
    }
    Log.v("response: status=${response.status}");

    await _deliverRoutedResponse(
      connection: connection,
      connID: connID,
      response: response,
      deflate: deflateResponse,
      routeIdentity: routeIdentity,
      phoneIncarnation: phoneIncarnation,
      activePhoneIncarnations: activePhoneIncarnations,
    );
  }

  Future<void> _deliverRoutedResponse({
    required RelayConnection connection,
    required int connID,
    required RelayResponse response,
    required bool deflate,
    required RouteIdentity routeIdentity,
    required Object phoneIncarnation,
    required Map<int, Object> activePhoneIncarnations,
  }) async {
    final ({Uint8List payload, int cleartextLength}) encrypted;
    try {
      encrypted = await _encryptRelayMessage(message: response, connID: connID, deflate: deflate);
    } on Object catch (error, stackTrace) {
      Log.e("failed to encrypt response for ${routeIdentity.diagnosticLabel} and connId $connID", error, stackTrace);
      return;
    }

    if (_cancelled) {
      Log.v(
        "[shutdown] route ${routeIdentity.diagnosticLabel} completed after cancel — "
        "dropping response (status=${response.status})",
      );
      return;
    }

    try {
      final sendOutcome = _sendEncryptedResponseIfCurrent(
        connection: connection,
        connID: connID,
        payload: encrypted.payload,
        cleartextLength: encrypted.cleartextLength,
        phoneIncarnation: phoneIncarnation,
        activePhoneIncarnations: activePhoneIncarnations,
      );
      if (sendOutcome == RelaySendOutcome.sent) {
        Log.v("response sent to connID=$connID");
      } else if (_cancelled) {
        Log.v("[shutdown] response dropped after cancellation");
        return;
      } else {
        Log.v("response dropped because its client incarnation or relay connection is stale");
      }
    } on Object catch (error, stackTrace) {
      Log.w("failed to send response for ${routeIdentity.diagnosticLabel} to connId $connID", error, stackTrace);
    }
  }

  Future<void> _completeShutdownRejection({
    required RelayConnection connection,
    required int connID,
    required RelayResponse response,
    required Object phoneIncarnation,
    required Map<int, Object> activePhoneIncarnations,
  }) async {
    try {
      final encrypted = await _encryptRelayMessage(message: response, connID: connID, deflate: false);
      if (_cancelled) return;
      _sendEncryptedResponseIfCurrent(
        connection: connection,
        connID: connID,
        payload: encrypted.payload,
        cleartextLength: encrypted.cleartextLength,
        phoneIncarnation: phoneIncarnation,
        activePhoneIncarnations: activePhoneIncarnations,
      );
    } on Object catch (error, stackTrace) {
      Log.w("failed to send shutdown rejection to connId $connID", error, stackTrace);
    }
  }

  Future<void> _completeInitialProjectsSummary({required int connID}) {
    return _enqueueProjectsSummaryInOrder(
      operation: () async {
        try {
          if (_cancelled) return;
          final projectsSummary = await _buildProjectsSummary();
          if (_cancelled) return;
          if (projectsSummary != null) {
            _enqueueWireEvent(projectsSummary);
            _feedLocalObservers(event: projectsSummary, permissionAsker: null);
          }
          Log.v("initial projectsSummary enqueued");
        } on Object catch (error, stackTrace) {
          Log.e("initial projectsSummary failed for connId $connID", error, stackTrace);
        }
      },
    );
  }

  // Ordinary drop (network blip, relay restart) reconnects promptly; a
  // takeover drop reconnects on a minutes-order backoff so two always-on
  // bridges don't tight-loop kicking each other (ADR A22).

  /// Waits out a reconnect backoff, but wakes immediately on shutdown so a
  /// pending long wait (a minutes-order takeover backoff, ADR A22) never blocks
  /// teardown/exit on SIGTERM — [cancel] completes [_shutdownCompleter], which
  /// races the timer. A single completed-completer wait is safe to reuse across
  /// iterations because it only ever resolves once (on shutdown).
  Future<void> _backoffDelay(Duration backoff) {
    return Future.any<void>([
      Future<void>.delayed(backoff),
      _shutdownCompleter.future,
    ]);
  }

  Duration _initialBackoff({required bool takenOver}) {
    if (!takenOver) return _reconnectBackoff.ordinaryInitial;
    // Jitter the takeover backoff so two mutually-displacing bridges don't
    // resynchronize onto the same retry cadence.
    return _jitter(_reconnectBackoff.takeoverInitial);
  }

  Duration _nextBackoff(Duration backoff, {required bool takenOver}) {
    final max = takenOver ? _reconnectBackoff.takeoverMax : _reconnectBackoff.ordinaryMax;
    final next = Duration(microseconds: backoff.inMicroseconds * 2);
    // Re-jitter every takeover step (not just the cap) so two mutually
    // displacing bridges don't resynchronize onto the same retry cadence as
    // they climb the backoff curve. Ordinary reconnects keep the deterministic
    // fast backoff.
    if (next > max) {
      return takenOver ? _jitter(max) : max;
    }
    return takenOver ? _jitter(next) : next;
  }

  Duration _jitter(Duration base) {
    // Add up to +25% random jitter to spread out retries.
    final extra = (base.inMilliseconds * 0.25 * _backoffJitter.nextDouble()).round();
    return base + Duration(milliseconds: extra);
  }

  Future<({Uint8List payload, int cleartextLength})> _encryptRelayMessage({
    required int connID,
    required RelayMessage message,
    required bool deflate,
  }) async {
    final respJson = jsonEncode(message.toJson());
    final jsonBytes = utf8.encode(respJson);
    final plaintext = encodeRelayPlaintext(json: jsonBytes, deflate: deflate);
    Log.v("[response] encrypting ${plaintext.length} bytes (json ${jsonBytes.length}) for connID=$connID");
    final framed = await frame(plaintext, encryptor: _sessionEncryptor);
    return (payload: framed, cleartextLength: plaintext.length);
  }

  RelaySendOutcome _sendEncryptedResponseIfCurrent({
    required RelayConnection connection,
    required int connID,
    required Uint8List payload,
    required int cleartextLength,
    required Object phoneIncarnation,
    required Map<int, Object> activePhoneIncarnations,
  }) {
    if (_cancelled) return RelaySendOutcome.stale;
    if (!identical(activePhoneIncarnations[connID], phoneIncarnation)) return RelaySendOutcome.stale;
    if (!identical(_relayConnection, connection)) return RelaySendOutcome.stale;
    final outcome = _sendIfCurrent(
      connection: connection,
      connID: connID,
      payload: payload,
    );
    if (outcome == RelaySendOutcome.sent) {
      _bytesSentController.add(cleartextLength);
    }
    return outcome;
  }

  RelaySendOutcome _sendIfCurrent({
    required RelayConnection connection,
    required int connID,
    required Uint8List payload,
  }) {
    try {
      return _client.sendIfCurrent(
        connection: connection,
        connID: connID,
        payload: payload,
      );
    } on Object {
      unawaited(
        _closeAndForgetRelayConnection(connection: connection).then<void>(
          (_) {},
          onError: (Object error, StackTrace stackTrace) {
            Log.w("Failed to close relay after send failure", error, stackTrace);
          },
        ),
      );
      rethrow;
    }
  }
}

/// Reconnect backoff durations used by the relay loop.
///
/// Injectable so tests can exercise backoff and takeover scenarios with
/// milliseconds-order waits instead of real minutes; production uses
/// [ReconnectBackoffPolicy.standard].
class const ReconnectBackoffPolicy({
  /// Backoff for a plain network drop (network blip, relay restart).
  required final Duration ordinaryInitial,
  required final Duration ordinaryMax,

  /// Backoff for a takeover drop, so two always-on bridges don't tight-loop
  /// kicking each other (ADR A22).
  required final Duration takeoverInitial,
  required final Duration takeoverMax,
}) {
  static const ReconnectBackoffPolicy standard = ReconnectBackoffPolicy(
    ordinaryInitial: Duration(seconds: 1),
    ordinaryMax: Duration(seconds: 30),
    takeoverInitial: Duration(minutes: 2),
    takeoverMax: Duration(minutes: 5),
  );
}

/// The bridge could not send a key-exchange or resume reply to phone [connID].
/// It ends the relay read loop, which then reconnects; [cause] keeps the
/// original send failure.
final class const _HandshakeReplySendException({
  required final String reply,
  required final int connID,
  required final Object cause,
}) implements Exception {
  @override
  String toString() => "send $reply for connId $connID: $cause";
}

/// [path] with its symbolic links resolved. A folder not created yet resolves
/// through its nearest existing parent, so the scratch root gets its real path
/// before its first use creates it.
String _realPathOf({required String path}) {
  const filesystem = FilesystemApi();
  var existing = path;
  final missingSegments = <String>[];
  while (!filesystem.directoryExists(path: existing)) {
    final parent = p.dirname(existing);
    if (parent == existing) return path;
    missingSegments.add(p.basename(existing));
    existing = parent;
  }
  return p.joinAll([filesystem.resolveDirectoryPath(path: existing), ...missingSegments.reversed]);
}
