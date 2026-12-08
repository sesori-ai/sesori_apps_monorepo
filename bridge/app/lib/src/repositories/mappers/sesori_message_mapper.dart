import "package:sesori_shared/sesori_shared.dart" show SesoriAgentMessage;

import "../models/sesori_message.dart";

extension SesoriMessageMapper on SesoriMessage {
  /// The message as `GET /agents/:id/messages` lists it; times in UTC
  /// milliseconds.
  SesoriAgentMessage toAgentMessage() => SesoriAgentMessage(
    id: id,
    direction: direction,
    text: text,
    createdAt: createdAt.millisecondsSinceEpoch,
    sentAt: sentAt?.millisecondsSinceEpoch,
  );
}
