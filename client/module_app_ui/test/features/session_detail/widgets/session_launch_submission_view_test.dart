import "dart:typed_data";

import "package:clock/clock.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/queued_message_bubble.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/sent_bubble_landing.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/session_launch_submission_view.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/user_message_card.dart";
import "package:sesori_app_ui/src/l10n/app_localizations.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

Future<AppLocalizations> _pump(
  WidgetTester tester, {
  required NewSessionSubmissionSnapshot submission,
  required double? transcriptWidth,
  DateTime? sendingSince,
  List<AwaitingBridgeSubmission> awaitingBridgeSubmissions = const [],
  List<LaunchFollowUp> launchFollowUps = const [],
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => SentBubbleLanding(child: child ?? const SizedBox.shrink()),
      // Every host fills a pane with it, as the session transcript does.
      home: Scaffold(
        body: SizedBox.expand(
          child: PregoTopBarInsetScope(
            baseInset: 0,
            bannerHeight: const AlwaysStoppedAnimation<double>(0),
            child: SessionLaunchSubmissionView(
              submission: submission,
              harnessName: "Claude",
              transcriptWidth: transcriptWidth,
              sendingSince: sendingSince,
              awaitingBridgeSubmissions: awaitingBridgeSubmissions,
              launchFollowUps: launchFollowUps,
              queuedMessages: const [],
              lockedPromptIds: const {},
              onRetryLaunchFollowUp: null,
              onRemoveLaunchFollowUp: null,
              onCancelQueuedMessage: null,
              bottomInset: null,
              promptTurnShapes: const PromptTurnShapes(),
            ),
          ),
        ),
      ),
    ),
  );
  return AppLocalizations.of(tester.element(find.byType(SessionLaunchSubmissionView))) ??
      fail("AppLocalizations is not in scope.");
}

ComposerAttachment _attachment(String filename) => ComposerImageAttachment(
  mime: "image/png",
  bytes: Uint8List.fromList(const [1, 2, 3]),
  filename: filename,
);

void main() {
  testWidgets("shows a prompt and its images as a sending bubble from the first frame", (tester) async {
    final loc = await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Fix the login bug"),
        attachments: [_attachment("a.png"), _attachment("b.png")],
      ),
      transcriptWidth: null,
    );

    final bubble = find.byType(QueuedMessageBubble);
    expect(bubble, findsOneWidget);
    expect(find.descendant(of: bubble, matching: find.text("Fix the login bug")), findsOneWidget);
    expect(find.descendant(of: bubble, matching: find.byType(Image)), findsNWidgets(2));
    expect(find.text(loc.sessionDetailSendingMessage), findsNothing);

    // A slow creation names the harness, as an existing session's send does.
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(loc.sessionDetailSendingToHarness("Claude")), findsOneWidget);
  });

  testWidgets("its bubble is the one a sent dictation lands on", (tester) async {
    late SentBubbleLandingController landing;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SentBubbleLanding(
          child: Builder(
            builder: (context) {
              landing = SentBubbleLanding.of(context: context)..expect();
              return Scaffold(
                body: PregoTopBarInsetScope(
                  baseInset: 0,
                  bannerHeight: const AlwaysStoppedAnimation<double>(0),
                  child: SessionLaunchSubmissionView(
                    submission: NewSessionSubmissionSnapshot.text(
                      draft: ComposerDraft.typed(text: "Dictated"),
                      attachments: const [],
                    ),
                    harnessName: "Claude",
                    transcriptWidth: null,
                    sendingSince: null,
                    awaitingBridgeSubmissions: const [],
                    launchFollowUps: const [],
                    queuedMessages: const [],
                    lockedPromptIds: const {},
                    onRetryLaunchFollowUp: null,
                    onRemoveLaunchFollowUp: null,
                    onCancelQueuedMessage: null,
                    bottomInset: null,
                    promptTurnShapes: const PromptTurnShapes(),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    expect(landing.heldText, "Dictated");
  });

  testWidgets("a send already past two seconds names the harness on its first frame", (tester) async {
    final loc = await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Hi"),
        attachments: const [],
      ),
      transcriptWidth: null,
      sendingSince: clock.now().subtract(const Duration(seconds: 3)),
    );

    expect(find.text(loc.sessionDetailSendingToHarness("Claude")), findsOneWidget);
  });

  for (final reduceMotion in [false, true]) {
    testWidgets(
      "a send under two seconds old fades its line into room kept for it, moving nothing"
      "${reduceMotion ? " under reduced motion" : ""}",
      (tester) async {
        if (reduceMotion) {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            reduceMotion: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        }
        final semantics = tester.ensureSemantics();
        final loc = await _pump(
          tester,
          submission: NewSessionSubmissionSnapshot.text(
            draft: ComposerDraft.typed(text: "Hi"),
            attachments: const [],
          ),
          transcriptWidth: null,
          sendingSince: clock.now().subtract(const Duration(milliseconds: 1500)),
        );
        final line = find.text(loc.sessionDetailSendingToHarness("Claude"));
        final bubble = find.byType(UserMessageBubble);
        double lineOpacity() => tester
            .widgetList<FadeTransition>(find.ancestor(of: line, matching: find.byType(FadeTransition)))
            .fold(1, (opacity, fade) => opacity * fade.opacity.value);
        final top = tester.getTopLeft(bubble).dy;
        expect(lineOpacity(), 0);
        expect(find.bySemanticsLabel(loc.sessionDetailSendingToHarness("Claude")), findsNothing);
        expect(find.byType(PregoActivityIndicator), findsNothing);

        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(PregoActivityIndicator), findsOneWidget);
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.getTopLeft(bubble).dy, top, reason: "Frame $i");
        }
        expect(lineOpacity(), 1);
        expect(find.bySemanticsLabel(loc.sessionDetailSendingToHarness("Claude")), findsOneWidget);
        semantics.dispose();
      },
    );
  }

  testWidgets("a message accepted but not yet listed reads as still sending, not as queued", (tester) async {
    QueuedSessionSubmission submission({required String promptId}) => QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: promptId,
      text: promptId,
      inputMode: ComposerInputMode.typed,
      attachments: const [],
      agent: null,
      agentModel: null,
      fastMode: false,
    );
    final loc = await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Hi"),
        attachments: const [],
      ),
      transcriptWidth: null,
      awaitingBridgeSubmissions: [(submission: submission(promptId: "parked"), since: clock.now())],
      launchFollowUps: [
        LaunchFollowUp.accepted(
          submission: submission(promptId: "accepted"),
          since: clock.now(),
        ),
      ],
    );
    expect(find.byType(QueuedMessageBubble), findsNWidgets(3));
    expect(find.text(loc.sessionDetailQueuedMessage), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text(loc.sessionDetailSendingToHarness("Claude")), findsNWidgets(3));
  });

  testWidgets("a follow-up accepted mid-wait keeps the clock it was sent under", (tester) async {
    const followUp = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prm_follow_up",
      text: "and then",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: null,
      agentModel: null,
      fastMode: false,
    );
    final firstMessage = NewSessionSubmissionSnapshot.text(
      draft: ComposerDraft.typed(text: "Hi"),
      attachments: const [],
    );
    final sendingSince = clock.now().subtract(const Duration(seconds: 3));
    final followUpSince = clock.now().subtract(const Duration(milliseconds: 1500));
    final loc = await _pump(
      tester,
      submission: firstMessage,
      transcriptWidth: null,
      sendingSince: sendingSince,
      launchFollowUps: [LaunchFollowUp.sending(submission: followUp, since: followUpSince)],
    );
    await _pump(
      tester,
      submission: firstMessage,
      transcriptWidth: null,
      sendingSince: sendingSince,
      launchFollowUps: [LaunchFollowUp.accepted(submission: followUp, since: followUpSince)],
    );
    expect(find.text(loc.sessionDetailSendingToHarness("Claude")), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(loc.sessionDetailSendingToHarness("Claude")), findsNWidgets(2));
  });

  testWidgets("a follow-up waiting its turn shows Queued only two seconds after it was sent", (tester) async {
    final loc = await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Hi"),
        attachments: const [],
      ),
      transcriptWidth: null,
      launchFollowUps: [
        LaunchFollowUp.queued(
          submission: const QueuedSessionSubmission.text(
            missingAttachmentCount: 0,
            promptId: "prm_follow_up",
            text: "and then",
            inputMode: ComposerInputMode.typed,
            attachments: [],
            agent: null,
            agentModel: null,
            fastMode: false,
          ),
          since: clock.now().subtract(const Duration(milliseconds: 1500)),
        ),
      ],
    );
    expect(find.text(loc.sessionDetailQueuedMessage), findsNothing);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(loc.sessionDetailQueuedMessage), findsOneWidget);
  });

  testWidgets("shows a command with its arguments", (tester) async {
    await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.command(
        draft: ComposerDraft.typed(text: "the diff"),
        command: "review",
        commandSource: null,
      ),
      transcriptWidth: null,
    );

    final bubble = tester.widget<QueuedMessageBubble>(find.byType(QueuedMessageBubble));
    expect(bubble.displayText, "/review the diff");
    expect(bubble.isCommand, isTrue);
  });

  testWidgets("shows a file beside an image as a named file face", (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Read the report"),
        attachments: [
          _attachment("a.png"),
          ComposerFileAttachment(
            source: ComposerAttachmentSource.picker,
            bytes: Uint8List.fromList(const [1, 2, 3]),
            filename: "report.pdf",
          ),
        ],
      ),
      transcriptWidth: null,
    );

    final bubble = find.byType(QueuedMessageBubble);
    expect(find.descendant(of: bubble, matching: find.byType(Image)), findsOneWidget);
    expect(find.descendant(of: bubble, matching: find.byType(PregoFileAttachmentFace)), findsOneWidget);
    expect(find.descendant(of: bubble, matching: find.text("PDF")), findsOneWidget);
    expect(find.bySemanticsLabel("report.pdf"), findsOneWidget);
    expect(find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == "report.pdf"), findsOneWidget);
    semantics.dispose();
  });

  testWidgets("shows only the images of an attachment-only prompt", (tester) async {
    await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: ""),
        attachments: [_attachment("a.png")],
      ),
      transcriptWidth: null,
    );

    final bubble = tester.widget<QueuedMessageBubble>(find.byType(QueuedMessageBubble));
    expect(bubble.displayText, isNull);
    expect(bubble.attachmentCount, 1);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets("rests on the transcript's newest-row position inside its reading column", (tester) async {
    await _pump(
      tester,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Hi"),
        attachments: const [],
      ),
      transcriptWidth: 400,
    );

    // The transcript centres a 400 px column in the 800 px pane and pads its
    // newest row 8 px above the bottom edge.
    final rect = tester.getRect(find.byType(QueuedMessageBubble));
    expect(rect.left, 200);
    expect(rect.right, 600);
    expect(rect.bottom, 600 - 8);
  });
}
