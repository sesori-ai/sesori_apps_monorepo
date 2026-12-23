import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Log, PluginPromptHold, PluginSesoriPromptReach;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/waiting_prompt.dart";
import "../repositories/session_repository.dart";
import "../repositories/waiting_prompt_repository.dart";
import "chat_history_service.dart";

/// A session's whole queue after a prompt [WaitingPromptService] lists changed.
typedef KeptPromptChange = ({String sessionId, List<QueuedSessionPrompt> prompts});

/// A kept prompt as clients list it.
class _KeptPrompt({
  required final String sessionId,
  required final QueuedSessionPrompt display,

  /// How the bridge itself lists it, or null while its harness does.
  required var QueuedPromptDispatchState? listedAs,
}) {
  /// Its agent read it. Kept until the harness stops listing it too, since one just written may still be lost.
  bool read = false;

  /// Whether a client's Stop, which puts it back into that client's composer
  /// when dropped, came after it.
  bool stoppedByClient = false;

  /// Whether it waits here until the user sends it again or removes it.
  bool get waitsForUser => listedAs?.waitsForUser ?? false;
}

class _PromptHold({
  required final WaitingPromptService _service,
  required final _KeptPrompt _prompt,
}) implements PluginPromptHold {
  @override
  Future<bool> handOver() => _service._handOver(prompt: _prompt);

  @override
  Future<void> takeBack() => _service._setState(prompt: _prompt, state: WaitingPromptState.unsent);
}

/// Keeps every user prompt the bridge accepted until its harness has it, so a
/// bridge stop neither loses one nor sends one twice.
///
/// A prompt is stored before its harness is called. It goes when the chat
/// shows it, when its harness read it and stopped listing it, or when the user
/// cancels it, stops the turn, or archives or deletes the session. After the
/// bridge stopped or was killed, only a prompt its harness never got is sent
/// again by itself, in order. One that was handed over may have been taken: it
/// stays listed as [QueuedPromptDispatchState.maybeSent] until the harness's own
/// history proves it has it, or the user sends it again or removes it.
class WaitingPromptService({
  required final WaitingPromptRepository _repository,
  required final SessionRepository _sessions,
  required final ChatHistoryService _chatHistory,
}) {
  /// By session, in the order the bridge accepted them. Without the requests,
  /// whose attachments can be large.
  final Map<String, List<_KeptPrompt>> _kept = {};

  /// One lane, so a prompt's writes land in the order they happened.
  final ParallelLock _writes = ParallelLock(maxParallelOperations: 1);
  final StreamController<KeptPromptChange> _queueChanges = StreamController.broadcast(sync: true);
  bool _shuttingDown = false;

  Stream<KeptPromptChange> get queueChanges => _queueChanges.stream;

  /// Reads what an earlier bridge left. Returns what is safe to send again, oldest first.
  Future<List<WaitingPrompt>> start() async {
    final unsent = <WaitingPrompt>[];
    for (final prompt in await _repository.getAll()) {
      final WaitingPrompt(:sessionId, :promptId) = prompt;
      final QueuedPromptDispatchState listedAs;
      switch (prompt.state) {
        case WaitingPromptState.unsent:
          listedAs = QueuedPromptDispatchState.queued;
          unsent.add(prompt);
        case WaitingPromptState.handedOver
            when await _chatHistory.hasUserPrompt(sessionId: sessionId, promptId: promptId):
          unawaited(_remove(sessionId: sessionId, promptId: promptId));
          continue;
        case WaitingPromptState.handedOver:
          listedAs = QueuedPromptDispatchState.maybeSent;
        case WaitingPromptState.notSent:
          listedAs = QueuedPromptDispatchState.notSent;
      }
      _keep(prompt: prompt, listedAs: listedAs);
      _syncListing(sessionId: sessionId);
    }
    return unsent;
  }

  /// The sessions with a prompt that waits for the user, which
  /// [removeRecorded] may settle.
  List<String> get sessionIdsWaitingForUser => [
    for (final MapEntry(key: sessionId, value: prompts) in _kept.entries)
      if (prompts.any((prompt) => prompt.waitsForUser)) sessionId,
  ];

  /// Lets go of [sessionId]'s prompts that wait for the user although its
  /// harness's history holds them, which the chat shows from here on. Only the id
  /// the message was sent with counts, never its text. When the history can't
  /// be read or doesn't have one, that prompt stays as it is.
  Future<void> removeRecorded({required String sessionId}) async {
    try {
      final messageIds = {
        for (final prompt in [...?_kept[sessionId]])
          if (prompt.waitsForUser)
            prompt.display.id: ?await _sessions.historyMessageId(sessionId: sessionId, promptId: prompt.display.id),
      };
      if (messageIds.isEmpty) return;
      await _chatHistory.reimport(sessionId: sessionId);
      for (final MapEntry(key: promptId, value: messageId) in messageIds.entries) {
        if (!await _chatHistory.hasUserMessage(sessionId: sessionId, messageId: messageId)) continue;
        Log.i("Prompt $promptId of session $sessionId is in its harness's history, so it was sent");
        await _remove(sessionId: sessionId, promptId: promptId);
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not check which prompts of session $sessionId were sent", error, stackTrace);
    }
  }

  bool holds({required String sessionId, required String promptId}) =>
      _find(sessionId: sessionId, promptId: promptId) != null;

  /// Stores the prompt [request] before its harness is called.
  Future<void> add({required String promptId, required SendPromptRequest request}) async {
    final prompt = WaitingPrompt(
      promptId: promptId,
      createdAt: clock.now().millisecondsSinceEpoch,
      state: WaitingPromptState.unsent,
      request: request,
    );
    await _writes.use(operation: () => _repository.add(prompt: prompt));
    _keep(prompt: prompt, listedAs: null);
  }

  /// For the plugin that gets the prompt, or null when it is not kept here.
  PluginPromptHold? holdOf({required String sessionId, required String promptId}) =>
      switch (_find(sessionId: sessionId, promptId: promptId)) {
        final prompt? => _PromptHold(service: this, prompt: prompt),
        null => null,
      };

  /// Whether the harness may get [prompt] now. It is uncertain from here on, so
  /// a bridge that ends meanwhile never sends it twice. Refused while the
  /// bridge stops, so the next one sends it.
  Future<bool> _handOver({required _KeptPrompt prompt}) async {
    final _KeptPrompt(:sessionId, display: QueuedSessionPrompt(id: promptId)) = prompt;
    if (_shuttingDown || !identical(_find(sessionId: sessionId, promptId: promptId), prompt)) return false;
    try {
      await _writes.use(
        operation: () => _repository.setState(
          sessionId: sessionId,
          promptId: promptId,
          state: WaitingPromptState.handedOver,
        ),
      );
      return true;
    } on Object catch (error, stackTrace) {
      Log.w("Not sending prompt $promptId of session $sessionId: could not mark it", error, stackTrace);
      return false;
    }
  }

  /// Whether an unsent prompt may go out by itself now. It may not when it is
  /// gone, the bridge is stopping, or an earlier one of its session waits for
  /// the user: to keep the order, it then does too.
  bool takeUnsent({required String sessionId, required String promptId}) {
    final prompt = _find(sessionId: sessionId, promptId: promptId);
    if (prompt == null || _shuttingDown) return false;
    final isBlocked = [
      ...?_kept[sessionId],
    ].takeWhile((earlier) => !identical(earlier, prompt)).any((earlier) => earlier.waitsForUser);
    if (isBlocked) _markNotSent(prompt: prompt);
    return !isBlocked;
  }

  /// The prompt the user asks to send again, or null when it is not one that
  /// waits for that. The user decided it goes out, so from here on it is
  /// unsent, whatever became of it before.
  Future<WaitingPrompt?> takeWaitingForUser({required String sessionId, required String promptId}) async {
    final prompt = _find(sessionId: sessionId, promptId: promptId);
    if (prompt == null || !prompt.waitsForUser) return null;
    if (_shuttingDown) throw StateError("Not sending prompt $promptId again while the bridge stops");
    return await _writes.use(
      operation: () async {
        const state = WaitingPromptState.unsent;
        await _repository.setState(sessionId: sessionId, promptId: promptId, state: state);
        return await _repository.get(sessionId: sessionId, promptId: promptId);
      },
    );
  }

  /// Its harness refused the prompt: a first send stays with the client, one
  /// sent again stays here, as it is when the refusal came with a bridge stop.
  void refused({required String sessionId, required String promptId}) {
    final prompt = _find(sessionId: sessionId, promptId: promptId);
    if (prompt == null) return;
    if (prompt.listedAs == null) return unawaited(_remove(sessionId: sessionId, promptId: promptId));
    if (!_shuttingDown) _markNotSent(prompt: prompt);
  }

  /// Its harness can't be used after a wait that its client may not have
  /// stayed for, so it stays here until the user sends it again. While the
  /// bridge stops it remains unsent, so the next one sends it.
  void keepAfterWait({required String sessionId, required String promptId}) {
    final prompt = _find(sessionId: sessionId, promptId: promptId);
    if (prompt != null && !_shuttingDown) _markNotSent(prompt: prompt);
  }

  /// Its harness accepted the prompt. No [reachesAgent] means it keeps it itself.
  void follow({
    required String sessionId,
    required String promptId,
    required Future<PluginSesoriPromptReach>? reachesAgent,
  }) {
    final prompt = _find(sessionId: sessionId, promptId: promptId);
    if (prompt == null) return;
    if (reachesAgent == null) return unawaited(_remove(sessionId: sessionId, promptId: promptId));
    _list(prompt: prompt, as: null);
    unawaited(reachesAgent.then((reach) => _settle(prompt: prompt, reach: reach)));
  }

  void _settle({required _KeptPrompt prompt, required PluginSesoriPromptReach reach}) {
    final _KeptPrompt(:sessionId, display: QueuedSessionPrompt(id: promptId)) = prompt;
    if (!identical(_find(sessionId: sessionId, promptId: promptId), prompt)) return;
    switch (reach) {
      // An interrupted harness can say so for one it still held, which its
      // exit then loses: only the chat showing it proves it during a stop.
      case PluginSesoriPromptReach.read when _shuttingDown:
        return;
      case PluginSesoriPromptReach.read:
        prompt.read = true;
        unawaited(removeRead(sessionId: sessionId));
      // Its row says so already.
      case PluginSesoriPromptReach.uncertain when _shuttingDown:
        return;
      case PluginSesoriPromptReach.dropped || PluginSesoriPromptReach.failed when _shuttingDown:
        unawaited(_setState(prompt: prompt, state: WaitingPromptState.unsent));
        _list(prompt: prompt, as: QueuedPromptDispatchState.queued);
      case PluginSesoriPromptReach.dropped || PluginSesoriPromptReach.uncertain when prompt.stoppedByClient:
        unawaited(_remove(sessionId: sessionId, promptId: promptId));
      case PluginSesoriPromptReach.dropped || PluginSesoriPromptReach.failed:
        _markNotSent(prompt: prompt);
      case PluginSesoriPromptReach.uncertain:
        _list(prompt: prompt, as: QueuedPromptDispatchState.maybeSent);
    }
  }

  /// The chat shows [message], so its harness has the prompt it came from.
  void observeMessage({required Message message}) {
    if (message case MessageUser(:final sessionID, :final promptId?)) {
      unawaited(_remove(sessionId: sessionID, promptId: promptId));
    }
  }

  /// Lets go of the prompts [sessionId]'s harness read and no longer lists.
  Future<void> removeRead({required String sessionId}) async {
    if (_shuttingDown || !(_kept[sessionId]?.any((prompt) => prompt.read) ?? false)) return;
    try {
      final listed = {for (final prompt in await _sessions.getQueuedPrompts(sessionId: sessionId)) prompt.id};
      if (_shuttingDown) return;
      for (final prompt in [...?_kept[sessionId]]) {
        if (prompt.read && !listed.contains(prompt.display.id)) {
          unawaited(_remove(sessionId: sessionId, promptId: prompt.display.id));
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not check the read prompts of session $sessionId", error, stackTrace);
    }
  }

  /// The user cancelled the prompt, and its harness [removedByHarness] or did
  /// not. Returns whether it won't be sent: a harness may already run one that
  /// only it still lists.
  Future<bool> cancel({required String sessionId, required String promptId, required bool removedByHarness}) async {
    final isListedHere = _find(sessionId: sessionId, promptId: promptId)?.listedAs != null;
    if (!removedByHarness && !isListedHere) return false;
    await _remove(sessionId: sessionId, promptId: promptId);
    return true;
  }

  void beginClientStop({required String sessionId}) {
    for (final prompt in [...?_kept[sessionId]]) {
      prompt.stoppedByClient = true;
    }
  }

  /// Ends what [beginClientStop] began. A [performed] Stop gave the prompts
  /// listed here back to its client; an unperformed one left all of them.
  void endClientStop({required String sessionId, required bool performed}) {
    for (final prompt in [...?_kept[sessionId]]) {
      if (!performed) {
        prompt.stoppedByClient = false;
      } else if (prompt.listedAs != null) {
        unawaited(_remove(sessionId: sessionId, promptId: prompt.display.id));
      }
    }
  }

  /// Runs before the shutdown interrupts, so the next bridge sends what they drop.
  void beginShutdown() => _shuttingDown = true;

  Future<void> dispose() async {
    await _writes.idle;
    await _queueChanges.close();
  }

  _KeptPrompt? _find({required String sessionId, required String promptId}) =>
      _kept[sessionId]?.where((prompt) => prompt.display.id == promptId).firstOrNull;

  void _keep({required WaitingPrompt prompt, required QueuedPromptDispatchState? listedAs}) {
    final SendPromptRequest(:sessionId, :parts, :command, :commandSource) = prompt.request;
    final text = [
      for (final part in parts)
        if (part case PromptPartText(:final text) when text.trim().isNotEmpty) text,
    ].join("\n\n");
    (_kept[sessionId] ??= []).add(
      _KeptPrompt(
        sessionId: sessionId,
        display: QueuedSessionPrompt(
          id: prompt.promptId,
          text: text.isEmpty ? null : text,
          command: command,
          commandSource: commandSource,
          handoff: null,
          attachmentCount: parts.where((part) => part is! PromptPartText).length,
          createdAt: prompt.createdAt,
        ),
        listedAs: listedAs,
      ),
    );
  }

  void _markNotSent({required _KeptPrompt prompt}) {
    unawaited(_setState(prompt: prompt, state: WaitingPromptState.notSent));
    _list(prompt: prompt, as: QueuedPromptDispatchState.notSent);
  }

  Future<void> _setState({required _KeptPrompt prompt, required WaitingPromptState state}) => _write(
    sessionId: prompt.sessionId,
    write: () => _repository.setState(sessionId: prompt.sessionId, promptId: prompt.display.id, state: state),
  );

  void _list({required _KeptPrompt prompt, required QueuedPromptDispatchState? as}) {
    if (prompt.listedAs == as) return;
    prompt.listedAs = as;
    _syncListing(sessionId: prompt.sessionId);
    unawaited(_announceQueue(sessionId: prompt.sessionId));
  }

  Future<void> _remove({required String sessionId, required String promptId}) {
    final prompt = _find(sessionId: sessionId, promptId: promptId);
    if (prompt != null) {
      _kept[sessionId]?.remove(prompt);
      _list(prompt: prompt, as: null);
    }
    return _write(
      sessionId: sessionId,
      write: () => _repository.remove(sessionId: sessionId, promptId: promptId),
    );
  }

  /// The user archived or deleted [sessionId].
  void removeSession({required String sessionId}) {
    _kept.remove(sessionId);
    _syncListing(sessionId: sessionId);
    unawaited(
      _write(
        sessionId: sessionId,
        write: () => _repository.removeSession(sessionId: sessionId),
      ),
    );
  }

  void _syncListing({required String sessionId}) => _sessions.listKeptPrompts(
    sessionId: sessionId,
    prompts: [
      for (final prompt in _kept[sessionId] ?? const <_KeptPrompt>[])
        if (prompt.listedAs case final listedAs?) prompt.display.copyWith(dispatchState: listedAs),
    ],
  );

  /// Best effort: a client reads the whole queue again when it opens the chat.
  Future<void> _announceQueue({required String sessionId}) async {
    try {
      final prompts = await _sessions.getQueuedPrompts(sessionId: sessionId);
      if (!_queueChanges.isClosed) _queueChanges.add((sessionId: sessionId, prompts: prompts));
    } on Object catch (error, stackTrace) {
      Log.w("Could not announce the queue of session $sessionId", error, stackTrace);
    }
  }

  Future<void> _write({required String sessionId, required Future<void> Function() write}) async {
    try {
      await _writes.use(operation: write);
    } on Object catch (error, stackTrace) {
      // The next start then finds the row as it was, uncertain at worst.
      Log.w("Could not update a kept prompt of session $sessionId", error, stackTrace);
    }
  }
}
