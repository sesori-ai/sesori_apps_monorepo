import "dart:collection";

import "../../foundation/identity/prompt_id.dart";
import "../../foundation/models/composer/composer_attachment.dart";
import "../../foundation/models/composer/prompt_send_failure.dart";
import "../../foundation/models/composer/queued_session_submission.dart";
import "local_send_phase.dart";

/// Manages a queue of queued submissions waiting to be sent.
///
/// This is a thin data structure — it owns the list of pending submissions and
/// provides methods to enqueue, dequeue, requeue, and cancel items. The send
/// logic and condition checks (connection alive) remain in the
/// cubit that owns this queue.
class PromptSendQueue() {
  final Queue<QueuedSessionSubmission> _items = Queue<QueuedSessionSubmission>();
  QueuedSessionSubmission? _active;

  /// The head submission whose send really failed. It stays out of the
  /// pending list so later submissions wait behind it until the user retries
  /// or removes it.
  LocalSendFailed? _failed;

  /// Pending submissions from before the app closed that may have been sent or
  /// need the user, by prompt id, each with the failure to hold it with once
  /// [holdUnconfirmedHead] finds it at the head. They hold back later ones.
  final Map<String, PromptSendFailure> _unconfirmed = {};

  /// Waiting submissions that were sent and got no answer, by prompt id, so the
  /// computer may hold them.
  final Set<String> _unanswered = {};

  /// Retained bridge previews may hold at most one maximum-size submission
  /// across the whole session. Older previews fall back to attachment counts.
  static const maxBridgePreviewBytes = maxComposerPromptAttachmentBytes;
  final Map<String, List<ComposerAttachment>> _bridgePromptAttachments = {};

  Map<String, List<ComposerAttachment>> get bridgePromptAttachments => Map.unmodifiable(_bridgePromptAttachments);

  /// Transfers local previews before bridge ownership removes staged copies.
  /// This runs at reconciliation, independent of which states a UI renders.
  /// One of [keepWhenListed] is only parked, unseen while it is listed.
  void reconcileBridgeQueue({required Set<String> promptIds}) {
    _bridgePromptAttachments.removeWhere((promptId, _) => !promptIds.contains(promptId));
    var retainedBytes = _bridgePromptAttachments.values.fold(
      0,
      (total, items) => total + _attachmentBytes(attachments: items),
    );
    for (final submission in _submissions) {
      final attachments = submission.attachments;
      if (!promptIds.contains(submission.promptId) ||
          attachments.isEmpty ||
          _bridgePromptAttachments.containsKey(submission.promptId)) {
        continue;
      }
      final bytes = _attachmentBytes(attachments: attachments);
      if (bytes <= maxBridgePreviewBytes) {
        while (retainedBytes + bytes > maxBridgePreviewBytes) {
          final oldest = _bridgePromptAttachments.entries.first;
          retainedBytes -= _attachmentBytes(attachments: oldest.value);
          _bridgePromptAttachments.remove(oldest.key);
        }
        _bridgePromptAttachments[submission.promptId] = List.unmodifiable(attachments);
        retainedBytes += bytes;
      }
    }
    for (final promptId in promptIds) {
      if (_keptWhenListed[promptId] case final sentAt?) {
        // Epoch 0: any list without it takes it back.
        parkArrived(promptIds: {promptId}, epoch: 0, sentAt: sentAt);
      } else {
        _removeStagedByPromptId(promptId: promptId);
      }
    }
  }

  /// When each submission was sent whose removal the bridge left unclear.
  final Map<String, DateTime> _keptWhenListed = {};

  /// Keeps [promptId] also while the bridge lists it, as that list can be from
  /// before a removal it still carries out.
  void keepWhenListed({required String promptId, required DateTime sentAt}) => _keptWhenListed[promptId] = sentAt;

  static int _attachmentBytes({required List<ComposerAttachment> attachments}) =>
      attachments.fold(0, (total, attachment) => total + attachment.inlineByteCount);

  /// Unmodifiable snapshot of the current queue contents.
  List<QueuedSessionSubmission> get items => List.unmodifiable(_items.toList());

  /// The submission currently awaiting bridge acceptance.
  QueuedSessionSubmission? get active => _active;

  bool get isSending => _active != null;

  /// The failed head submission, shown with Retry until the user acts on it.
  LocalSendFailed? get failed => _failed;

  /// Whether the queue has no pending messages.
  bool get isEmpty => _items.isEmpty;

  /// Whether the queue has pending messages.
  bool get isNotEmpty => _items.isNotEmpty;

  /// Add a submission to the end of the queue.
  void enqueue(QueuedSessionSubmission submission) => _items.addLast(submission);

  /// Adds a submission from before the app closed that must not send by
  /// itself; see [holdUnconfirmedHead]. [wasSent] when it left the app.
  void enqueueUnconfirmed({
    required QueuedSessionSubmission submission,
    required PromptSendFailure failure,
    required bool wasSent,
  }) {
    _unconfirmed[submission.promptId] = failure;
    if (wasSent) _unanswered.add(submission.promptId);
    _items.addLast(submission);
  }

  /// Takes back submissions the bridge accepted and may have lost, ahead of the
  /// ones queued after them and behind those it dropped before. One with a failure must not
  /// send by itself; see [holdUnconfirmedHead]. So does a failed one that was
  /// not accepted: it was sent after them, and keeps its failure until it is at
  /// the head again.
  void takeBack(List<({QueuedSessionSubmission submission, PromptSendFailure? failure})> taken) {
    if (taken.isEmpty) return;
    final droppedBefore = takenBackPromptIds;
    switch (_failed) {
      case null || LocalSendFailed(failure: NotFoundPromptSend(accepted: true)):
        break;
      case LocalSendFailed(:final submission, :final failure):
        _failed = null;
        _unconfirmed[submission.promptId] = failure;
        _items.addFirst(submission);
    }
    final later = _items.skipWhile((item) => droppedBefore.contains(item.promptId)).toList();
    _items.removeWhere(later.contains);
    for (final (:submission, :failure) in taken) {
      if (failure != null) _unconfirmed[submission.promptId] = failure;
      _items.addLast(submission);
    }
    _items.addAll(later);
  }

  /// Keeps a waiting submission from sending by itself, as an earlier opening
  /// of this chat sent it already.
  void markUnconfirmed({required String promptId, required PromptSendFailure failure}) {
    _unconfirmed[promptId] = failure;
    _unanswered.add(promptId);
  }

  /// Whether [promptId] waits for [holdUnconfirmedHead].
  bool isUnconfirmed({required String promptId}) => _unconfirmed.containsKey(promptId);

  /// The waiting submissions the bridge accepted, whose harness may still hand
  /// them back to it.
  Set<String> get takenBackPromptIds => {
    for (final item in _items)
      if (_unconfirmed[item.promptId] case NotFoundPromptSend(accepted: true)) item.promptId,
  };

  /// The waiting submissions the computer may hold, which offer neither Cancel
  /// nor Edit: both would only drop the app's copy of a message that may still
  /// run.
  Set<String> get lockedPromptIds => {
    ...takenBackPromptIds,
    for (final item in _items)
      if (_unanswered.contains(item.promptId)) item.promptId,
  };

  /// Offers Cancel and Edit again on a waiting submission the computer turned
  /// out not to hold. Returns whether it was locked.
  bool unlock({required String promptId}) => _unanswered.remove(promptId);

  /// The submissions the message [promptId] is, also after another device sent
  /// it again; see [isSameOrResent].
  List<QueuedSessionSubmission> sentAs({required String promptId}) => [
    for (final submission in _submissions)
      if (isSameOrResent(seen: promptId, promptId: submission.promptId)) submission,
  ];

  /// Parks those of [promptIds] that wait or failed as accepted, once the chat
  /// has their message but not yet its content: the harness has them, so they
  /// offer no Retry and hold back nothing.
  void parkArrived({required Set<String> promptIds, required int epoch, required DateTime sentAt}) {
    final arrived = [
      for (final submission in [?_failed?.submission, ..._items])
        if (promptIds.contains(submission.promptId)) submission,
    ];
    if (promptIds.contains(_failed?.submission.promptId)) _failed = null;
    _items.removeWhere(arrived.contains);
    for (final submission in arrived) {
      _unconfirmed.remove(submission.promptId);
      adoptAccepted(submission: submission, since: null, sentAt: sentAt, epoch: epoch);
    }
  }

  Iterable<QueuedSessionSubmission> get _submissions => [
    for (final entry in _awaitingBridge) entry.submission,
    if (!isActiveSettledElsewhere) ?_active,
    ?_failed?.submission,
    ..._items,
  ];

  /// Moves a head added by [enqueueUnconfirmed] into the failed slot, once the
  /// chat and the bridge queue turned out not to have it. Returns whether it
  /// did.
  bool holdUnconfirmedHead() {
    final head = _items.firstOrNull;
    if (_active != null || _failed != null || head == null) return false;
    final failure = _unconfirmed.remove(head.promptId);
    if (failure == null) return false;
    _unanswered.remove(head.promptId);
    _failed = LocalSendFailed(submission: _items.removeFirst(), failure: failure);
    return true;
  }

  /// The files of the submissions the bridge didn't accept yet. Host files the
  /// bridge already holds are left out: a restart doesn't lose them.
  int get unsentFileCount =>
      [
        if (!isActiveSettledElsewhere) ?_active,
        ?_failed?.submission,
        ..._items,
      ].fold(
        0,
        (total, submission) =>
            total + submission.attachments.where((attachment) => attachment is! ComposerHostFileAttachment).length,
      );

  /// The submissions nothing else shows yet: accepted and not listed, sending
  /// and not settled meanwhile, failed or pending.
  Set<String> get owedPromptIds => {for (final submission in _submissions) submission.promptId};

  /// Moves the first pending submission into the active slot.
  QueuedSessionSubmission? beginSend() {
    if (_active != null || _failed != null || _items.isEmpty) {
      return null;
    }
    if (isUnconfirmed(promptId: _items.first.promptId)) return null;
    _unanswered.remove(_items.first.promptId);
    return _active = _items.removeFirst();
  }

  /// Parks the accepted in-flight submission until [reconcileBridgeQueue]
  /// transfers it to the bridge-owned view, or [removeByPromptId] settles its
  /// delivered message or explicit terminal outcome. Rendering from here
  /// covers the gap when the acceptance response outruns the
  /// `session.queued-prompts` event, so the bubble never blanks between
  /// "sending" and "queued". A submission the bridge already settled is
  /// consumed instead of parked.
  ///
  /// [epoch] is the caller's monotonic park counter; a snapshot whose fetch
  /// began after this park is authoritative for the prompt and may settle it
  /// via [takeBackAbsent].
  ///
  /// [sentAt] is about when it was sent, for [awaitingSentAt].
  /// Returns whether it was parked.
  bool parkAccepted({required int epoch, required DateTime sentAt}) {
    final active = _active;
    _active = null;
    if (active == null || _settledElsewhere.remove(active.promptId)) return false;
    _awaitingBridge.add((submission: active, since: null, sentAt: sentAt, epoch: epoch));
    return true;
  }

  /// Parks a submission another owner sent and the bridge accepted, exactly as
  /// [parkAccepted] parks one this queue sent. That owner hands over only
  /// submissions not yet settled, so there is no mark to consume here.
  /// [since] is when a launch follow-up was sent, or null for a send from
  /// this screen, such as an edit's, as [parkAccepted] parks one.
  void adoptAccepted({
    required QueuedSessionSubmission submission,
    required DateTime? since,
    required DateTime sentAt,
    required int epoch,
  }) {
    _awaitingBridge.add((submission: submission, since: since, sentAt: sentAt, epoch: epoch));
  }

  /// The accepted submissions of [awaitingBridge], each with about when it was
  /// sent.
  List<({QueuedSessionSubmission submission, DateTime sentAt})> get awaitingSentAt => [
    for (final entry in _awaitingBridge) (submission: entry.submission, sentAt: entry.sentAt),
  ];

  /// Accepted submissions whose bridge-side representation has not arrived
  /// yet, oldest first.
  List<AwaitingBridgeSubmission> get awaitingBridge => List.unmodifiable([
    for (final entry in _awaitingBridge) (submission: entry.submission, since: entry.since),
  ]);

  /// Takes back parked submissions an authoritative snapshot does not have:
  /// parked at or before [parkedAtOrBeforeEpoch] (so the snapshot's fetch could
  /// see them) yet absent from [ownedPromptIds]. Later parks stay — the fetch
  /// predates them and proves nothing. Returns whether there were any.
  bool takeBackAbsent({required Set<String> ownedPromptIds, required int parkedAtOrBeforeEpoch}) {
    final absent = [
      for (final entry in _awaitingBridge)
        if (entry.epoch <= parkedAtOrBeforeEpoch && !ownedPromptIds.contains(entry.submission.promptId)) entry,
    ];
    _awaitingBridge.removeWhere(absent.contains);
    takeBack([
      for (final entry in absent)
        (
          submission: entry.submission,
          failure: PromptSendFailure.notFound(
            canRetry: entry.submission.missingAttachmentCount == 0,
            accepted: true,
          ),
        ),
    ]);
    return absent.isNotEmpty;
  }

  final List<({QueuedSessionSubmission submission, DateTime? since, DateTime sentAt, int epoch})> _awaitingBridge = [];

  /// Restores the active submission at the head after a failed send.
  ///
  /// Returns whether it was requeued. A submission the bridge settled while
  /// its send was in flight (accepted, dispatched, or cancelled there) is
  /// discarded instead — its transport failure proves nothing, and a retry
  /// would resurrect a prompt the bridge no longer queues. [mayHaveArrived]
  /// when it left the app and nothing says that the bridge did not take it.
  bool failSend({required bool mayHaveArrived}) {
    final active = _active;
    if (active == null) return false;
    _active = null;
    if (_settledElsewhere.remove(active.promptId)) return false;
    _items.addFirst(active);
    if (mayHaveArrived) _unanswered.add(active.promptId);
    return true;
  }

  /// Holds the active submission in the failed slot after a real send failure.
  ///
  /// Returns whether it was held. Like [failSend], a submission the bridge
  /// already settled is discarded instead.
  bool holdFailedSend({required PromptSendFailure failure}) {
    final active = _active;
    if (active == null) return false;
    _active = null;
    if (_settledElsewhere.remove(active.promptId)) return false;
    _failed = LocalSendFailed(submission: active, failure: failure);
    return true;
  }

  /// Moves the pending head [promptId], requeued by [failSend], into the
  /// failed slot, for a rejection found to need the user once the send is
  /// over. False when it is no longer the head, such as after its removal.
  bool holdPendingHead({required String promptId, required PromptSendFailure failure}) {
    if (_failed != null || _items.firstOrNull?.promptId != promptId) return false;
    _failed = LocalSendFailed(submission: _items.removeFirst(), failure: failure);
    return true;
  }

  /// Puts the failed submission back at the head. [resend] picks what goes
  /// back: the held submission or it with other options, under the same prompt
  /// id, so the bridge's dedup can never run it twice. Only one the bridge
  /// accepted and lost goes under another; see [resentPromptId].
  void retryFailedSend({required QueuedSessionSubmission Function(LocalSendFailed failed) resend}) {
    final failed = _failed;
    if (failed == null) return;
    _failed = null;
    if (!failed.failure.provesNotRun) _unanswered.add(failed.submission.promptId);
    _items.addFirst(resend(failed));
  }

  /// Drops the failed submission (user removal) and returns it.
  QueuedSessionSubmission? removeFailedSend() {
    final failed = _failed;
    _failed = null;
    return failed?.submission;
  }

  /// Rewrites pending submissions in place while preserving FIFO order.
  void replacePending({required QueuedSessionSubmission Function(QueuedSessionSubmission submission) update}) {
    final replacements = _items.map(update).toList(growable: false);
    _items
      ..clear()
      ..addAll(replacements);
  }

  /// Remove a submission by index (user cancellation).
  /// Returns the removed submission, or `null` if the index is invalid.
  QueuedSessionSubmission? cancel(int index) {
    if (index < 0 || index >= _items.length) return null;
    final item = _items.elementAt(index);
    var i = 0;
    _items.removeWhere((_) => i++ == index);
    return item;
  }

  /// Prompt ids the bridge settled while their send was still in flight; the
  /// active slot's own settle consumes the mark (discarding on failure).
  final Set<String> _settledElsewhere = {};

  /// Whether the in-flight submission was already settled by the bridge and
  /// therefore renders nowhere.
  bool get isActiveSettledElsewhere {
    final active = _active;
    return active != null && _settledElsewhere.contains(active.promptId);
  }

  /// Drops staged copies and retained previews of terminally settled [promptId],
  /// also the one it was sent again for; see [isSameOrResent]. A local retry
  /// would only duplicate or resurrect it. The active slot keeps settling
  /// through complete/fail so the drain loop stays single-flight; it is marked
  /// so rendering hides it and a late transport failure discards it.
  void removeByPromptId(String promptId) {
    _bridgePromptAttachments.remove(promptId);
    _removeStagedByPromptId(promptId: promptId);
  }

  void _removeStagedByPromptId({required String promptId}) {
    bool settles(QueuedSessionSubmission submission) => isSameOrResent(seen: promptId, promptId: submission.promptId);
    _items.removeWhere(settles);
    _awaitingBridge.removeWhere((entry) => settles(entry.submission));
    if (_failed case LocalSendFailed(:final submission) when settles(submission)) _failed = null;
    if (_active case final active? when settles(active)) _settledElsewhere.add(active.promptId);
  }

  /// Drops the active submission after its send failed, for a caller that
  /// takes it elsewhere instead of retrying it. Returns it, or null when the
  /// bridge settled it while its send was in flight.
  QueuedSessionSubmission? abandonSend() {
    final active = _active;
    _active = null;
    if (active == null || _settledElsewhere.remove(active.promptId)) return null;
    return active;
  }

  /// Drops everything staged locally (the user stopped the session). With
  /// [keepActive], the submission still sending stays, so its send settles
  /// through [parkAccepted] or [abandonSend] as usual. The
  /// pending and failed ones among [keep] stay as well.
  void clear({required bool keepActive, required Set<String> keep}) {
    _items.removeWhere((item) => !keep.contains(item.promptId));
    _awaitingBridge.clear();
    if (!keepActive) _active = null;
    if (!keep.contains(_failed?.submission.promptId)) _failed = null;
    _settledElsewhere.clear();
    _bridgePromptAttachments.clear();
  }
}
