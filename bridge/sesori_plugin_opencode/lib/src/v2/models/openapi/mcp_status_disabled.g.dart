// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.4.3 (4e517ca4987fd57daffef1b47dd16c31c165b114)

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
