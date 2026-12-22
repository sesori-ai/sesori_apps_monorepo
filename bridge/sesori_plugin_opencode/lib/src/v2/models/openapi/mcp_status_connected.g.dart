// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.6.6 (bd15a6c20e7fc1af357e209f5627f184e644c40c)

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
