// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.5.1 (d98c6c183c72d0f9aa66108721b2a27c04936df2)

import 'package:meta/meta.dart';
import 'tool_content.g.dart';

@immutable
class ToolTextContent implements ToolContent {
  const ToolTextContent({
    required this.text,
  });

  factory ToolTextContent.fromJson(Map<String, dynamic> json) {
    return ToolTextContent(
      text: json["text"] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      "type": "text",
      "text": text,
    };
  }

  /// Returns a copy with non-null arguments replacing existing values.
  /// Nullable fields cannot be set to null through this helper; null means keep.
  ToolTextContent copyWith({
    String? text,
  }) {
    return ToolTextContent(
      text: text ?? this.text,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ToolTextContent &&
          other.text == text);

  @override
  int get hashCode => text.hashCode;

  final String text;
}
