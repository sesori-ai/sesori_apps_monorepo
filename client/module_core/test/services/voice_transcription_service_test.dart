import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart" show FakeLifecycleSource;
import "package:test/test.dart";

class MockVoiceRepository() extends Mock implements VoiceRepository;

class MockVoiceModeRepository() extends Mock implements VoiceModeRepository;

class MockVoiceCapture() extends Mock implements VoiceCapture;

class MockVoiceCaptureSession() extends Mock implements VoiceCaptureSession;

void main() {
  late MockVoiceRepository repository;
  late MockVoiceModeRepository voiceModeRepository;
  late MockVoiceCapture capture;
  late MockVoiceCaptureSession captureSession;
  late FakeLifecycleSource lifecycle;
  late VoiceTranscriptionService service;
  late VoiceTranscriptionSession session;

  const artifact = VoiceRecordingArtifact(path: "/tmp/voice.m4a", mimeType: "audio/mp4");

  setUpAll(() {
    registerFallbackValue(artifact);
  });

  setUp(() {
    repository = MockVoiceRepository();
    voiceModeRepository = MockVoiceModeRepository();
    when(() => voiceModeRepository.onDeviceEnabled).thenReturn(false);
    when(() => voiceModeRepository.mode).thenReturn(const VoiceModeAfterRecording());
    capture = MockVoiceCapture();
    captureSession = MockVoiceCaptureSession();
    when(capture.createSession).thenReturn(captureSession);
    when(capture.prewarm).thenAnswer((_) async {});
    when(() => capture.microphoneFree).thenAnswer((_) async {});
    when(() => captureSession.amplitudeStream).thenAnswer((_) => const Stream<double>.empty());
    when(captureSession.start).thenAnswer((_) async {});
    when(captureSession.stop).thenAnswer((_) async => artifact);
    when(captureSession.cancel).thenAnswer((_) async {});
    when(captureSession.releaseOperation).thenAnswer((_) async {});
    when(
      () => captureSession.artifactExists(artifact: any(named: "artifact")),
    ).thenAnswer((_) async => true);
    when(() => captureSession.deleteArtifact(artifact: any(named: "artifact"))).thenAnswer((_) async {});
    when(captureSession.close).thenAnswer((_) async {});
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer((_) async => const VoiceTranscriptionOutcome.success(transcript: "hello"));
    lifecycle = FakeLifecycleSource();
    addTearDown(lifecycle.dispose);
    service = VoiceTranscriptionService(
      repository: repository,
      voiceModeRepository: voiceModeRepository,
      capture: capture,
      lifecycleSource: lifecycle,
    );
    session = service.createSession(allowLive: false);
  });

  group("one recording at a time", () {
    late MockVoiceCaptureSession otherCapture;
    late VoiceTranscriptionSession other;
    late VoiceInputCubit cubit;

    setUp(() {
      otherCapture = MockVoiceCaptureSession();
      when(otherCapture.start).thenAnswer((_) async {});
      when(otherCapture.close).thenAnswer((_) async {});
      when(() => otherCapture.amplitudeStream).thenAnswer((_) => const Stream<double>.empty());
      when(capture.createSession).thenReturn(otherCapture);
      other = service.createSession(allowLive: false);
      cubit = VoiceInputCubit(
        dictation: VoiceDictation(service: service, session: session),
      );
      addTearDown(cubit.close);
    });

    test("a second one waits until the microphone is free, and the first gets its words", () async {
      await cubit.startRecording();

      final free = Completer<void>();
      when(() => capture.microphoneFree).thenAnswer((_) => free.future);
      final second = service.start(session: other);
      await pumpEventQueue();
      expect(cubit.state, isA<VoiceInputCompleted>().having((s) => s.transcript, "transcript", "hello"));
      verifyNever(otherCapture.start);

      free.complete();
      await second;
      verify(otherCapture.start).called(1);
    });

    test("an earlier recorder that never stops fails the next start after 5 s, until it does stop", () {
      fakeAsync((async) {
        final free = Completer<void>();
        when(() => capture.microphoneFree).thenAnswer((_) => free.future);
        final next = VoiceInputCubit(
          dictation: VoiceDictation(service: service, session: other),
        );
        unawaited(next.startRecording());
        async.elapse(const Duration(milliseconds: 4900));
        expect(next.state, const VoiceInputState.starting());

        async.elapse(const Duration(milliseconds: 200));
        expect(
          next.state,
          isA<VoiceInputStartFailed>().having((s) => s.error, "error", isA<RecordingFailedError>()),
        );
        verifyNever(otherCapture.start);

        next.acknowledgeOutcome();
        unawaited(next.startRecording());
        async.flushMicrotasks();
        expect(next.state, const VoiceInputState.starting());
        free.complete();
        async.flushMicrotasks();
        expect(next.state, const VoiceInputState.recording());
        verify(otherCapture.start).called(1);
        unawaited(next.close());
        async.flushMicrotasks();
      });
    });

    test("a start cancelled while it waits fails nothing later, not even a newer start", () {
      fakeAsync((async) {
        when(() => capture.microphoneFree).thenAnswer((_) => Completer<void>().future);
        final next = VoiceInputCubit(
          dictation: VoiceDictation(service: service, session: other),
        );
        when(otherCapture.cancel).thenAnswer((_) async {});
        unawaited(next.startRecording());
        async.elapse(const Duration(seconds: 3));
        expect(next.isWaiting, isTrue);
        unawaited(next.cancel());
        async.flushMicrotasks();
        expect(next.state, const VoiceInputState.idle());

        unawaited(next.startRecording());
        async.elapse(const Duration(seconds: 3));
        expect(next.state, const VoiceInputState.starting());
        unawaited(next.cancel());
        async.elapse(const Duration(seconds: 10));
        expect(next.state, const VoiceInputState.idle());
        unawaited(next.close());
        async.flushMicrotasks();
      });
    });

    test("one still starting is cancelled, with nothing said and no failure shown", () async {
      final started = Completer<void>();
      when(captureSession.start).thenAnswer((_) => started.future);
      final first = cubit.startRecording();
      await pumpEventQueue();

      await service.start(session: other);
      started.complete();
      await first;
      expect(cubit.state, const VoiceInputState.idle());
      verifyNever(captureSession.stop);
    });

    test("the app leaving the screen finishes it, and its words stay", () async {
      await cubit.startRecording();
      lifecycle
        ..emitState(LifecycleState.inactive)
        ..emitState(LifecycleState.hidden);
      await pumpEventQueue();
      expect(cubit.state, const VoiceInputState.recording());

      lifecycle.emitState(LifecycleState.paused);
      await pumpEventQueue();
      verify(captureSession.stop).called(1);
      expect(cubit.state, isA<VoiceInputCompleted>().having((s) => s.transcript, "transcript", "hello"));
    });
  });

  test("creates one distinct platform session for each composer", () {
    final firstCapture = MockVoiceCaptureSession();
    final secondCapture = MockVoiceCaptureSession();
    var created = 0;
    when(capture.createSession).thenAnswer((_) => created++ == 0 ? firstCapture : secondCapture);

    final first = service.createSession(allowLive: false);
    final second = service.createSession(allowLive: false);

    expect(identical(first, second), isFalse);
    expect(created, 2);
  });

  test("owns capture, repository mapping, cleanup, and lifecycle transitions", () async {
    await service.start(session: session);
    final result = await service.stopAndTranscribe(session: session);

    expect(result.transcript, "hello");
    expect(result.outcome, VoiceDictationOutcome.finished);
    expect(result.mode, VoiceDictationMode.afterRecording);
    verify(captureSession.start).called(1);
    verify(captureSession.stop).called(1);
    verify(
      () => repository.transcribe(
        audioFilePath: artifact.path,
        mimeType: artifact.mimeType,
      ),
    ).called(1);
    verify(captureSession.releaseOperation).called(1);
    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);

    await service.start(session: session);
    verify(captureSession.start).called(1);
  });

  test("shares one in-flight prewarm attempt per composer session", () async {
    final completer = Completer<void>();
    when(capture.prewarm).thenAnswer((_) => completer.future);

    final first = service.prewarm(session: session);
    final second = service.prewarm(session: session);

    expect(identical(first, second), isTrue);
    verify(capture.prewarm).called(1);
    completer.complete();
    await first;
  });

  test("waits for prewarm before native capture", () async {
    final completer = Completer<void>();
    when(capture.prewarm).thenAnswer((_) => completer.future);

    unawaited(service.prewarm(session: session));
    final start = service.start(session: session);
    await Future<void>.delayed(Duration.zero);
    verifyNever(captureSession.start);

    completer.complete();
    await start;
    verify(captureSession.start).called(1);
  });

  test("maps platform failures without discarding their typed causes", () async {
    final permissionCause = StateError("native permission check failed");
    final permissionError = VoiceCaptureError.permissionDenied(innerError: permissionCause);
    when(captureSession.start).thenThrow(permissionError);
    await expectLater(
      service.start(session: session),
      throwsA(
        isA<MicrophonePermissionDeniedError>().having((error) => error.innerError, "innerError", same(permissionError)),
      ),
    );

    final captureCause = StateError("native recorder failed");
    final captureError = VoiceCaptureError.failed(innerError: captureCause);
    when(captureSession.start).thenThrow(captureError);
    await expectLater(
      service.start(session: session),
      throwsA(
        isA<RecordingFailedError>().having(
          (error) => error.innerError,
          "innerError",
          same(captureError),
        ),
      ),
    );
  });

  test("maps terminal repository outcomes and deletes their artifacts", () async {
    final outcomes = <VoiceTranscriptionOutcome, Type>{
      const VoiceTranscriptionOutcome.notAuthenticated(): NotAuthenticatedVoiceError,
      const VoiceTranscriptionOutcome.terminalServerFailure(statusCode: 503): ServerVoiceError,
      const VoiceTranscriptionOutcome.unexpectedFailure(): RecordingFailedError,
      const VoiceTranscriptionOutcome.emptyTranscript(): EmptyTranscriptError,
    };

    for (final MapEntry(key: outcome, value: errorType) in outcomes.entries) {
      reset(repository);
      when(
        () => repository.transcribe(
          audioFilePath: any(named: "audioFilePath"),
          mimeType: any(named: "mimeType"),
        ),
      ).thenAnswer((_) async => outcome);
      final candidateSession = service.createSession(allowLive: false);

      await service.start(session: candidateSession);
      await expectLater(
        service.stopAndTranscribe(session: candidateSession),
        throwsA(predicate<Object>((error) => error.runtimeType == errorType)),
      );
    }

    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(outcomes.length);
  });

  test("retains a local network failure and retries the exact artifact without recording again", () async {
    var attempts = 0;
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer(
      (_) async => attempts++ == 0
          ? const VoiceTranscriptionOutcome.networkFailure()
          : const VoiceTranscriptionOutcome.success(transcript: "retried"),
    );

    await service.start(session: session);
    await expectLater(
      service.stopAndTranscribe(session: session),
      throwsA(isA<NetworkVoiceError>()),
    );
    verifyNever(() => captureSession.deleteArtifact(artifact: artifact));

    expect(await service.retry(session: session), "retried");
    verify(captureSession.start).called(1);
    verify(captureSession.stop).called(1);
    verify(
      () => repository.transcribe(
        audioFilePath: artifact.path,
        mimeType: artifact.mimeType,
      ),
    ).called(2);
    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);
  });

  test("cancellation during capture release cannot strand a retained artifact", () async {
    final releaseCompleter = Completer<void>();
    when(captureSession.releaseOperation).thenAnswer((_) => releaseCompleter.future);
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer((_) async => const VoiceTranscriptionOutcome.networkFailure());

    await service.start(session: session);
    final transcription = expectLater(
      service.stopAndTranscribe(session: session),
      throwsA(isA<NetworkVoiceError>()),
    );
    await Future<void>.delayed(Duration.zero);
    verify(captureSession.releaseOperation).called(1);

    final cancelling = service.cancel(session: session);
    await Future<void>.delayed(Duration.zero);
    verify(captureSession.releaseOperation).called(1);
    releaseCompleter.complete();
    await cancelling;
    await transcription;

    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);
    await service.start(session: session);
    verify(captureSession.start).called(2);
  });

  test("manual retry cancellation returns to retry-pending with the artifact retained", () async {
    final retryResponse = Completer<VoiceTranscriptionOutcome>();
    var attempts = 0;
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer((_) {
      attempts++;
      if (attempts == 1) {
        return Future.value(
          const VoiceTranscriptionOutcome.retryableServerFailure(statusCode: 503),
        );
      }
      if (attempts == 2) return retryResponse.future;
      return Future.value(const VoiceTranscriptionOutcome.success(transcript: "eventual"));
    });

    await service.start(session: session);
    await expectLater(
      service.stopAndTranscribe(session: session),
      throwsA(isA<RetryableServerVoiceError>()),
    );

    final cancelledRetry = service.retry(session: session);
    await Future<void>.delayed(Duration.zero);
    await service.cancel(session: session);
    retryResponse.complete(const VoiceTranscriptionOutcome.success(transcript: "stale"));
    await expectLater(cancelledRetry, throwsA(isA<TranscriptionCancelledError>()));
    verifyNever(() => captureSession.deleteArtifact(artifact: artifact));

    expect(await service.retry(session: session), "eventual");
    verify(captureSession.start).called(1);
    verify(captureSession.stop).called(1);
    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);
  });

  test("discard deletes a retained artifact and returns the session to idle", () async {
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer((_) async => const VoiceTranscriptionOutcome.networkFailure());

    await service.start(session: session);
    await expectLater(
      service.stopAndTranscribe(session: session),
      throwsA(isA<NetworkVoiceError>()),
    );
    await service.discard(session: session);

    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);
    await service.start(session: session);
    verify(captureSession.start).called(2);
  });

  test("a missing retained artifact is terminal and clears retry ownership", () async {
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer((_) async => const VoiceTranscriptionOutcome.networkFailure());
    when(() => captureSession.artifactExists(artifact: artifact)).thenAnswer((_) async => false);

    await service.start(session: session);
    await expectLater(
      service.stopAndTranscribe(session: session),
      throwsA(isA<NetworkVoiceError>()),
    );
    await expectLater(
      service.retry(session: session),
      throwsA(isA<MissingRecordingArtifactError>()),
    );

    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);
    await service.start(session: session);
    verify(captureSession.start).called(2);
  });

  test("closing a retry-pending session deletes its retained artifact", () async {
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer((_) async => const VoiceTranscriptionOutcome.networkFailure());

    await service.start(session: session);
    await expectLater(
      service.stopAndTranscribe(session: session),
      throwsA(isA<NetworkVoiceError>()),
    );
    service.invalidate(session: session);
    await service.close(session: session);

    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);
    verify(captureSession.close).called(1);
  });

  test("cancellation waits for an in-flight recorder stop instead of stopping twice", () async {
    final stopCompleter = Completer<VoiceRecordingArtifact>();
    when(captureSession.stop).thenAnswer((_) => stopCompleter.future);

    await service.start(session: session);
    final transcription = service.stopAndTranscribe(session: session);
    final transcriptionExpectation = expectLater(
      transcription,
      throwsA(isA<TranscriptionCancelledError>()),
    );
    await Future<void>.delayed(Duration.zero);
    final cancelling = service.cancel(session: session);
    await Future<void>.delayed(Duration.zero);

    verifyNever(captureSession.cancel);
    stopCompleter.complete(artifact);
    await cancelling;
    await transcriptionExpectation;

    verify(captureSession.stop).called(1);
    verifyNever(captureSession.cancel);
  });

  test("cancellation fences an in-flight upload and deletes its artifact", () async {
    final response = Completer<VoiceTranscriptionOutcome>();
    when(
      () => repository.transcribe(
        audioFilePath: any(named: "audioFilePath"),
        mimeType: any(named: "mimeType"),
      ),
    ).thenAnswer((_) => response.future);

    await service.start(session: session);
    final transcription = service.stopAndTranscribe(session: session);
    await Future<void>.delayed(Duration.zero);
    await service.cancel(session: session);
    await service.start(session: session);
    response.complete(const VoiceTranscriptionOutcome.success(transcript: "stale"));

    await expectLater(transcription, throwsA(isA<TranscriptionCancelledError>()));
    verify(() => captureSession.deleteArtifact(artifact: artifact)).called(1);
    verify(captureSession.releaseOperation).called(1);
    await service.cancel(session: session);
  });

  test("emits and cancels the service-owned maximum-duration timer", () {
    fakeAsync((async) {
      var reached = 0;
      service.maxDurationReachedStream(session: session).listen((_) => reached++);
      unawaited(service.start(session: session));
      async.flushMicrotasks();

      async.elapse(maxRecordingDuration);
      expect(reached, 1);

      unawaited(service.cancel(session: session));
      async.flushMicrotasks();
      async.elapse(maxRecordingDuration);
      expect(reached, 1);
    });
  });

  test("close waits for an active native stop before disposing capture", () async {
    final stopCompleter = Completer<VoiceRecordingArtifact>();
    when(captureSession.stop).thenAnswer((_) => stopCompleter.future);

    await service.start(session: session);
    final transcription = service.stopAndTranscribe(session: session);
    await Future<void>.delayed(Duration.zero);
    service.invalidate(session: session);
    final closing = service.close(session: session);
    await Future<void>.delayed(Duration.zero);

    verifyNever(captureSession.close);
    stopCompleter.complete(artifact);
    await expectLater(transcription, throwsA(isA<TranscriptionCancelledError>()));
    await closing;

    verify(captureSession.stop).called(1);
    verify(captureSession.close).called(1);
  });

  test("close waits for active cancellation before disposing capture", () async {
    final cancelCompleter = Completer<void>();
    when(captureSession.cancel).thenAnswer((_) => cancelCompleter.future);

    await service.start(session: session);
    final cancelling = service.cancel(session: session);
    await Future<void>.delayed(Duration.zero);
    service.invalidate(session: session);
    final closing = service.close(session: session);
    await Future<void>.delayed(Duration.zero);

    verifyNever(captureSession.close);
    cancelCompleter.complete();
    await cancelling;
    await closing;

    verify(captureSession.cancel).called(1);
    verify(captureSession.close).called(1);
  });

  test("close synchronously fences startup before disposing native state", () async {
    final startCompleter = Completer<void>();
    when(captureSession.start).thenAnswer((_) => startCompleter.future);

    final starting = service.start(session: session);
    await Future<void>.delayed(Duration.zero);
    service.invalidate(session: session);
    final closing = service.close(session: session);
    startCompleter.complete();

    await expectLater(starting, throwsA(isA<TranscriptionCancelledError>()));
    await closing;
    verify(captureSession.cancel).called(1);
    verify(captureSession.close).called(1);
  });
}
