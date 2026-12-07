// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.4.5 (891bb1ba27226896e237752663fa4d9e5067ed1d)

import 'package:meta/meta.dart';
import 'mcp_server_status.g.dart';

@immutable
class McpStatusConnected implements McpServerStatus {
  const McpStatusConnected();

  // ignore: avoid_unused_constructor_parameters
  factory McpStatusConnected.fromJson(Map<String, dynamic> json) {
    return const McpStatusConnected();
  }

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      "status": "connected",
    };
  }

}
