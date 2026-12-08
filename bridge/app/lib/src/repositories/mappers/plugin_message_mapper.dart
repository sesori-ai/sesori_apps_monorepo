import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "plugin_command_mapper.dart";
import "plugin_to_shared_mapping.dart";

/// Maps plugin-level message types to shared [Message] types.
extension PluginMessageMapper on PluginMessage {
  Message toSharedMessage({required String sessionId}) => switch (this) {
    PluginMessageUser(:final id, :final agent, :final time, :final promptId, :final invocation) => Message.user(
      id: id,
      sessionID: sessionId,
      agent: agent,
      time: time.toShared(),
      promptId: promptId,
      // A plugin names a run from its backend's record; otherwise bridge core
      // names the commands it sent itself.
      invocation: invocation?.toShared(),
      handoff: null,
    ),
    PluginMessageAssistant(
      :final id,
      :final agent,
      :final modelID,
      :final providerID,
      :final sender,
      :final time,
    ) =>
      Message.assistant(
        id: id,
        sessionID: sessionId,
        agent: agent,
        modelID: modelID,
        providerID: providerID,
        sender: sender.toShared(),
        time: time.toShared(),
        notice: null,
      ),
    PluginMessageError(
      :final id,
      :final agent,
      :final modelID,
      :final providerID,
      :final errorName,
      :final errorMessage,
      :final kind,
      :final time,
    ) =>
      Message.error(
        id: id,
        sessionID: sessionId,
        agent: agent,
        modelID: modelID,
        providerID: providerID,
        errorName: errorName,
        errorMessage: errorMessage,
        kind: kind.toShared(),
        time: time.toShared(),
      ),
  };
}

extension on PluginErrorKind {
  MessageErrorKind toShared() => switch (this) {
    PluginErrorKind.failure => MessageErrorKind.failure,
    PluginErrorKind.stopped => MessageErrorKind.stopped,
  };
}

extension on PluginMessageSender {
  MessageSender toShared() => switch (this) {
    PluginMessageSender.agent => MessageSender.agent,
    PluginMessageSender.system => MessageSender.system,
    PluginMessageSender.unknown => MessageSender.unknown,
  };
}

extension on PluginMessageTime? {
  MessageTime? toShared() {
    final time = this;
    return time == null ? null : MessageTime(created: time.created, completed: time.completed);
  }
}

extension PluginMessageWithPartsMapper on PluginMessageWithParts {
  MessageWithParts toSharedMessageWithParts({required String sessionId}) {
    // Backends emit unknown parts for content blocks they cannot model
    // (e.g. Claude's server_tool_use); skip them like the live event path.
    final visibleParts = [
      for (final part in parts)
        if (part is! PluginMessagePartUnknown) ?part.withoutSystemContext(),
    ];
    final notice = switch (visibleParts.whereType<PluginMessagePartText>().toList(growable: false)) {
      [final text] => parseSessionNotice(text: text.text),
      _ => null,
    };
    return MessageWithParts(
      info: switch ((info, notice)) {
        // The notice the bridge sent shows as the Sesori row its live echo
        // became, as no harness records the bridge's stamp.
        (PluginMessageUser(:final id, :final time), final notice?) => sesoriNoticeRow(
          id: id,
          sessionId: sessionId,
          time: time.toShared(),
          notice: switch (notice.frame) {
            final frame? => _sesoriNoticeOf(frame: frame),
            null => null,
          },
        ),
        (final message, _) => message.toSharedMessage(sessionId: sessionId),
      },
      parts: [for (final part in visibleParts) part.toShared(sessionId: sessionId).withoutSesoriFrames()],
    );
  }
}

/// The row a Sesori notice prompt shows as: Sesori's own message, live and on
/// reload alike, with what the notice is about when it said.
Message sesoriNoticeRow({
  required String id,
  required String sessionId,
  required MessageTime? time,
  required SesoriNotice? notice,
}) => Message.assistant(
  id: id,
  sessionID: sessionId,
  agent: null,
  modelID: null,
  providerID: null,
  sender: MessageSender.sesori,
  time: time,
  notice: notice,
);

/// The only place a notice's frame becomes a [SesoriNotice]. A kind this
/// bridge does not know, or a payload that does not fit its kind, shows as
/// the summary line alone.
SesoriNotice _sesoriNoticeOf({required SessionNoticeFrame frame}) {
  try {
    return SesoriNotice.fromJson({...frame.payload, "kind": frame.kind});
  } on Object catch (error, stackTrace) {
    Log.w("Showing a Sesori notice of kind ${frame.kind} without its details", error, stackTrace);
    return const SesoriNotice.unknown();
  }
}

extension SesoriNoticeFrameMapper on SesoriNotice {
  /// This notice as the frame [buildSessionNotice] writes, which
  /// [PluginMessageWithPartsMapper.toSharedMessageWithParts] reads back on
  /// reload.
  SessionNoticeFrame toFrame() {
    final json = toJson();
    return switch (json.remove("kind")) {
      final String kind => (kind: kind, payload: json),
      final kind => throw StateError("A Sesori notice wrote its kind as $kind"),
    };
  }
}

extension SesoriToolDetailResultMapper on SesoriToolDetail {
  /// The result [text] of a Sesori tool, with this detail on the line
  /// [MessagePartSesoriFrames.withoutSesoriFrames] reads back from the part.
  String appendedTo({required String text}) {
    final json = toJson();
    return switch (json.remove("kind")) {
      final String kind => withSesoriToolDetail(text: text, detail: (kind: kind, payload: json)),
      final kind => throw StateError("A Sesori tool detail wrote its kind as $kind"),
    };
  }
}

extension PluginMessagePartSystemContext on PluginMessagePart {
  /// This part without the bridge's notes, or `null` when the notes were
  /// all it held. Live parts carry no role, so history and the live path strip
  /// every text part by the same rule and the stored transcript matches the
  /// live event.
  PluginMessagePart? withoutSystemContext() {
    final part = this;
    if (part is! PluginMessagePartText) return part;
    final text = stripSystemContext(text: part.text);
    if (text == null) return null;
    return identical(text, part.text) ? part : part.copyWith(text: text);
  }
}

extension MessagePartSesoriFrames on MessagePart {
  /// This part as the user sees it. A Sesori notice shows as its summary only,
  /// with what the notice refers to: the page it settles, so the line can
  /// reopen it, or the side chat it merged, so the summary can show folded. A
  /// call to one of Sesori's own tools shows its result without the detail
  /// line, which becomes [MessagePartTool.sesoriDetail]. Text-based for the
  /// same reason as [PluginMessagePartSystemContext.withoutSystemContext].
  MessagePart withoutSesoriFrames() {
    final part = this;
    if (part case MessagePartText(:final text)) {
      final notice = parseSessionNotice(text: text);
      if (notice == null) return part;
      final reference = notice.reference;
      return part.copyWith(
        text: notice.summary,
        noticePageRequestId: reference is SessionNoticePage ? reference.requestId : null,
        mergedSideChatExchanges: reference is SessionNoticeSideChatMerge ? reference.exchangeCount : null,
      );
    }
    if (part case MessagePartTool(sesoriTool: _?, state: ToolStateFull(output: final output?) && final state)) {
      final parsed = parseSesoriToolDetail(output: output);
      if (parsed == null) return part;
      return part.copyWith(
        state: state.copyWith(output: parsed.text),
        sesoriDetail: _sesoriToolDetailOf(frame: parsed.detail),
      );
    }
    return part;
  }
}

/// The only place a Sesori tool's detail line becomes a [SesoriToolDetail]. A
/// kind this bridge does not know, or a payload that does not fit its kind,
/// shows as the tool call alone.
SesoriToolDetail _sesoriToolDetailOf({required SessionNoticeFrame frame}) {
  try {
    return SesoriToolDetail.fromJson({...frame.payload, "kind": frame.kind});
  } on Object catch (error, stackTrace) {
    Log.w("Showing a Sesori tool call of kind ${frame.kind} without its detail", error, stackTrace);
    return const SesoriToolDetail.unknown();
  }
}

extension PluginMessagePartsMapper on Iterable<PluginMessageWithParts> {
  List<MessageWithParts> toSharedMessageWithParts({required String sessionId}) {
    return map((message) => message.toSharedMessageWithParts(sessionId: sessionId)).toList(growable: false);
  }
}

extension PluginMessagePromptDefaultsMapper on List<PluginMessageWithParts> {
  SessionPromptDefaults? latestPromptDefaults() {
    for (var index = length - 1; index >= 0; index--) {
      final ({String? agent, String? modelID, String? providerID, String? variant})? selection =
          switch (this[index].info) {
            PluginMessageAssistant(
              sender: PluginMessageSender.agent,
              :final agent,
              :final modelID,
              :final providerID,
              :final variant,
            ) ||
            PluginMessageError(:final agent, :final modelID, :final providerID, :final variant) => (
              agent: agent,
              modelID: modelID,
              providerID: providerID,
              variant: variant,
            ),
            PluginMessageAssistant() || PluginMessageUser() => null,
          };
      if (selection == null) continue;
      final (:agent, :modelID, :providerID, :variant) = selection;
      if (modelID == null && providerID == null) continue;
      return SessionPromptDefaults(
        agent: agent,
        model: modelID == null || providerID == null
            ? null
            : AgentModel(providerID: providerID, modelID: modelID, variant: variant),
      );
    }
    return null;
  }
}
