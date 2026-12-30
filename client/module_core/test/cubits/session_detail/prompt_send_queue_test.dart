import "dart:typed_data";

import "package:sesori_dart_core/src/cubits/session_detail/prompt_send_queue.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_attachment.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/foundation/models/composer/prompt_send_failure.dart";
import "package:sesori_dart_core/src/foundation/models/composer/queued_session_submission.dart";
import "package:test/test.dart";

const _first = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "first",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _second = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "second",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _same = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "same",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _other = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "other",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _a = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "a",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _b = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "b",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _c = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "c",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _existing = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "existing",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _retried = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "retried",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _msg1 = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "msg1",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
const _msg2 = QueuedSessionSubmission.text(
  missingAttachmentCount: 0,
  promptId: "prompt-1",
  attachments: [],
  text: "msg2",
  inputMode: ComposerInputMode.typed,
  agent: "coder",
  agentModel: null,
  fastMode: false,
);
QueuedSessionSubmission _imageSubmission({required String promptId, required List<int> byteLengths}) =>
    QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: promptId,
      text: "Review images",
      inputMode: ComposerInputMode.typed,
      attachments: [
        for (final byteLength in byteLengths)
          ComposerImageAttachment(
            mime: "image/png",
            bytes: Uint8List(byteLength),
            filename: null,
          ),
      ],
      agent: null,
      agentModel: null,
      fastMode: false,
    );

void main() {
  test("an unconfirmed message holds back later ones until it fails and is retried", () {
    const failure = PromptSendFailure.notFound(canRetry: true, accepted: false);
    const later = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-2",
      attachments: [],
      text: "second",
      inputMode: ComposerInputMode.typed,
      agent: null,
      agentModel: null,
      fastMode: false,
    );
    final queue = PromptSendQueue()
      ..enqueueUnconfirmed(submission: _first, wasSent: true, failure: failure)
      ..enqueue(later);
    expect(queue.items, [_first, later]);
    expect(queue.owedPromptIds, {"prompt-1", "prompt-2"});
    expect(queue.beginSend(), isNull);

    expect(queue.holdUnconfirmedHead(), isTrue);
    expect(queue.failed?.failure, failure);
    expect(queue.owedPromptIds, {"prompt-1", "prompt-2"});
    expect(queue.beginSend(), isNull);

    queue.retryFailedSend(resend: (failed) => failed.submission);
    expect(queue.beginSend(), _first);
  });

  group("PromptSendQueue", () {
    late PromptSendQueue queue;

    setUp(() => queue = PromptSendQueue());

    test("starts empty", () {
      expect(queue.isEmpty, isTrue);
      expect(queue.isNotEmpty, isFalse);
      expect(queue.items, isEmpty);
    });

    for (final accepted in [false, true]) {
      test(
        "bridge reconciliation retains ${accepted ? 'accepted' : 'in-flight'} images before removing local state",
        () {
          final submission = _imageSubmission(promptId: "image-prompt", byteLengths: [10, 20]);
          queue.enqueue(submission);
          queue.beginSend();
          if (accepted) queue.parkAccepted(epoch: 1, sentAt: DateTime(2026));

          queue.reconcileBridgeQueue(promptIds: {submission.promptId});

          final retained = queue.bridgePromptAttachments;
          expect(retained[submission.promptId], orderedEquals(submission.attachments));
          final retainedAttachments = retained[submission.promptId] ?? fail("no retained attachments");
          expect(_bytesOf(retainedAttachments.first), same(_bytesOf(submission.attachments.first)));
          expect(queue.items, isEmpty);
          expect(queue.awaitingBridge, isEmpty);
          if (!accepted) {
            expect(queue.isActiveSettledElsewhere, isTrue);
            expect(queue.failSend(mayHaveArrived: false), isFalse);
          }
          expect(retained.clear, throwsUnsupportedError);
          expect(retainedAttachments.clear, throwsUnsupportedError);
          queue.removeByPromptId(submission.promptId);
          expect(queue.bridgePromptAttachments, isEmpty);
          expect(retained, hasLength(1), reason: "previous state snapshots must stay immutable");
        },
      );
    }

    test("snapshot ownership retains staged images and prunes missing bridge rows", () {
      final submission = _imageSubmission(promptId: "image-prompt", byteLengths: [10]);
      queue.enqueue(submission);
      queue.reconcileBridgeQueue(promptIds: {submission.promptId, "another-surface"});
      expect(queue.items, isEmpty);
      expect(queue.bridgePromptAttachments.keys, [submission.promptId]);
      queue.reconcileBridgeQueue(promptIds: {submission.promptId});
      expect(queue.bridgePromptAttachments.keys, [submission.promptId]);
      queue.reconcileBridgeQueue(promptIds: {});
      expect(queue.bridgePromptAttachments, isEmpty);
    });

    test("bridge previews evict oldest entries at the aggregate byte budget", () {
      final promptIds = <String>{};
      const halfBudget = PromptSendQueue.maxBridgePreviewBytes ~/ 2;
      for (var i = 0; i < 3; i++) {
        final submission = _imageSubmission(promptId: "image-$i", byteLengths: [halfBudget - 1, 1]);
        queue.enqueue(submission);
        queue.beginSend();
        queue.parkAccepted(epoch: i, sentAt: DateTime(2026));
        promptIds.add(submission.promptId);
        queue.reconcileBridgeQueue(promptIds: promptIds);
        final retainedBytes = queue.bridgePromptAttachments.values
            .expand((attachments) => attachments)
            .fold(0, (total, attachment) => total + attachment.inlineByteCount);
        expect(retainedBytes, lessThanOrEqualTo(PromptSendQueue.maxBridgePreviewBytes));
        expect(queue.bridgePromptAttachments[submission.promptId], orderedEquals(submission.attachments));
      }
      expect(queue.bridgePromptAttachments.keys, ["image-1", "image-2"]);
      queue.reconcileBridgeQueue(promptIds: promptIds);
      expect(queue.bridgePromptAttachments.keys, ["image-1", "image-2"]);
      queue.clear(keepActive: false, keep: const {});
      expect(queue.bridgePromptAttachments, isEmpty);
    });

    test("a clear that keeps the active send lets it park or be abandoned, and drops the rest", () {
      const sending = QueuedSessionSubmission.text(
        missingAttachmentCount: 0,
        promptId: "sending",
        attachments: [],
        text: "sending",
        inputMode: ComposerInputMode.typed,
        agent: null,
        agentModel: null,
        fastMode: false,
      );
      queue
        ..enqueue(sending)
        ..enqueue(_second)
        ..beginSend()
        ..clear(keepActive: true, keep: const {});
      expect(queue.active, sending);
      expect(queue.items, isEmpty);
      expect(queue.abandonSend(), sending);
      expect(queue.active, isNull);
      expect(queue.items, isEmpty, reason: "abandoned, not requeued");

      queue
        ..enqueue(sending)
        ..beginSend()
        ..removeByPromptId("sending");
      expect(queue.abandonSend(), isNull, reason: "the bridge settled it while it was sending");
    });

    test("a preview exceeding the whole budget degrades without affecting bridge ownership", () {
      final submission = _imageSubmission(
        promptId: "oversized-preview",
        byteLengths: [PromptSendQueue.maxBridgePreviewBytes, 1],
      );
      queue.enqueue(submission);
      queue.reconcileBridgeQueue(promptIds: {submission.promptId});
      expect(queue.items, isEmpty);
      expect(queue.bridgePromptAttachments, isEmpty);
    });

    test("enqueue adds to the end", () {
      queue.enqueue(_first);
      queue.enqueue(_second);
      expect(queue.items.map((e) => e.displayText), ["first", "second"]);
      expect(queue.isEmpty, isFalse);
      expect(queue.isNotEmpty, isTrue);
    });

    test("cancel removes duplicate-valued messages by position, not value", () {
      queue.enqueue(_same);
      queue.enqueue(_same);
      queue.enqueue(_other);
      final removed = queue.cancel(0);
      expect(removed?.displayText, "same");
      // Only the first "same" is removed; the second remains.
      expect(queue.items.map((e) => e.displayText), ["same", "other"]);
    });

    test("beginSend moves the front submission into the active slot", () {
      queue.enqueue(_a);
      queue.enqueue(_b);
      expect(queue.beginSend()?.displayText, "a");
      expect(queue.active?.displayText, "a");
      expect(queue.items.map((e) => e.displayText), ["b"]);
      expect(queue.isSending, isTrue);
    });

    test("beginSend returns null when empty", () {
      expect(queue.beginSend(), isNull);
    });

    test("beginSend returns null while another submission is active", () {
      queue.enqueue(_a);
      queue.enqueue(_b);
      queue.beginSend();

      expect(queue.beginSend(), isNull);
      expect(queue.active?.displayText, "a");
      expect(queue.items.map((e) => e.displayText), ["b"]);
    });

    test("failSend restores the active submission at the front", () {
      queue.enqueue(_retried);
      queue.enqueue(_existing);
      queue.beginSend();

      queue.failSend(mayHaveArrived: false);

      expect(queue.active, isNull);
      expect(queue.items.map((e) => e.displayText), ["retried", "existing"]);
    });

    test("holdFailedSend keeps the failed head apart and later submissions wait behind it", () {
      queue.enqueue(_retried);
      queue.enqueue(_existing);
      queue.beginSend();

      expect(queue.holdFailedSend(failure: const PromptSendFailure.rejected(reason: null)), isTrue);

      expect(queue.active, isNull);
      expect(queue.failed?.submission.displayText, "retried");
      expect(queue.items.map((e) => e.displayText), ["existing"]);
      expect(queue.beginSend(), isNull);
    });

    test("retryFailedSend resends the same submission first, under the same prompt id", () {
      queue.enqueue(_retried);
      queue.enqueue(_existing);
      final first = queue.beginSend();
      queue.holdFailedSend(failure: const PromptSendFailure.rejected(reason: null));

      queue.retryFailedSend(resend: (failed) => failed.submission);

      expect(queue.failed, isNull);
      final resent = queue.beginSend();
      expect(resent, same(first));
      expect(resent?.promptId, first?.promptId);
      queue.parkAccepted(epoch: 1, sentAt: DateTime(2026));
      expect(queue.beginSend()?.displayText, "existing");
    });

    test("removeFailedSend and bridge settlement release the queue", () {
      queue.enqueue(_retried);
      queue.enqueue(_existing);
      queue.beginSend();
      queue.holdFailedSend(failure: const PromptSendFailure.rejected(reason: null));

      expect(queue.removeFailedSend()?.displayText, "retried");
      expect(queue.failed, isNull);

      queue.beginSend();
      queue.holdFailedSend(failure: const PromptSendFailure.rejected(reason: null));
      queue.removeByPromptId(_existing.promptId);
      expect(queue.failed, isNull);
    });

    test("replacePending preserves FIFO while updating selections", () {
      queue.enqueue(_a);
      queue.enqueue(_b);

      queue.replacePending(
        update: (submission) =>
            submission.withSelection(agent: "agent", agentModel: submission.agentModel, fastMode: false),
      );

      expect(queue.items.map((item) => item.displayText), ["a", "b"]);
      expect(queue.items.map((item) => item.agent), everyElement("agent"));
    });

    test("cancel removes by index and returns the message", () {
      queue.enqueue(_a);
      queue.enqueue(_b);
      queue.enqueue(_c);
      expect(queue.cancel(1)?.displayText, "b");
      expect(queue.items.map((e) => e.displayText), ["a", "c"]);
    });

    test("cancel returns null for negative index", () {
      queue.enqueue(_a);
      expect(queue.cancel(-1), isNull);
      expect(queue.items.map((e) => e.displayText), ["a"]);
    });

    test("cancel returns null for out-of-bounds index", () {
      queue.enqueue(_a);
      expect(queue.cancel(5), isNull);
      expect(queue.items.map((e) => e.displayText), ["a"]);
    });

    test("cancel returns null when empty", () {
      expect(queue.cancel(0), isNull);
    });

    test("items returns an unmodifiable copy", () {
      queue.enqueue(_a);
      final items = queue.items;
      expect(() => items.add(_b), throwsUnsupportedError);
    });

    test("cancelling a pending item does not include the active submission in its index", () {
      queue.enqueue(_a);
      queue.enqueue(_b);
      queue.enqueue(_c);
      queue.beginSend();

      expect(queue.cancel(0)?.displayText, "b");
      expect(queue.active?.displayText, "a");
      expect(queue.items.map((e) => e.displayText), ["c"]);
    });

    test("full cycle: enqueue, begin, fail, begin, park", () {
      queue.enqueue(_msg1);
      queue.enqueue(_msg2);

      final sent = queue.beginSend();
      expect(sent?.displayText, "msg1");

      queue.failSend(mayHaveArrived: false);
      expect(queue.items.map((e) => e.displayText), ["msg1", "msg2"]);

      expect(queue.beginSend()?.displayText, "msg1");
      queue.parkAccepted(epoch: 1, sentAt: DateTime(2026));
      expect(queue.items.map((e) => e.displayText), ["msg2"]);
      expect(queue.active, isNull);
    });
  });
}

Uint8List _bytesOf(ComposerAttachment attachment) => switch (attachment) {
  ComposerImageAttachment(:final bytes) || ComposerFileAttachment(:final bytes) => bytes,
  ComposerHostFileAttachment() => fail("a file the bridge holds has no bytes"),
};
