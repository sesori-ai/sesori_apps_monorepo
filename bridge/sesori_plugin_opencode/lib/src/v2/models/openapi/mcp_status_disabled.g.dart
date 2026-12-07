// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.4.5 (891bb1ba27226896e237752663fa4d9e5067ed1d)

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
