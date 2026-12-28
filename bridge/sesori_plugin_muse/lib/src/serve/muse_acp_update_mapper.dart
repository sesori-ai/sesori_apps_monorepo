import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "models/muse_acp_frames.dart";
import "models/muse_serve_protocol.dart";

/// Maps Muse items, deltas and prompt blocks to their ACP counterparts. Holds
/// no state: the live item path and history replay share it.
abstract final class MuseAcpUpdateMapper() {
  static MuseTurnInputPart? inputPart({required MuseAcpPromptBlock block}) => switch (block) {
    MuseAcpTextPromptBlock(:final text) => MuseTurnInputPart.text(text: text),
    MuseAcpImagePromptBlock(:final data, :final mimeType) => MuseTurnInputPart.image(
      base64Data: data,
      mediaType: mimeType,
    ),
    // ponytail: Muse reads files itself, so a link becomes a line naming it.
    MuseAcpResourceLinkPromptBlock(:final uri, :final name) => MuseTurnInputPart.text(
      text: "Attached file: ${name ?? uri} ($uri)",
    ),
    MuseAcpUnknownPromptBlock() => null,
  };

  /// A streamed text delta as a message or thought chunk. Muse names the
  /// streamed field: none or `text` for the answer, `summary.N` for a
  /// reasoning summary. Tool output shows when its item completes, so other
  /// fields map to nothing.
  static MuseAcpUpdate? delta({required MuseItemDeltaParams params}) {
    final content = MuseAcpContent.text(text: params.delta);
    return switch (params.field) {
      null || "text" => MuseAcpUpdate.agentMessageChunk(content: content, messageId: params.itemId),
      final String field when field.startsWith("summary") => MuseAcpUpdate.agentThoughtChunk(
        content: content,
        messageId: params.itemId,
      ),
      _ => null,
    };
  }

  /// One history item as the ACP update that would have streamed it.
  static MuseAcpUpdate? replay({required MuseItem item}) {
    final text = item.text;
    final summary = item.summary;
    return switch (item.kind) {
      MuseItemKind.userMessage =>
        text == null
            ? null
            : MuseAcpUpdate.userMessageChunk(
                content: MuseAcpContent.text(text: text),
                messageId: item.itemId,
              ),
      MuseItemKind.agentMessage =>
        text == null
            ? null
            : MuseAcpUpdate.agentMessageChunk(
                content: MuseAcpContent.text(text: text),
                messageId: item.itemId,
              ),
      MuseItemKind.reasoning =>
        summary == null || summary.isEmpty
            ? null
            : MuseAcpUpdate.agentThoughtChunk(
                content: MuseAcpContent.text(text: summary.join("\n\n")),
                messageId: item.itemId,
              ),
      MuseItemKind.toolCall => toolCall(item: item),
      MuseItemKind.compaction || MuseItemKind.unknown => null,
    };
  }

  static MuseAcpUpdate toolCall({required MuseItem item}) => MuseAcpUpdate.toolCall(
    toolCallId: item.itemId,
    title: _toolTitle(item: item) ?? item.tool ?? "tool",
    status: _toolStatus(status: item.status),
    rawInput: _toolInput(item: item),
    content: _toolContent(item: item) ?? const [],
    meta: MuseAcpToolMeta(museTool: item.tool),
  );

  static MuseAcpUpdate toolCallUpdate({required MuseItem item}) => MuseAcpUpdate.toolCallUpdate(
    toolCallId: item.itemId,
    title: _toolTitle(item: item),
    status: _toolStatus(status: item.status),
    content: _toolContent(item: item),
    // Muse never reports a refused command as started, so this names the step.
    meta: MuseAcpToolMeta(museTool: item.tool),
  );

  static String? _toolTitle({required MuseItem item}) => switch (item.status) {
    MuseItemStatus.inProgress => item.displayLabel?.active,
    MuseItemStatus.completed ||
    MuseItemStatus.failed ||
    MuseItemStatus.cancelled ||
    MuseItemStatus.rejected ||
    MuseItemStatus.timedOut ||
    MuseItemStatus.unknown => item.displayLabel?.done,
  };

  static MuseAcpToolStatus _toolStatus({required MuseItemStatus status}) => switch (status) {
    MuseItemStatus.inProgress => MuseAcpToolStatus.inProgress,
    MuseItemStatus.completed => MuseAcpToolStatus.completed,
    MuseItemStatus.failed ||
    MuseItemStatus.cancelled ||
    MuseItemStatus.rejected ||
    MuseItemStatus.timedOut => MuseAcpToolStatus.failed,
    MuseItemStatus.unknown => MuseAcpToolStatus.pending,
  };

  static List<MuseAcpToolContent>? _toolContent({required MuseItem item}) => switch (item.visibleOutput ??
      item.failureReason) {
    final String text when text.isNotEmpty => [MuseAcpToolContent.content(content: MuseAcpContent.text(text: text))],
    _ => null,
  };

  /// Muse sends a tool's arguments as a JSON string.
  static Map<String, dynamic>? _toolInput({required MuseItem item}) {
    final args = item.args;
    if (args == null) return null;
    try {
      return switch (jsonDecode(args)) {
        final Map<String, dynamic> input => input,
        _ => null,
      };
    } on FormatException catch (error) {
      Log.w("[muse-serve] tool call ${item.itemId} has arguments that are not JSON", error);
      return null;
    }
  }
}
