// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.7.0 (0bca64a044e2313bc4120aabb9b7eef995dcee1c)

import 'package:meta/meta.dart';
import 'mcp_server_status.g.dart';

@immutable
class McpStatusDisabled implements McpServerStatus {
  const McpStatusDisabled();

  // ignore: avoid_unused_constructor_parameters
  factory McpStatusDisabled.fromJson(Map<String, dynamic> json) {
    return const McpStatusDisabled();
  }

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      "status": "disabled",
    };
  }

}
