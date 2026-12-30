import "dart:async";

import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  late SessionLaunchStorage storage;
  late SessionLaunchRepository repository;
  late List<SessionLaunchOutcome> outcomes;
  late StreamSubscription<SessionLaunchOutcome> subscription;
  final submission = NewSessionSubmissionSnapshot.text(
    draft: ComposerDraft.typed(text: "Hello"),
    attachments: const [],
  );
  final startedAt = DateTime.utc(2026, 9, 27, 12);

  setUp(() {
    storage = SessionLaunchStorage();
    repository = SessionLaunchRepository(storage: storage);
    outcomes = [];
    subscription = repository.outcomes.listen(outcomes.add);
  });

  tearDown(() => subscription.cancel());

  void start({String launchId = "launch-1"}) => repository.start(
    launchId: launchId,
    projectId: "project-1",
    pluginId: "claude",
    bridgeId: "bridge",
    startedAt: startedAt,
    projectName: "Sesori",
    submission: submission,
  );

  test("hands the first message over once, and only for its own created session", () async {
    start();
    expect(repository.takeHandoff(sessionId: "session-1"), isNull, reason: "a pending launch has no session yet");

    repository.promote(
      launchId: "launch-1",
      session: testSession(id: "session-1"),
    );
    expect(repository.takeHandoff(sessionId: "session-2"), isNull);

    final handoff = repository.takeHandoff(sessionId: "session-1");
    expect(
      handoff,
      SessionLaunchHandoff(
        submission: submission,
        pluginId: "claude",
        startedAt: startedAt,
        followUpIds: const {},
        acceptedFollowUps: const [],
        composer: null,
      ),
    );
    expect(repository.takeHandoff(sessionId: "session-1"), isNull);
    expect(storage.readAll(), isEmpty, reason: "nothing is owed once the handoff is taken");
    await Future<void>.delayed(Duration.zero);
    expect(outcomes, [
      SessionLaunchOutcome.succeeded(
        launchId: "launch-1",
        session: testSession(id: "session-1"),
      ),
    ]);
  });

  test("a dictated launch titles its pending row with the plain words", () {
    repository.start(
      launchId: "launch-1",
      projectId: "project-1",
      pluginId: "claude",
      bridgeId: "bridge",
      startedAt: startedAt,
      projectName: "Sesori",
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft(
          text: "fix the parser",
          voiceSpans: [VoiceOriginSpan(start: 0, end: 3)],
        ),
        attachments: const [],
      ),
    );

    expect(
      storage.read(launchId: "launch-1"),
      isA<PendingSessionLaunch>().having((launch) => launch.title, "title", "fix the parser"),
    );
  });

  test("a launch released while pending promotes to nothing left to hand over", () async {
    start();
    repository.releaseHandoff(launchId: "launch-1");
    expect(storage.read(launchId: "launch-1"), isA<ReleasedPendingSessionLaunch>());

    repository.promote(
      launchId: "launch-1",
      session: testSession(id: "session-1"),
    );

    expect(storage.readAll(), isEmpty);
    expect(repository.takeHandoff(sessionId: "session-1"), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(outcomes.single, isA<SessionLaunchSucceeded>());
  });

  test("releasing a created launch discards its handoff", () {
    start();
    repository.promote(
      launchId: "launch-1",
      session: testSession(id: "session-1"),
    );
    repository.releaseHandoff(launchId: "launch-1");

    expect(storage.readAll(), isEmpty);
    expect(repository.takeHandoff(sessionId: "session-1"), isNull);
  });

  test("the composer handed over travels with the handoff", () {
    const composer = SessionLaunchComposer(
      agents: [],
      agent: "build",
      providers: [],
      agentModel: null,
      commands: [],
      fastMode: false,
      supportsPromptAttachments: true,
      supportsFileUploads: false,
      hadFocus: true,
      unsent: null,
      namesCommandInvocations: false,
    );
    start();
    repository.handOverComposer(launchId: "launch-1", composer: composer);
    expect(storage.read(launchId: "launch-1"), isA<PendingSessionLaunch>(), reason: "only a created launch takes it");

    repository.promote(
      launchId: "launch-1",
      session: testSession(id: "session-1"),
    );
    repository.handOverComposer(launchId: "launch-1", composer: composer);

    expect(repository.takeHandoff(sessionId: "session-1")?.composer, same(composer));
  });

  test("a failure goes to the composer while it holds the payload, and nowhere else", () async {
    start();
    repository.fail(launchId: "launch-1", reason: RemoteFailureReason.networkDown);

    expect(storage.readAll(), isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(outcomes, [
      const SessionLaunchOutcome.failedWhileComposing(
        launchId: "launch-1",
        reason: RemoteFailureReason.networkDown,
        followUps: [],
      ),
    ]);
  });

  test("a failure after the composer left is reported with its project, and only that way", () async {
    start();
    repository.releaseHandoff(launchId: "launch-1");
    repository.fail(launchId: "launch-1", reason: RemoteFailureReason.serverRejected);

    expect(storage.readAll(), isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(outcomes, [
      const SessionLaunchOutcome.failedAfterLeaving(
        launchId: "launch-1",
        projectId: "project-1",
        projectName: "Sesori",
        reason: RemoteFailureReason.serverRejected,
      ),
    ]);
  });

  test("concurrent launches are kept apart", () {
    start(launchId: "launch-1");
    start(launchId: "launch-2");
    repository.promote(
      launchId: "launch-2",
      session: testSession(id: "session-2"),
    );

    expect(repository.takeHandoff(sessionId: "session-2"), isNotNull);
    expect(storage.readAll().single, isA<PendingSessionLaunch>().having((l) => l.launchId, "launchId", "launch-1"));
  });

  group("follow-ups", () {
    QueuedSessionSubmission followUp({required String promptId}) => QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: promptId,
      text: "and then $promptId",
      inputMode: ComposerInputMode.typed,
      attachments: const [],
      agent: null,
      agentModel: null,
      fastMode: false,
    );

    void promote() => repository.promote(
      launchId: "launch-1",
      session: testSession(id: "session-1"),
    );

    String? begin() => repository.beginFollowUp(launchId: "launch-1")?.submission.promptId;

    test("wait for the session, then begin one at a time in press order", () {
      start();
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_a"),
      );
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_b"),
      );
      expect(begin(), isNull, reason: "there is no session to send to yet");

      promote();
      expect(repository.beginFollowUp(launchId: "launch-1")?.sessionId, "session-1");
      expect(begin(), isNull, reason: "the one ahead is still sending");

      repository.followUpAccepted(launchId: "launch-1", promptId: "prm_a");
      expect(begin(), "prm_b");
    });

    test("a failure while composing gives the composer every follow-up, in press order", () async {
      final first = followUp(promptId: "prm_a");
      final second = followUp(promptId: "prm_b");
      start();
      repository.addFollowUp(launchId: "launch-1", submission: first);
      repository.addFollowUp(launchId: "launch-1", submission: second);
      repository.fail(launchId: "launch-1", reason: RemoteFailureReason.networkDown);

      await Future<void>.delayed(Duration.zero);
      expect(outcomes, [
        SessionLaunchOutcome.failedWhileComposing(
          launchId: "launch-1",
          reason: RemoteFailureReason.networkDown,
          followUps: [first, second],
        ),
      ]);
    });

    test("a failed follow-up holds the ones behind it until it is retried or cancelled", () {
      start();
      promote();
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_a"),
      );
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_b"),
      );
      begin();
      repository.followUpFailed(
        launchId: "launch-1",
        promptId: "prm_a",
        failure: const PromptSendFailure.rejected(reason: null),
      );
      expect(begin(), isNull);

      expect(repository.retryFollowUp(promptId: "prm_a"), "launch-1");
      expect(begin(), "prm_a", reason: "a retry resends under the same promptId");
      repository.followUpFailed(
        launchId: "launch-1",
        promptId: "prm_a",
        failure: const PromptSendFailure.uncertain(mayHaveArrived: false),
      );

      expect(repository.cancelFollowUp(promptId: "prm_a"), "launch-1");
      expect(begin(), "prm_b");
      expect(repository.cancelFollowUp(promptId: "prm_b"), isNull, reason: "a sending follow-up cannot be cancelled");
    });

    test("keep the time they were sent while sending, and a retry starts it again", () async {
      LaunchFollowUp current() => repository.launches.value.single.followUps.single;
      DateTime since() => switch (current()) {
        QueuedLaunchFollowUp(:final since) || SendingLaunchFollowUp(:final since) => since,
        final other => fail("no send time on $other"),
      };
      start();
      promote();
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_a"),
      );
      final sent = since();
      await Future<void>.delayed(const Duration(milliseconds: 2));

      begin();
      expect(current(), isA<SendingLaunchFollowUp>());
      expect(since(), sent, reason: "beginning to send is not when the user sent it");

      repository.followUpFailed(
        launchId: "launch-1",
        promptId: "prm_a",
        failure: const PromptSendFailure.uncertain(mayHaveArrived: false),
      );
      repository.retryFollowUp(promptId: "prm_a");
      expect(since().isAfter(sent), isTrue);
    });

    test("the handoff carries the accepted ones, and the launch goes once nothing is owed", () async {
      start();
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_a"),
      );
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_b"),
      );
      promote();
      begin();
      repository.followUpAccepted(launchId: "launch-1", promptId: "prm_a");

      final handoff = repository.takeHandoff(sessionId: "session-1");
      expect(handoff?.acceptedFollowUps.map((item) => item.submission.promptId), ["prm_a"]);
      expect(handoff?.followUpIds, {"prm_a", "prm_b"});

      final watched = <List<LaunchFollowUp>>[];
      final watch = repository.watchForSession(sessionId: "session-1").listen(watched.add);
      addTearDown(watch.cancel);
      await Future<void>.delayed(Duration.zero);
      expect(watched.single.single, isA<QueuedLaunchFollowUp>());

      begin();
      repository.followUpAccepted(launchId: "launch-1", promptId: "prm_b");
      await Future<void>.delayed(Duration.zero);

      expect(watched.last, isEmpty);
      expect(watched.expand((followUps) => followUps).whereType<AcceptedLaunchFollowUp>(), hasLength(1));
      expect(storage.readAll(), isEmpty);
    });

    test("a launch released before its session still delivers its follow-ups", () {
      start();
      repository.addFollowUp(
        launchId: "launch-1",
        submission: followUp(promptId: "prm_a"),
      );
      repository.releaseHandoff(launchId: "launch-1");
      promote();

      expect(storage.read(launchId: "launch-1"), isA<ReconcilingSessionLaunch>());
      expect(begin(), "prm_a");
      repository.followUpAccepted(launchId: "launch-1", promptId: "prm_a");
      expect(storage.readAll(), isEmpty);
    });
  });
}
