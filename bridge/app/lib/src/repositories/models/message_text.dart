/// Who wrote a message.
enum MessageAuthor() {
  user,
  agent,
}

/// The words of a stored message.
typedef MessageText = ({String messageId, MessageAuthor author, String text});
