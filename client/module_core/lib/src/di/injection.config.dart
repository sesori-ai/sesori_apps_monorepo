// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:sesori_auth/sesori_auth.dart' as _i442;
import 'package:sesori_dart_core/src/api/account_deletion_api.dart' as _i350;
import 'package:sesori_dart_core/src/api/added_mcp_servers_api.dart' as _i210;
import 'package:sesori_dart_core/src/api/agents_api.dart' as _i611;
import 'package:sesori_dart_core/src/api/analytics_api.dart' as _i727;
import 'package:sesori_dart_core/src/api/analytics_release_cutoff_api.dart'
    as _i649;
import 'package:sesori_dart_core/src/api/attribution_api.dart' as _i556;
import 'package:sesori_dart_core/src/api/bridge_api.dart' as _i385;
import 'package:sesori_dart_core/src/api/bridge_settings_api.dart' as _i415;
import 'package:sesori_dart_core/src/api/calendar_api.dart' as _i256;
import 'package:sesori_dart_core/src/api/client/computer_peek_client.dart'
    as _i183;
import 'package:sesori_dart_core/src/api/client/relay_http_client.dart'
    as _i857;
import 'package:sesori_dart_core/src/api/connection_notification_observation_api.dart'
    as _i479;
import 'package:sesori_dart_core/src/api/desktop_link_email_api.dart' as _i585;
import 'package:sesori_dart_core/src/api/desktop_update_offer_api.dart'
    as _i222;
import 'package:sesori_dart_core/src/api/feedback_api.dart' as _i872;
import 'package:sesori_dart_core/src/api/feedback_prompt_config_api.dart'
    as _i373;
import 'package:sesori_dart_core/src/api/filesystem_api.dart' as _i1068;
import 'package:sesori_dart_core/src/api/founder_call_config_api.dart' as _i298;
import 'package:sesori_dart_core/src/api/host_update_api.dart' as _i848;
import 'package:sesori_dart_core/src/api/inbox_api.dart' as _i104;
import 'package:sesori_dart_core/src/api/installed_app_build_api.dart' as _i258;
import 'package:sesori_dart_core/src/api/issue_report_api.dart' as _i226;
import 'package:sesori_dart_core/src/api/legal_api.dart' as _i835;
import 'package:sesori_dart_core/src/api/mcp_api.dart' as _i187;
import 'package:sesori_dart_core/src/api/message_image_api.dart' as _i938;
import 'package:sesori_dart_core/src/api/notification_api.dart' as _i400;
import 'package:sesori_dart_core/src/api/notification_preferences_api.dart'
    as _i396;
import 'package:sesori_dart_core/src/api/on_device_speech_api.dart' as _i736;
import 'package:sesori_dart_core/src/api/permission_api.dart' as _i232;
import 'package:sesori_dart_core/src/api/plugin_api.dart' as _i546;
import 'package:sesori_dart_core/src/api/product_analytics_event_api.dart'
    as _i221;
import 'package:sesori_dart_core/src/api/product_analytics_preference_api.dart'
    as _i560;
import 'package:sesori_dart_core/src/api/project_api.dart' as _i734;
import 'package:sesori_dart_core/src/api/pull_request_watch_api.dart' as _i675;
import 'package:sesori_dart_core/src/api/restart_impact_api.dart' as _i891;
import 'package:sesori_dart_core/src/api/secrets_api.dart' as _i248;
import 'package:sesori_dart_core/src/api/sesori_api.dart' as _i581;
import 'package:sesori_dart_core/src/api/session_api.dart' as _i603;
import 'package:sesori_dart_core/src/api/side_chat_api.dart' as _i617;
import 'package:sesori_dart_core/src/api/storage/composer_draft_storage.dart'
    as _i64;
import 'package:sesori_dart_core/src/api/storage/feedback_prompt_storage.dart'
    as _i945;
import 'package:sesori_dart_core/src/api/storage/founder_call_storage.dart'
    as _i964;
import 'package:sesori_dart_core/src/api/storage/notification_preferences_device_id_storage.dart'
    as _i407;
import 'package:sesori_dart_core/src/api/storage/product_analytics_preference_storage.dart'
    as _i197;
import 'package:sesori_dart_core/src/api/storage/queued_message_storage.dart'
    as _i979;
import 'package:sesori_dart_core/src/api/storage/session_launch_storage.dart'
    as _i384;
import 'package:sesori_dart_core/src/api/view_declaration_api.dart' as _i37;
import 'package:sesori_dart_core/src/api/voice_mode_config_api.dart' as _i276;
import 'package:sesori_dart_core/src/api/voice_summary_api.dart' as _i874;
import 'package:sesori_dart_core/src/api/weekly_allowance_api.dart' as _i809;
import 'package:sesori_dart_core/src/capabilities/relay/bridge_key_lookup.dart'
    as _i476;
import 'package:sesori_dart_core/src/capabilities/relay/relay_device_signer.dart'
    as _i862;
import 'package:sesori_dart_core/src/capabilities/relay/room_key_record_storage.dart'
    as _i986;
import 'package:sesori_dart_core/src/capabilities/relay/target_bridge_storage.dart'
    as _i267;
import 'package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart'
    as _i369;
import 'package:sesori_dart_core/src/capabilities/voice/omnio_api.dart' as _i99;
import 'package:sesori_dart_core/src/capabilities/voice/omnio_repository.dart'
    as _i184;
import 'package:sesori_dart_core/src/capabilities/voice/realtime_voice_client.dart'
    as _i231;
import 'package:sesori_dart_core/src/capabilities/voice/voice_api.dart'
    as _i176;
import 'package:sesori_dart_core/src/foundation/image/composer_jpeg_builder.dart'
    as _i215;
import 'package:sesori_dart_core/src/foundation/io/file_attachment_thumbnail_storage.dart'
    as _i898;
import 'package:sesori_dart_core/src/foundation/io/host_file_client.dart'
    as _i685;
import 'package:sesori_dart_core/src/foundation/io/plugin_authentication_loopback_server.dart'
    as _i456;
import 'package:sesori_dart_core/src/foundation/io/preview_file_storage.dart'
    as _i559;
import 'package:sesori_dart_core/src/foundation/io/preview_video_server.dart'
    as _i392;
import 'package:sesori_dart_core/src/foundation/io/temporary_directory_client.dart'
    as _i682;
import 'package:sesori_dart_core/src/foundation/models/product_analytics/analytics_runtime_capability.dart'
    as _i684;
import 'package:sesori_dart_core/src/foundation/platform/active_bridge_locality.dart'
    as _i1023;
import 'package:sesori_dart_core/src/foundation/platform/analytics_client.dart'
    as _i791;
import 'package:sesori_dart_core/src/foundation/platform/analytics_release_cutoff_source.dart'
    as _i345;
import 'package:sesori_dart_core/src/foundation/platform/application_cache_directory_provider.dart'
    as _i821;
import 'package:sesori_dart_core/src/foundation/platform/attachment_thumbnail_storage.dart'
    as _i894;
import 'package:sesori_dart_core/src/foundation/platform/attribution_claim_storage.dart'
    as _i275;
import 'package:sesori_dart_core/src/foundation/platform/attribution_client.dart'
    as _i14;
import 'package:sesori_dart_core/src/foundation/platform/composer_file_picker.dart'
    as _i907;
import 'package:sesori_dart_core/src/foundation/platform/device_languages.dart'
    as _i228;
import 'package:sesori_dart_core/src/foundation/platform/feedback_prompt_config_source.dart'
    as _i294;
import 'package:sesori_dart_core/src/foundation/platform/founder_call_config_source.dart'
    as _i1059;
import 'package:sesori_dart_core/src/foundation/platform/free_disk_space.dart'
    as _i133;
import 'package:sesori_dart_core/src/foundation/platform/installed_app_build_source.dart'
    as _i957;
import 'package:sesori_dart_core/src/foundation/platform/on_device_speech_source.dart'
    as _i598;
import 'package:sesori_dart_core/src/foundation/platform/plugin_authentication_browser.dart'
    as _i732;
import 'package:sesori_dart_core/src/foundation/platform/temporary_directory_provider.dart'
    as _i800;
import 'package:sesori_dart_core/src/foundation/platform/video_playback.dart'
    as _i443;
import 'package:sesori_dart_core/src/foundation/platform/voice_mode_config_source.dart'
    as _i172;
import 'package:sesori_dart_core/src/migrations/deprecated_native_storage_v1/api/legacy_native_storage_migration_api.dart'
    as _i691;
import 'package:sesori_dart_core/src/migrations/deprecated_native_storage_v1/foundation/platform/legacy_native_storage.dart'
    as _i100;
import 'package:sesori_dart_core/src/migrations/deprecated_native_storage_v1/repositories/legacy_native_storage_migration_repository.dart'
    as _i695;
import 'package:sesori_dart_core/src/migrations/deprecated_native_storage_v1/services/legacy_native_storage_migration_service.dart'
    as _i843;
import 'package:sesori_dart_core/src/platform/lifecycle_source.dart' as _i904;
import 'package:sesori_dart_core/src/platform/local_notification_client.dart'
    as _i1037;
import 'package:sesori_dart_core/src/platform/omnio_transport.dart' as _i469;
import 'package:sesori_dart_core/src/platform/push_messaging_source.dart'
    as _i330;
import 'package:sesori_dart_core/src/platform/route_dispatcher.dart' as _i951;
import 'package:sesori_dart_core/src/platform/route_source.dart' as _i366;
import 'package:sesori_dart_core/src/platform/system_settings_opener.dart'
    as _i498;
import 'package:sesori_dart_core/src/platform/url_launcher.dart' as _i305;
import 'package:sesori_dart_core/src/platform/voice_capture.dart' as _i359;
import 'package:sesori_dart_core/src/repositories/account_deletion_repository.dart'
    as _i602;
import 'package:sesori_dart_core/src/repositories/added_mcp_servers_repository.dart'
    as _i171;
import 'package:sesori_dart_core/src/repositories/agents_repository.dart'
    as _i322;
import 'package:sesori_dart_core/src/repositories/analytics_release_cutoff_repository.dart'
    as _i672;
import 'package:sesori_dart_core/src/repositories/analytics_repository.dart'
    as _i274;
import 'package:sesori_dart_core/src/repositories/appearance_store.dart'
    as _i209;
import 'package:sesori_dart_core/src/repositories/attribution_repository.dart'
    as _i993;
import 'package:sesori_dart_core/src/repositories/bridge_repository.dart'
    as _i205;
import 'package:sesori_dart_core/src/repositories/bridge_restart_store.dart'
    as _i494;
import 'package:sesori_dart_core/src/repositories/bridge_settings_repository.dart'
    as _i101;
import 'package:sesori_dart_core/src/repositories/calendar_repository.dart'
    as _i10;
import 'package:sesori_dart_core/src/repositories/chat_input_mode_store.dart'
    as _i901;
import 'package:sesori_dart_core/src/repositories/composer_draft_repository.dart'
    as _i198;
import 'package:sesori_dart_core/src/repositories/connection_notification_observation_repository.dart'
    as _i678;
import 'package:sesori_dart_core/src/repositories/desktop_link_email_repository.dart'
    as _i741;
import 'package:sesori_dart_core/src/repositories/desktop_update_offer_repository.dart'
    as _i230;
import 'package:sesori_dart_core/src/repositories/feedback_prompt_repository.dart'
    as _i723;
import 'package:sesori_dart_core/src/repositories/feedback_repository.dart'
    as _i860;
import 'package:sesori_dart_core/src/repositories/file_preview_repository.dart'
    as _i703;
import 'package:sesori_dart_core/src/repositories/founder_call_repository.dart'
    as _i733;
import 'package:sesori_dart_core/src/repositories/harness_text_draft_repository.dart'
    as _i812;
import 'package:sesori_dart_core/src/repositories/host_file_repository.dart'
    as _i513;
import 'package:sesori_dart_core/src/repositories/host_update_repository.dart'
    as _i773;
import 'package:sesori_dart_core/src/repositories/inbox_repository.dart'
    as _i771;
import 'package:sesori_dart_core/src/repositories/installed_app_build_repository.dart'
    as _i507;
import 'package:sesori_dart_core/src/repositories/issue_report_repository.dart'
    as _i137;
import 'package:sesori_dart_core/src/repositories/legal_repository.dart'
    as _i933;
import 'package:sesori_dart_core/src/repositories/mcp_repository.dart' as _i349;
import 'package:sesori_dart_core/src/repositories/message_image_repository.dart'
    as _i531;
import 'package:sesori_dart_core/src/repositories/notification_preferences_repository.dart'
    as _i458;
import 'package:sesori_dart_core/src/repositories/notification_repository.dart'
    as _i471;
import 'package:sesori_dart_core/src/repositories/open_sesori_profile_store.dart'
    as _i720;
import 'package:sesori_dart_core/src/repositories/page_draft_repository.dart'
    as _i557;
import 'package:sesori_dart_core/src/repositories/permission_repository.dart'
    as _i679;
import 'package:sesori_dart_core/src/repositories/plugin_repository.dart'
    as _i337;
import 'package:sesori_dart_core/src/repositories/product_analytics_event_repository.dart'
    as _i1067;
import 'package:sesori_dart_core/src/repositories/product_analytics_preference_repository.dart'
    as _i804;
import 'package:sesori_dart_core/src/repositories/project_repository.dart'
    as _i80;
import 'package:sesori_dart_core/src/repositories/pull_request_watch_repository.dart'
    as _i403;
import 'package:sesori_dart_core/src/repositories/registered_bridges_store.dart'
    as _i217;
import 'package:sesori_dart_core/src/repositories/restart_impact_repository.dart'
    as _i474;
import 'package:sesori_dart_core/src/repositories/secrets_repository.dart'
    as _i747;
import 'package:sesori_dart_core/src/repositories/sesori_funnel_store.dart'
    as _i722;
import 'package:sesori_dart_core/src/repositories/sesori_opening_repository.dart'
    as _i453;
import 'package:sesori_dart_core/src/repositories/sesori_repository.dart'
    as _i108;
import 'package:sesori_dart_core/src/repositories/sesori_setup_store.dart'
    as _i395;
import 'package:sesori_dart_core/src/repositories/session_launch_repository.dart'
    as _i818;
import 'package:sesori_dart_core/src/repositories/session_repository.dart'
    as _i7;
import 'package:sesori_dart_core/src/repositories/side_chat_repository.dart'
    as _i334;
import 'package:sesori_dart_core/src/repositories/todo_note_draft_repository.dart'
    as _i131;
import 'package:sesori_dart_core/src/repositories/view_declaration_repository.dart'
    as _i143;
import 'package:sesori_dart_core/src/repositories/voice_mode_repository.dart'
    as _i509;
import 'package:sesori_dart_core/src/repositories/voice_repository.dart'
    as _i107;
import 'package:sesori_dart_core/src/repositories/voice_summary_repository.dart'
    as _i864;
import 'package:sesori_dart_core/src/repositories/weekly_allowance_repository.dart'
    as _i815;
import 'package:sesori_dart_core/src/routing/analytics_route_listener.dart'
    as _i888;
import 'package:sesori_dart_core/src/routing/computer_switch_dispatcher.dart'
    as _i433;
import 'package:sesori_dart_core/src/routing/gone_computer_dispatcher.dart'
    as _i434;
import 'package:sesori_dart_core/src/routing/notification_open_dispatcher.dart'
    as _i516;
import 'package:sesori_dart_core/src/routing/signed_out_dispatcher.dart'
    as _i590;
import 'package:sesori_dart_core/src/services/account_deletion_service.dart'
    as _i763;
import 'package:sesori_dart_core/src/services/added_mcp_sign_in_service.dart'
    as _i772;
import 'package:sesori_dart_core/src/services/agent_question_page_source.dart'
    as _i169;
import 'package:sesori_dart_core/src/services/agent_stop_service.dart' as _i326;
import 'package:sesori_dart_core/src/services/analytics_crawl_gate_service.dart'
    as _i317;
import 'package:sesori_dart_core/src/services/attribution_service.dart'
    as _i492;
import 'package:sesori_dart_core/src/services/bridge_key_directory_service.dart'
    as _i82;
import 'package:sesori_dart_core/src/services/bridge_restart_tracker.dart'
    as _i572;
import 'package:sesori_dart_core/src/services/bridge_settings_service.dart'
    as _i1033;
import 'package:sesori_dart_core/src/services/catalog_rescan_service.dart'
    as _i573;
import 'package:sesori_dart_core/src/services/composer_attachment_dispatcher.dart'
    as _i705;
import 'package:sesori_dart_core/src/services/composer_image_downscale_builder.dart'
    as _i293;
import 'package:sesori_dart_core/src/services/connection_notification_observation_service.dart'
    as _i959;
import 'package:sesori_dart_core/src/services/desktop_link_email_service.dart'
    as _i386;
import 'package:sesori_dart_core/src/services/feedback_prompt_service.dart'
    as _i905;
import 'package:sesori_dart_core/src/services/file_reference_open_service.dart'
    as _i996;
import 'package:sesori_dart_core/src/services/foreground_notification_dispatcher.dart'
    as _i102;
import 'package:sesori_dart_core/src/services/founder_call_service.dart'
    as _i1013;
import 'package:sesori_dart_core/src/services/host_restart_service.dart'
    as _i737;
import 'package:sesori_dart_core/src/services/inbox_item_open_service.dart'
    as _i886;
import 'package:sesori_dart_core/src/services/inbox_question_page_source.dart'
    as _i954;
import 'package:sesori_dart_core/src/services/installation_analytics_service.dart'
    as _i285;
import 'package:sesori_dart_core/src/services/issue_report_service.dart'
    as _i399;
import 'package:sesori_dart_core/src/services/large_file_load_service.dart'
    as _i881;
import 'package:sesori_dart_core/src/services/mcp_authentication_service.dart'
    as _i586;
import 'package:sesori_dart_core/src/services/mcp_service.dart' as _i948;
import 'package:sesori_dart_core/src/services/mcp_sign_in_service.dart'
    as _i211;
import 'package:sesori_dart_core/src/services/message_composer_restore_service.dart'
    as _i72;
import 'package:sesori_dart_core/src/services/message_thumbnail_cache_service.dart'
    as _i73;
import 'package:sesori_dart_core/src/services/new_session_selection_tracker.dart'
    as _i913;
import 'package:sesori_dart_core/src/services/notification_preferences_service.dart'
    as _i906;
import 'package:sesori_dart_core/src/services/notification_registration_service.dart'
    as _i659;
import 'package:sesori_dart_core/src/services/omnio_orchestrator_service.dart'
    as _i859;
import 'package:sesori_dart_core/src/services/pending_form_service.dart'
    as _i426;
import 'package:sesori_dart_core/src/services/pending_page_service.dart'
    as _i578;
import 'package:sesori_dart_core/src/services/plugin_authentication_browser_service.dart'
    as _i674;
import 'package:sesori_dart_core/src/services/plugin_management_service.dart'
    as _i110;
import 'package:sesori_dart_core/src/services/product_analytics_preference_service.dart'
    as _i555;
import 'package:sesori_dart_core/src/services/product_analytics_service.dart'
    as _i204;
import 'package:sesori_dart_core/src/services/project_inventory_service.dart'
    as _i870;
import 'package:sesori_dart_core/src/services/project_list_service.dart'
    as _i704;
import 'package:sesori_dart_core/src/services/queued_prompt_take_back_service.dart'
    as _i895;
import 'package:sesori_dart_core/src/services/registered_bridges_service.dart'
    as _i699;
import 'package:sesori_dart_core/src/services/selected_computer_service.dart'
    as _i370;
import 'package:sesori_dart_core/src/services/sesori_agents_service.dart'
    as _i588;
import 'package:sesori_dart_core/src/services/sesori_ai_write_service.dart'
    as _i489;
import 'package:sesori_dart_core/src/services/sesori_chat_service.dart' as _i66;
import 'package:sesori_dart_core/src/services/sesori_funnel_analytics_service.dart'
    as _i500;
import 'package:sesori_dart_core/src/services/sesori_profile_service.dart'
    as _i831;
import 'package:sesori_dart_core/src/services/session_abort_service.dart'
    as _i387;
import 'package:sesori_dart_core/src/services/session_approval_service.dart'
    as _i432;
import 'package:sesori_dart_core/src/services/session_auto_continuation_service.dart'
    as _i134;
import 'package:sesori_dart_core/src/services/session_detail_load_service.dart'
    as _i709;
import 'package:sesori_dart_core/src/services/session_external_action_service.dart'
    as _i883;
import 'package:sesori_dart_core/src/services/session_interaction_calculator.dart'
    as _i414;
import 'package:sesori_dart_core/src/services/session_launch_service.dart'
    as _i8;
import 'package:sesori_dart_core/src/services/session_viewing_service.dart'
    as _i18;
import 'package:sesori_dart_core/src/services/sse_event_tracker.dart' as _i508;
import 'package:sesori_dart_core/src/services/video_stream_service.dart'
    as _i283;
import 'package:sesori_dart_core/src/services/voice_dictation.dart' as _i320;
import 'package:sesori_dart_core/src/services/voice_transcription_service.dart'
    as _i680;
import 'package:sesori_persistence/sesori_persistence.dart' as _i903;
import 'package:sesori_shared/sesori_shared.dart' as _i553;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i384.SessionLaunchStorage>(
      () => _i384.SessionLaunchStorage(),
    );
    gh.lazySingleton<_i215.ComposerJpegBuilder>(
      () => const _i215.ComposerJpegBuilder(),
    );
    gh.lazySingleton<_i685.HostFileClient>(() => const _i685.HostFileClient());
    gh.lazySingleton<_i456.PluginAuthenticationLoopbackServer>(
      () => _i456.PluginAuthenticationLoopbackServer(),
    );
    gh.lazySingleton<_i392.PreviewVideoServer>(
      () => _i392.PreviewVideoServer(),
    );
    gh.lazySingleton<_i293.ComposerImageDownscaleBuilder>(
      () => const _i293.ComposerImageDownscaleBuilder(),
    );
    gh.lazySingleton<_i913.NewSessionSelectionTracker>(
      () => _i913.NewSessionSelectionTracker(),
    );
    gh.lazySingleton<_i414.SessionInteractionCalculator>(
      () => const _i414.SessionInteractionCalculator(),
    );
    gh.lazySingleton<_i559.PreviewFileStorage>(
      () => _i559.PreviewFileStorage(
        cacheDirectoryProvider: gh<_i821.ApplicationCacheDirectoryProvider>(),
      ),
    );
    gh.lazySingleton<_i350.AccountDeletionApi>(
      () => _i350.AccountDeletionApi(
        client: gh<_i442.AuthenticatedHttpApiClient>(),
      ),
    );
    gh.lazySingleton<_i385.BridgeApi>(
      () => _i385.BridgeApi(client: gh<_i442.AuthenticatedHttpApiClient>()),
    );
    gh.lazySingleton<_i585.DesktopLinkEmailApi>(
      () => _i585.DesktopLinkEmailApi(
        client: gh<_i442.AuthenticatedHttpApiClient>(),
      ),
    );
    gh.lazySingleton<_i872.FeedbackApi>(
      () => _i872.FeedbackApi(client: gh<_i442.AuthenticatedHttpApiClient>()),
    );
    gh.lazySingleton<_i226.IssueReportApi>(
      () =>
          _i226.IssueReportApi(client: gh<_i442.AuthenticatedHttpApiClient>()),
    );
    gh.lazySingleton<_i400.NotificationApi>(
      () =>
          _i400.NotificationApi(client: gh<_i442.AuthenticatedHttpApiClient>()),
    );
    gh.lazySingleton<_i396.NotificationPreferencesApi>(
      () => _i396.NotificationPreferencesApi(
        client: gh<_i442.AuthenticatedHttpApiClient>(),
      ),
    );
    gh.lazySingleton<_i221.ProductAnalyticsEventApi>(
      () => _i221.ProductAnalyticsEventApi(
        client: gh<_i442.AuthenticatedHttpApiClient>(),
      ),
    );
    gh.lazySingleton<_i560.ProductAnalyticsPreferenceApi>(
      () => _i560.ProductAnalyticsPreferenceApi(
        client: gh<_i442.AuthenticatedHttpApiClient>(),
      ),
    );
    gh.lazySingleton<_i99.OmnioApi>(
      () => _i99.OmnioApi(client: gh<_i442.AuthenticatedHttpApiClient>()),
    );
    gh.lazySingleton<_i373.FeedbackPromptConfigApi>(
      () => _i373.FeedbackPromptConfigApi(
        source: gh<_i294.FeedbackPromptConfigSource>(),
      ),
    );
    gh.lazySingleton<_i727.AnalyticsApi>(
      () => _i727.AnalyticsApi(client: gh<_i791.AnalyticsClient>()),
    );
    gh.lazySingleton<_i276.VoiceModeConfigApi>(
      () => _i276.VoiceModeConfigApi(source: gh<_i172.VoiceModeConfigSource>()),
    );
    gh.lazySingleton<_i691.LegacyNativeStorageMigrationApi>(
      () => _i691.LegacyNativeStorageMigrationApi(
        storage: gh<_i100.LegacyNativeStorage>(),
      ),
    );
    gh.lazySingleton<_i741.DesktopLinkEmailRepository>(
      () => _i741.DesktopLinkEmailRepository(
        api: gh<_i585.DesktopLinkEmailApi>(),
      ),
    );
    gh.lazySingleton<_i682.TemporaryDirectoryClient>(
      () => _i682.TemporaryDirectoryClient(
        provider: gh<_i800.TemporaryDirectoryProvider>(),
      ),
    );
    gh.lazySingleton<_i217.RegisteredBridgesStore>(
      () => _i217.RegisteredBridgesStore(
        persister: gh<_i903.PersisterRepository>(),
        authSession: gh<_i442.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i590.SignedOutDispatcher>(
      () => _i590.SignedOutDispatcher(
        authSession: gh<_i442.AuthSession>(),
        routeDispatcher: gh<_i951.RouteDispatcher>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i176.VoiceApi>(
      () => _i176.VoiceApi(
        client: gh<_i442.AuthenticatedHttpApiClient>(),
        deviceLanguages: gh<_i228.DeviceLanguages>(),
      ),
    );
    gh.lazySingleton<_i736.OnDeviceSpeechApi>(
      () => _i736.OnDeviceSpeechApi(source: gh<_i598.OnDeviceSpeechSource>()),
    );
    gh.lazySingleton<_i602.AccountDeletionRepository>(
      () => _i602.AccountDeletionRepository(
        api: gh<_i350.AccountDeletionApi>(),
        deviceDescriptorProvider: gh<_i442.OAuthDeviceDescriptorProvider>(),
      ),
    );
    gh.lazySingleton<_i513.HostFileRepository>(
      () => _i513.HostFileRepository(client: gh<_i685.HostFileClient>()),
    );
    gh.lazySingleton<_i231.RealtimeVoiceClient>(
      () => _i231.RealtimeVoiceClient(
        tokenProvider: gh<_i442.AuthTokenProvider>(),
        deviceLanguages: gh<_i228.DeviceLanguages>(),
      ),
    );
    gh.lazySingleton<_i674.PluginAuthenticationBrowserService>(
      () => _i674.PluginAuthenticationBrowserService(
        loopbackServer: gh<_i456.PluginAuthenticationLoopbackServer>(),
        browser: gh<_i732.PluginAuthenticationBrowser>(),
        lifecycleSource: gh<_i904.LifecycleSource>(),
      ),
    );
    gh.lazySingleton<_i695.LegacyNativeStorageMigrationRepository>(
      () => _i695.LegacyNativeStorageMigrationRepository(
        api: gh<_i691.LegacyNativeStorageMigrationApi>(),
      ),
    );
    gh.lazySingleton<_i986.RoomKeyRecordStorage>(
      () => _i986.RoomKeyRecordStorage(
        storage: gh<_i903.SecureStorageRepository>(),
      ),
    );
    gh.lazySingleton<_i258.InstalledAppBuildApi>(
      () => _i258.InstalledAppBuildApi(
        source: gh<_i957.InstalledAppBuildSource>(),
      ),
    );
    gh.lazySingleton<_i509.VoiceModeRepository>(
      () =>
          _i509.VoiceModeRepository(configApi: gh<_i276.VoiceModeConfigApi>()),
    );
    gh.lazySingleton<_i556.AttributionApi>(
      () => _i556.AttributionApi(client: gh<_i14.AttributionClient>()),
    );
    gh.lazySingleton<_i298.FounderCallConfigApi>(
      () => _i298.FounderCallConfigApi(
        source: gh<_i1059.FounderCallConfigSource>(),
      ),
    );
    gh.lazySingleton<_i938.MessageImageApi>(
      () => _i938.MessageImageApi(client: gh<_i519.Client>()),
    );
    gh.lazySingleton<_i812.HarnessTextDraftRepository>(
      () => _i812.HarnessTextDraftRepository(
        authSession: gh<_i442.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i835.LegalApi>(
      () => _i835.LegalApi(client: gh<_i442.HttpApiClient>()),
    );
    gh.lazySingleton<_i274.AnalyticsRepository>(
      () => _i274.AnalyticsRepository(api: gh<_i727.AnalyticsApi>()),
    );
    gh.lazySingleton<_i1067.ProductAnalyticsEventRepository>(
      () => _i1067.ProductAnalyticsEventRepository(
        api: gh<_i221.ProductAnalyticsEventApi>(),
      ),
    );
    gh.lazySingleton<_i64.ComposerDraftStorage>(
      () =>
          _i64.ComposerDraftStorage(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i945.FeedbackPromptStorage>(
      () => _i945.FeedbackPromptStorage(
        persister: gh<_i903.PersisterRepository>(),
      ),
    );
    gh.lazySingleton<_i964.FounderCallStorage>(
      () =>
          _i964.FounderCallStorage(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i407.NotificationPreferencesDeviceIdStorage>(
      () => _i407.NotificationPreferencesDeviceIdStorage(
        persister: gh<_i903.PersisterRepository>(),
      ),
    );
    gh.lazySingleton<_i197.ProductAnalyticsPreferenceStorage>(
      () => _i197.ProductAnalyticsPreferenceStorage(
        persister: gh<_i903.PersisterRepository>(),
      ),
    );
    gh.lazySingleton<_i979.QueuedMessageStorage>(
      () => _i979.QueuedMessageStorage(
        persister: gh<_i903.PersisterRepository>(),
      ),
    );
    gh.lazySingleton<_i267.TargetBridgeStorage>(
      () =>
          _i267.TargetBridgeStorage(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i209.AppearanceStore>(
      () => _i209.AppearanceStore(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i494.BridgeRestartStore>(
      () =>
          _i494.BridgeRestartStore(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i901.ChatInputModeStore>(
      () =>
          _i901.ChatInputModeStore(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i720.OpenSesoriProfileStore>(
      () => _i720.OpenSesoriProfileStore(
        persister: gh<_i903.PersisterRepository>(),
      ),
    );
    gh.lazySingleton<_i722.SesoriFunnelStore>(
      () => _i722.SesoriFunnelStore(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i453.SesoriOpeningRepository>(
      () => _i453.SesoriOpeningRepository(
        persister: gh<_i903.PersisterRepository>(),
      ),
    );
    gh.lazySingleton<_i395.SesoriSetupStore>(
      () => _i395.SesoriSetupStore(persister: gh<_i903.PersisterRepository>()),
    );
    gh.lazySingleton<_i507.InstalledAppBuildRepository>(
      () => _i507.InstalledAppBuildRepository(
        api: gh<_i258.InstalledAppBuildApi>(),
      ),
    );
    gh.lazySingleton<_i649.AnalyticsReleaseCutoffApi>(
      () => _i649.AnalyticsReleaseCutoffApi(
        source: gh<_i345.AnalyticsReleaseCutoffSource>(),
      ),
    );
    gh.lazySingleton<_i818.SessionLaunchRepository>(
      () => _i818.SessionLaunchRepository(
        storage: gh<_i384.SessionLaunchStorage>(),
      ),
    );
    gh.lazySingleton<_i205.BridgeRepository>(
      () => _i205.BridgeRepository(api: gh<_i385.BridgeApi>()),
    );
    gh.lazySingleton<_i862.RelayDeviceSigner>(
      () => _i862.DeviceKeyRelaySigner(
        storage: gh<_i903.SecureStorageRepository>(),
        enrollment: gh<_i442.DeviceKeyEnrollment>(),
        cryptoService: gh<_i553.RelayCryptoService>(),
      ),
    );
    gh.lazySingleton<_i843.LegacyNativeStorageMigrationService>(
      () => _i843.LegacyNativeStorageMigrationService(
        source: gh<_i695.LegacyNativeStorageMigrationRepository>(),
        persister: gh<_i903.PersisterRepository>(),
        secrets: gh<_i903.SecureStorageRepository>(),
      ),
    );
    gh.lazySingleton<_i894.AttachmentThumbnailStorage>(
      () => _i898.FileAttachmentThumbnailStorage(
        temporaryDirectoryClient: gh<_i682.TemporaryDirectoryClient>(),
      ),
    );
    gh.lazySingleton<_i476.BridgeKeyLookup>(
      () => _i82.BridgeKeyDirectoryService(
        bridgeRepository: gh<_i205.BridgeRepository>(),
      ),
    );
    gh.lazySingleton<_i557.PageDraftRepository>(
      () => _i557.PageDraftRepository(
        storage: gh<_i64.ComposerDraftStorage>(),
        authSession: gh<_i442.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i131.TodoNoteDraftRepository>(
      () => _i131.TodoNoteDraftRepository(
        storage: gh<_i64.ComposerDraftStorage>(),
        authSession: gh<_i442.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i933.LegalRepository>(
      () => _i933.LegalRepository(api: gh<_i835.LegalApi>()),
    );
    gh.lazySingleton<_i860.FeedbackRepository>(
      () => _i860.FeedbackRepository(
        api: gh<_i872.FeedbackApi>(),
        installedAppBuildApi: gh<_i258.InstalledAppBuildApi>(),
      ),
    );
    gh.lazySingleton<_i471.NotificationRepository>(
      () => _i471.NotificationRepository(
        api: gh<_i400.NotificationApi>(),
        deviceIdStorage: gh<_i407.NotificationPreferencesDeviceIdStorage>(),
      ),
    );
    gh.lazySingleton<_i369.ConnectionService>(
      () => _i369.ConnectionService(
        gh<_i553.RelayCryptoService>(),
        gh<_i986.RoomKeyRecordStorage>(),
        gh<_i862.RelayDeviceSigner>(),
        gh<_i476.BridgeKeyLookup>(),
        gh<_i267.TargetBridgeStorage>(),
        gh<_i442.AuthTokenProvider>(),
        gh<_i442.AuthSession>(),
        gh<_i904.LifecycleSource>(),
        gh<_i553.FailureReporter>(),
      ),
    );
    gh.lazySingleton<_i107.VoiceRepository>(
      () => _i107.VoiceRepository(
        api: gh<_i176.VoiceApi>(),
        realtimeClient: gh<_i231.RealtimeVoiceClient>(),
        onDeviceSpeechApi: gh<_i736.OnDeviceSpeechApi>(),
      ),
    );
    gh.lazySingleton<_i804.ProductAnalyticsPreferenceRepository>(
      () => _i804.ProductAnalyticsPreferenceRepository(
        api: gh<_i560.ProductAnalyticsPreferenceApi>(),
        storage: gh<_i197.ProductAnalyticsPreferenceStorage>(),
      ),
    );
    gh.lazySingleton<_i993.AttributionRepository>(
      () => _i993.AttributionRepository(
        api: gh<_i556.AttributionApi>(),
        claimStorage: gh<_i275.AttributionClaimStorage>(),
      ),
    );
    gh.lazySingleton<_i572.BridgeRestartTracker>(
      () => _i572.BridgeRestartTracker(
        gh<_i369.ConnectionService>(),
        store: gh<_i494.BridgeRestartStore>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i555.ProductAnalyticsPreferenceService>(
      () => _i555.ProductAnalyticsPreferenceService(
        capability: gh<_i684.AnalyticsRuntimeCapability>(),
        authSession: gh<_i442.AuthSession>(),
        preferenceRepository: gh<_i804.ProductAnalyticsPreferenceRepository>(),
        lifecycleSource: gh<_i904.LifecycleSource>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i137.IssueReportRepository>(
      () => _i137.IssueReportRepository(
        api: gh<_i226.IssueReportApi>(),
        installedAppBuildApi: gh<_i258.InstalledAppBuildApi>(),
        deviceDescriptorProvider: gh<_i442.OAuthDeviceDescriptorProvider>(),
      ),
    );
    gh.lazySingleton<_i479.ConnectionNotificationObservationApi>(
      () => _i479.ConnectionNotificationObservationApi(
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i37.ViewDeclarationApi>(
      () => _i37.ViewDeclarationApi(
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i458.NotificationPreferencesRepository>(
      () => _i458.NotificationPreferencesRepository(
        api: gh<_i396.NotificationPreferencesApi>(),
        deviceIdStorage: gh<_i407.NotificationPreferencesDeviceIdStorage>(),
      ),
    );
    gh.lazySingleton<_i906.NotificationPreferencesService>(
      () => _i906.NotificationPreferencesService(
        authSession: gh<_i442.AuthSession>(),
        repository: gh<_i458.NotificationPreferencesRepository>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i672.AnalyticsReleaseCutoffRepository>(
      () => _i672.AnalyticsReleaseCutoffRepository(
        api: gh<_i649.AnalyticsReleaseCutoffApi>(),
      ),
    );
    gh.lazySingleton<_i733.FounderCallRepository>(
      () => _i733.FounderCallRepository(
        configApi: gh<_i298.FounderCallConfigApi>(),
        storage: gh<_i964.FounderCallStorage>(),
      ),
    );
    gh.lazySingleton<_i723.FeedbackPromptRepository>(
      () => _i723.FeedbackPromptRepository(
        configApi: gh<_i373.FeedbackPromptConfigApi>(),
        storage: gh<_i945.FeedbackPromptStorage>(),
      ),
    );
    gh.lazySingleton<_i996.FileReferenceOpenService>(
      () => _i996.FileReferenceOpenService(
        connectionService: gh<_i369.ConnectionService>(),
        locality: gh<_i1023.ActiveBridgeLocality>(),
        urlLauncher: gh<_i305.UrlLauncher>(),
      ),
    );
    gh.lazySingleton<_i678.ConnectionNotificationObservationRepository>(
      () => _i678.ConnectionNotificationObservationRepository(
        api: gh<_i479.ConnectionNotificationObservationApi>(),
        deviceIdStorage: gh<_i407.NotificationPreferencesDeviceIdStorage>(),
      ),
    );
    gh.lazySingleton<_i857.RelayHttpApiClient>(
      () => _i857.RelayHttpApiClient(gh<_i369.ConnectionService>()),
    );
    gh.lazySingleton<_i659.NotificationRegistrationService>(
      () => _i659.NotificationRegistrationService(
        repository: gh<_i471.NotificationRepository>(),
        authSession: gh<_i442.AuthSession>(),
        pushMessagingSource: gh<_i330.PushMessagingSource>(),
        lifecycleSource: gh<_i904.LifecycleSource>(),
        systemSettingsOpener: gh<_i498.SystemSettingsOpener>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i317.AnalyticsCrawlGateService>(
      () => _i317.AnalyticsCrawlGateService(
        authSession: gh<_i442.AuthSession>(),
        releaseCutoffRepository: gh<_i672.AnalyticsReleaseCutoffRepository>(),
        installedAppBuildRepository: gh<_i507.InstalledAppBuildRepository>(),
      ),
    );
    gh.lazySingleton<_i183.ComputerPeekClient>(
      () => _i183.ComputerPeekClient(
        cryptoService: gh<_i553.RelayCryptoService>(),
        authTokenProvider: gh<_i442.AuthTokenProvider>(),
        deviceSigner: gh<_i862.RelayDeviceSigner>(),
        bridgeKeyLookup: gh<_i476.BridgeKeyLookup>(),
      ),
    );
    gh.lazySingleton<_i581.SesoriApi>(
      () => _i581.SesoriApi(
        client: gh<_i857.RelayHttpApiClient>(),
        peekClient: gh<_i183.ComputerPeekClient>(),
      ),
    );
    gh.lazySingleton<_i204.ProductAnalyticsService>(
      () => _i204.ProductAnalyticsService(
        analyticsRepository: gh<_i274.AnalyticsRepository>(),
        preferenceService: gh<_i555.ProductAnalyticsPreferenceService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i959.ConnectionNotificationObservationService>(
      () => _i959.ConnectionNotificationObservationService(
        connectionService: gh<_i369.ConnectionService>(),
        repository: gh<_i678.ConnectionNotificationObservationRepository>(),
      ),
    );
    gh.lazySingleton<_i210.AddedMcpServersApi>(
      () => _i210.AddedMcpServersApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i611.AgentsApi>(
      () => _i611.AgentsApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i415.BridgeSettingsApi>(
      () => _i415.BridgeSettingsApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i256.CalendarApi>(
      () => _i256.CalendarApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i222.DesktopUpdateOfferApi>(
      () => _i222.DesktopUpdateOfferApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i1068.FilesystemApi>(
      () => _i1068.FilesystemApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i848.HostUpdateApi>(
      () => _i848.HostUpdateApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i104.InboxApi>(
      () => _i104.InboxApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i187.McpApi>(
      () => _i187.McpApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i232.PermissionApi>(
      () => _i232.PermissionApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i546.PluginApi>(
      () => _i546.PluginApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i734.ProjectApi>(
      () => _i734.ProjectApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i675.PullRequestWatchApi>(
      () => _i675.PullRequestWatchApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i891.RestartImpactApi>(
      () => _i891.RestartImpactApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i248.SecretsApi>(
      () => _i248.SecretsApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i603.SessionApi>(
      () => _i603.SessionApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i617.SideChatApi>(
      () => _i617.SideChatApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i874.VoiceSummaryApi>(
      () => _i874.VoiceSummaryApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i809.WeeklyAllowanceApi>(
      () => _i809.WeeklyAllowanceApi(client: gh<_i857.RelayHttpApiClient>()),
    );
    gh.lazySingleton<_i763.AccountDeletionService>(
      () => _i763.AccountDeletionService(
        repository: gh<_i602.AccountDeletionRepository>(),
        analyticsPreferenceRepository:
            gh<_i804.ProductAnalyticsPreferenceRepository>(),
        deviceSigner: gh<_i862.RelayDeviceSigner>(),
        authSession: gh<_i442.AuthSession>(),
        authTokenProvider: gh<_i442.AuthTokenProvider>(),
        urlLauncher: gh<_i305.UrlLauncher>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i143.ViewDeclarationRepository>(
      () => _i143.ViewDeclarationRepository(api: gh<_i37.ViewDeclarationApi>()),
    );
    gh.lazySingleton<_i508.SseEventTracker>(
      () => _i508.SseEventTracker(
        gh<_i369.ConnectionService>(),
        failureReporter: gh<_i553.FailureReporter>(),
      ),
    );
    gh.lazySingleton<_i705.ComposerAttachmentDispatcher>(
      () => _i705.ComposerAttachmentDispatcher(
        filePicker: gh<_i907.ComposerFilePicker>(),
        downscaleBuilder: gh<_i293.ComposerImageDownscaleBuilder>(),
        hostFiles: gh<_i513.HostFileRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
        locality: gh<_i1023.ActiveBridgeLocality>(),
      ),
    );
    gh.lazySingleton<_i230.DesktopUpdateOfferRepository>(
      () => _i230.DesktopUpdateOfferRepository(
        api: gh<_i222.DesktopUpdateOfferApi>(),
      ),
    );
    gh.lazySingleton<_i198.ComposerDraftRepository>(
      () => _i198.ComposerDraftRepository(
        storage: gh<_i64.ComposerDraftStorage>(),
        queuedMessages: gh<_i979.QueuedMessageStorage>(),
        authSession: gh<_i442.AuthSession>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i171.AddedMcpServersRepository>(
      () =>
          _i171.AddedMcpServersRepository(api: gh<_i210.AddedMcpServersApi>()),
    );
    gh.lazySingleton<_i334.SideChatRepository>(
      () => _i334.SideChatRepository(api: gh<_i617.SideChatApi>()),
    );
    gh.lazySingleton<_i888.AnalyticsRouteListener>(
      () => _i888.AnalyticsRouteListener(
        routeSource: gh<_i366.RouteSource>(),
        analyticsService: gh<_i204.ProductAnalyticsService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i10.CalendarRepository>(
      () => _i10.CalendarRepository(api: gh<_i256.CalendarApi>()),
    );
    gh.lazySingleton<_i184.OmnioRepository>(
      () => _i184.OmnioRepository(
        api: gh<_i99.OmnioApi>(),
        sessionApi: gh<_i603.SessionApi>(),
        persister: gh<_i903.PersisterRepository>(),
        transport: gh<_i469.OmnioTransport>(),
        failureReporter: gh<_i553.FailureReporter>(),
      ),
    );
    gh.lazySingleton<_i285.InstallationAnalyticsService>(
      () => _i285.InstallationAnalyticsService(
        capability: gh<_i684.AnalyticsRuntimeCapability>(),
        repository: gh<_i274.AnalyticsRepository>(),
        attributionRepository: gh<_i993.AttributionRepository>(),
      ),
    );
    gh.lazySingleton<_i492.AttributionService>(
      () => _i492.AttributionService(
        repository: gh<_i993.AttributionRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i322.AgentsRepository>(
      () => _i322.AgentsRepository(api: gh<_i611.AgentsApi>()),
    );
    gh.lazySingleton<_i7.SessionRepository>(
      () => _i7.SessionRepository(api: gh<_i603.SessionApi>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i703.FilePreviewRepository>(
      () => _i703.FilePreviewRepository(
        api: gh<_i1068.FilesystemApi>(),
        files: gh<_i559.PreviewFileStorage>(),
        diskSpace: gh<_i133.FreeDiskSpace>(),
        videoPlayback: gh<_i443.VideoPlayback>(),
      ),
    );
    gh.lazySingleton<_i881.LargeFileLoadService>(
      () => _i881.LargeFileLoadService(
        repository: gh<_i703.FilePreviewRepository>(),
        connection: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i773.HostUpdateRepository>(
      () => _i773.HostUpdateRepository(api: gh<_i848.HostUpdateApi>()),
    );
    gh.lazySingleton<_i108.SesoriRepository>(
      () => _i108.SesoriRepository(api: gh<_i581.SesoriApi>()),
    );
    gh.lazySingleton<_i699.RegisteredBridgesService>(
      () => _i699.RegisteredBridgesService(
        bridgeRepository: gh<_i205.BridgeRepository>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
        registeredBridgesStore: gh<_i217.RegisteredBridgesStore>(),
        connectionService: gh<_i369.ConnectionService>(),
        authSession: gh<_i442.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i772.AddedMcpSignInService>(
      () => _i772.AddedMcpSignInService(
        repository: gh<_i171.AddedMcpServersRepository>(),
        browser: gh<_i674.PluginAuthenticationBrowserService>(),
        connection: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i337.PluginRepository>(
      () => _i337.PluginRepository(api: gh<_i546.PluginApi>()),
    );
    gh.lazySingleton<_i905.FeedbackPromptService>(
      () => _i905.FeedbackPromptService(
        connectionService: gh<_i369.ConnectionService>(),
        lifecycleSource: gh<_i904.LifecycleSource>(),
        repository: gh<_i723.FeedbackPromptRepository>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i864.VoiceSummaryRepository>(
      () => _i864.VoiceSummaryRepository(api: gh<_i874.VoiceSummaryApi>()),
    );
    gh.lazySingleton<_i1013.FounderCallService>(
      () => _i1013.FounderCallService(
        connectionService: gh<_i369.ConnectionService>(),
        repository: gh<_i733.FounderCallRepository>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i403.PullRequestWatchRepository>(
      () => _i403.PullRequestWatchRepository(
        api: gh<_i675.PullRequestWatchApi>(),
      ),
    );
    gh.lazySingleton<_i737.HostRestartService>(
      () => _i737.HostRestartService(
        connectionService: gh<_i369.ConnectionService>(),
        repository: gh<_i773.HostUpdateRepository>(),
        bridgeRestartTracker: gh<_i572.BridgeRestartTracker>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i578.PendingPageService>(
      () => _i578.PendingPageService(
        repository: gh<_i7.SessionRepository>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
      ),
    );
    gh.lazySingleton<_i80.ProjectRepository>(
      () => _i80.ProjectRepository(api: gh<_i734.ProjectApi>()),
    );
    gh.lazySingleton<_i110.PluginManagementService>(
      () => _i110.PluginManagementService(
        pluginRepository: gh<_i337.PluginRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
        authenticationBrowserService:
            gh<_i674.PluginAuthenticationBrowserService>(),
        activeBridgeLocality: gh<_i1023.ActiveBridgeLocality>(),
      ),
    );
    gh.lazySingleton<_i474.RestartImpactRepository>(
      () => _i474.RestartImpactRepository(api: gh<_i891.RestartImpactApi>()),
    );
    gh.lazySingleton<_i386.DesktopLinkEmailService>(
      () => _i386.DesktopLinkEmailService(
        repository: gh<_i741.DesktopLinkEmailRepository>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
        failureReporter: gh<_i553.FailureReporter>(),
      ),
    );
    gh.lazySingleton<_i831.SesoriProfileService>(
      () => _i831.SesoriProfileService(
        connectionService: gh<_i369.ConnectionService>(),
        repository: gh<_i108.SesoriRepository>(),
        openProfileStore: gh<_i720.OpenSesoriProfileStore>(),
      ),
    );
    gh.lazySingleton<_i283.VideoStreamService>(
      () => _i283.VideoStreamService(
        files: gh<_i881.LargeFileLoadService>(),
        server: gh<_i392.PreviewVideoServer>(),
        lifecycle: gh<_i904.LifecycleSource>(),
      ),
    );
    gh.lazySingleton<_i66.SesoriChatService>(
      () => _i66.SesoriChatService(
        profileService: gh<_i831.SesoriProfileService>(),
        routeSource: gh<_i366.RouteSource>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i8.SessionLaunchService>(
      () => _i8.SessionLaunchService(
        sessionRepository: gh<_i7.SessionRepository>(),
        launchRepository: gh<_i818.SessionLaunchRepository>(),
        feedbackPromptService: gh<_i905.FeedbackPromptService>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
        authSession: gh<_i442.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.factoryParam<_i169.AgentQuestionPageSource, String, String>(
      (requestId, sessionId) => _i169.AgentQuestionPageSource(
        service: gh<_i578.PendingPageService>(),
        connectionService: gh<_i369.ConnectionService>(),
        requestId: requestId,
        sessionId: sessionId,
      ),
    );
    gh.lazySingleton<_i101.BridgeSettingsRepository>(
      () => _i101.BridgeSettingsRepository(
        bridgeSettingsApi: gh<_i415.BridgeSettingsApi>(),
      ),
    );
    gh.lazySingleton<_i709.SessionDetailLoadService>(
      () => _i709.SessionDetailLoadService(
        repository: gh<_i7.SessionRepository>(),
        pluginRepository: gh<_i337.PluginRepository>(),
        sideChatRepository: gh<_i334.SideChatRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i426.PendingFormService>(
      () => _i426.PendingFormService(repository: gh<_i7.SessionRepository>()),
    );
    gh.lazySingleton<_i387.SessionAbortService>(
      () => _i387.SessionAbortService(repository: gh<_i7.SessionRepository>()),
    );
    gh.lazySingleton<_i432.SessionApprovalService>(
      () =>
          _i432.SessionApprovalService(repository: gh<_i7.SessionRepository>()),
    );
    gh.lazySingleton<_i134.SessionAutoContinuationService>(
      () => _i134.SessionAutoContinuationService(
        repository: gh<_i7.SessionRepository>(),
      ),
    );
    gh.lazySingleton<_i883.SessionExternalActionService>(
      () => _i883.SessionExternalActionService(
        repository: gh<_i7.SessionRepository>(),
      ),
    );
    gh.lazySingleton<_i18.SessionViewingService>(
      () => _i18.SessionViewingService(
        viewRepository: gh<_i143.ViewDeclarationRepository>(),
        lifecycleSource: gh<_i904.LifecycleSource>(),
      ),
    );
    gh.lazySingleton<_i531.MessageImageRepository>(
      () => _i531.MessageImageRepository(
        api: gh<_i938.MessageImageApi>(),
        sessionApi: gh<_i603.SessionApi>(),
        authSession: gh<_i442.AuthSession>(),
        attachmentThumbnailStorage: gh<_i894.AttachmentThumbnailStorage>(),
      ),
    );
    gh.lazySingleton<_i771.InboxRepository>(
      () => _i771.InboxRepository(
        api: gh<_i104.InboxApi>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i679.PermissionRepository>(
      () => _i679.PermissionRepository(api: gh<_i232.PermissionApi>()),
    );
    gh.lazySingleton<_i815.WeeklyAllowanceRepository>(
      () => _i815.WeeklyAllowanceRepository(
        pluginApi: gh<_i546.PluginApi>(),
        api: gh<_i809.WeeklyAllowanceApi>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i349.McpRepository>(
      () => _i349.McpRepository(api: gh<_i187.McpApi>()),
    );
    gh.lazySingleton<_i399.IssueReportService>(
      () => _i399.IssueReportService(
        repository: gh<_i137.IssueReportRepository>(),
        projectRepository: gh<_i80.ProjectRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
        authSession: gh<_i442.AuthSession>(),
        inboxRepository: gh<_i771.InboxRepository>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
      ),
    );
    gh.lazySingleton<_i747.SecretsRepository>(
      () => _i747.SecretsRepository(api: gh<_i248.SecretsApi>()),
    );
    gh.lazySingleton<_i326.AgentStopService>(
      () => _i326.AgentStopService(
        abortService: gh<_i387.SessionAbortService>(),
        sessionRepository: gh<_i7.SessionRepository>(),
        composerDraftRepository: gh<_i198.ComposerDraftRepository>(),
      ),
    );
    gh.lazySingleton<_i895.QueuedPromptTakeBackService>(
      () => _i895.QueuedPromptTakeBackService(
        sessionRepository: gh<_i7.SessionRepository>(),
        composerDraftRepository: gh<_i198.ComposerDraftRepository>(),
      ),
    );
    gh.lazySingleton<_i704.ProjectListService>(
      () => _i704.ProjectListService(repository: gh<_i80.ProjectRepository>()),
    );
    gh.lazySingleton<_i500.SesoriFunnelAnalyticsService>(
      () => _i500.SesoriFunnelAnalyticsService(
        attributionRepository: gh<_i993.AttributionRepository>(),
        analyticsService: gh<_i204.ProductAnalyticsService>(),
        profileService: gh<_i831.SesoriProfileService>(),
        sessionRepository: gh<_i7.SessionRepository>(),
        store: gh<_i722.SesoriFunnelStore>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i586.McpAuthenticationService>(
      () => _i586.McpAuthenticationService(
        repository: gh<_i349.McpRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
        managementService: gh<_i110.PluginManagementService>(),
        browserService: gh<_i674.PluginAuthenticationBrowserService>(),
        locality: gh<_i1023.ActiveBridgeLocality>(),
      ),
    );
    gh.factory<_i948.McpService>(
      () => _i948.McpService(
        repository: gh<_i349.McpRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
        urlLauncher: gh<_i305.UrlLauncher>(),
      ),
    );
    gh.lazySingleton<_i370.SelectedComputerService>(
      () => _i370.SelectedComputerService(
        connectionService: gh<_i369.ConnectionService>(),
        activeBridgeLocality: gh<_i1023.ActiveBridgeLocality>(),
        registeredBridgesService: gh<_i699.RegisteredBridgesService>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i433.ComputerSwitchDispatcher>(
      () => _i433.ComputerSwitchDispatcher(
        selectedComputerService: gh<_i370.SelectedComputerService>(),
        routeDispatcher: gh<_i951.RouteDispatcher>(),
      ),
    );
    gh.lazySingleton<_i859.OmnioOrchestratorService>(
      () => _i859.OmnioOrchestratorService(
        sessionRepository: gh<_i7.SessionRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i573.CatalogRescanService>(
      () => _i573.CatalogRescanService(
        pluginRepository: gh<_i337.PluginRepository>(),
        managementService: gh<_i110.PluginManagementService>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.factoryParam<_i954.InboxQuestionPageSource, String, String>(
      (profileId, pageId) => _i954.InboxQuestionPageSource(
        repository: gh<_i771.InboxRepository>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
        connectionService: gh<_i369.ConnectionService>(),
        profileId: profileId,
        pageId: pageId,
      ),
    );
    gh.lazySingleton<_i886.InboxItemOpenService>(
      () => _i886.InboxItemOpenService(
        profileService: gh<_i831.SesoriProfileService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i588.SesoriAgentsService>(
      () => _i588.SesoriAgentsService(
        agentsRepository: gh<_i322.AgentsRepository>(),
        calendarRepository: gh<_i10.CalendarRepository>(),
        pullRequestWatchRepository: gh<_i403.PullRequestWatchRepository>(),
        sessionRepository: gh<_i7.SessionRepository>(),
        pluginManagementService: gh<_i110.PluginManagementService>(),
        profileService: gh<_i831.SesoriProfileService>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i211.McpSignInService>(
      () => _i211.McpSignInService(
        authentication: gh<_i586.McpAuthenticationService>(),
        sessions: gh<_i7.SessionRepository>(),
      ),
    );
    gh.lazySingleton<_i489.SesoriAiWriteService>(
      () => _i489.SesoriAiWriteService(
        agentsService: gh<_i588.SesoriAgentsService>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i1033.BridgeSettingsService>(
      () => _i1033.BridgeSettingsService(
        repository: gh<_i101.BridgeSettingsRepository>(),
        connectionService: gh<_i369.ConnectionService>(),
      ),
    );
    gh.lazySingleton<_i434.GoneComputerDispatcher>(
      () => _i434.GoneComputerDispatcher(
        registeredBridgesService: gh<_i699.RegisteredBridgesService>(),
        selectedComputerService: gh<_i370.SelectedComputerService>(),
        routeDispatcher: gh<_i951.RouteDispatcher>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i102.ForegroundNotificationDispatcher>(
      () => _i102.ForegroundNotificationDispatcher(
        notificationPreferencesService:
            gh<_i906.NotificationPreferencesService>(),
        localNotificationClient: gh<_i1037.LocalNotificationClient>(),
        pushMessagingSource: gh<_i330.PushMessagingSource>(),
        routeSource: gh<_i366.RouteSource>(),
        lifecycleSource: gh<_i904.LifecycleSource>(),
        connectionService: gh<_i369.ConnectionService>(),
        chatService: gh<_i66.SesoriChatService>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i72.MessageComposerRestoreService>(
      () => _i72.MessageComposerRestoreService(
        images: gh<_i531.MessageImageRepository>(),
        filePreviews: gh<_i703.FilePreviewRepository>(),
      ),
    );
    gh.factory<_i870.ProjectInventoryService>(
      () => _i870.ProjectInventoryService(
        connectionService: gh<_i369.ConnectionService>(),
        sseEventTracker: gh<_i508.SseEventTracker>(),
        projectListService: gh<_i704.ProjectListService>(),
        registeredBridgesService: gh<_i699.RegisteredBridgesService>(),
        productAnalyticsService: gh<_i204.ProductAnalyticsService>(),
        catalogRescanService: gh<_i573.CatalogRescanService>(),
      ),
    );
    gh.lazySingleton<_i73.MessageThumbnailCacheService>(
      () => _i73.MessageThumbnailCacheService(
        repository: gh<_i531.MessageImageRepository>(),
        authSession: gh<_i442.AuthSession>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i516.NotificationOpenDispatcher>(
      () => _i516.NotificationOpenDispatcher(
        authSession: gh<_i442.AuthSession>(),
        pushMessagingSource: gh<_i330.PushMessagingSource>(),
        localNotificationClient: gh<_i1037.LocalNotificationClient>(),
        routeDispatcher: gh<_i951.RouteDispatcher>(),
        routeSource: gh<_i366.RouteSource>(),
        selectedComputerService: gh<_i370.SelectedComputerService>(),
        computerSwitchDispatcher: gh<_i433.ComputerSwitchDispatcher>(),
        profileService: gh<_i831.SesoriProfileService>(),
        agentsService: gh<_i588.SesoriAgentsService>(),
        chatService: gh<_i66.SesoriChatService>(),
        inboxItemOpenService: gh<_i886.InboxItemOpenService>(),
      ),
    );
    gh.lazySingleton<_i680.VoiceTranscriptionService>(
      () => _i680.VoiceTranscriptionService(
        repository: gh<_i107.VoiceRepository>(),
        voiceModeRepository: gh<_i509.VoiceModeRepository>(),
        agentsService: gh<_i588.SesoriAgentsService>(),
        capture: gh<_i359.VoiceCapture>(),
        lifecycleSource: gh<_i904.LifecycleSource>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.factory<_i320.VoiceDictation>(
      () => _i320.VoiceDictation.create(
        service: gh<_i680.VoiceTranscriptionService>(),
      ),
    );
    return this;
  }
}
