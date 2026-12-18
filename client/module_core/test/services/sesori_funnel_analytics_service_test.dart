import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/attribution_event.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_event.dart";
import "package:sesori_dart_core/src/repositories/attribution_repository.dart";
import "package:sesori_dart_core/src/repositories/models/analytics_delivery_result.dart";
import "package:sesori_dart_core/src/repositories/sesori_funnel_store.dart";
import "package:sesori_dart_core/src/repositories/session_repository.dart";
import "package:sesori_dart_core/src/services/models/product_analytics_state.dart";
import "package:sesori_dart_core/src/services/models/sesori_computer_state.dart";
import "package:sesori_dart_core/src/services/product_analytics_service.dart";
import "package:sesori_dart_core/src/services/sesori_funnel_analytics_service.dart";
import "package:sesori_dart_core/src/services/sesori_profile_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockSessionRepository() extends Mock implements SessionRepository;

/// Records each attribution event offered and answers with [result].
class _FakeAttributionRepository() extends Fake implements AttributionRepository {
  final List<AttributionEvent> events = [];
  AnalyticsDeliveryResult result = AnalyticsDeliveryResult.acceptedBySdk;

  @override
  bool isReady = true;

  @override
  Future<AnalyticsDeliveryResult> logEvent({required AttributionEvent event}) async {
    events.add(event);
    return result;
  }
}

/// The store, in memory.
class _FakeStore() extends Fake implements SesoriFunnelStore {
  final Set<SesoriFunnelMilestone> reported = {};

  @override
  Future<bool> isReported({required SesoriFunnelMilestone milestone}) async => reported.contains(milestone);

  @override
  Future<void> markReported({required SesoriFunnelMilestone milestone}) async => reported.add(milestone);

  Set<String> sentPromptIds = {};

  /// Holds the read of [sentPromptIds] back until completed, when set.
  Completer<void>? sentPromptIdsRead;

  final List<({String profileKey, String promptId})> added = [];

  @override
  Future<Set<String>> sentChatPromptIds() async {
    await sentPromptIdsRead?.future;
    return {...sentPromptIds};
  }

  @override
  Future<void> addSentChatPromptId({required String profileKey, required String promptId}) async =>
      added.add((profileKey: profileKey, promptId: promptId));
}

const _chatSessionId = "sesori-chat";

SesoriProfileSummary _profile({
  String id = "work",
  String chatSessionId = _chatSessionId,
  int agentCount = 0,
  bool hasCompletedAgentWork = false,
}) => SesoriProfileSummary(
  id: id,
  name: id,
  pluginId: "claude",
  openCount: 0,
  agentCount: agentCount,
  skillCount: 0,
  hasCompletedAgentWork: hasCompletedAgentWork,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "global",
    sessionNumber: 1,
    sessionId: chatSessionId,
  ),
);

const _active = ProductAnalyticsState(
  preference: ProductAnalyticsPreferenceUnknown(),
  synchronization: ProductAnalyticsSynchronized(),
  availability: ProductAnalyticsActive(),
);

SesoriComputerState _ready({
  required SesoriProfileSummary profile,
  List<SesoriProfileSummary> otherProfiles = const [],
}) => SesoriComputerState.ready(
  bridgeId: "laptop",
  sesori: SesoriState(profiles: [profile, ...otherProfiles], eligibleHarnesses: const []),
  openProfile: profile,
);

const _sentPromptId = "sent-from-here";

MessageWithParts _user({String? promptId = _sentPromptId, String text = "Hi"}) => MessageWithParts(
  info: Message.user(
    id: "u",
    sessionID: _chatSessionId,
    agent: null,
    time: null,
    promptId: promptId,
    invocation: null,
    handoff: null,
  ),
  parts: [
    if (text.isNotEmpty) MessagePart.text(id: "up", sessionID: _chatSessionId, messageID: "u", text: text),
  ],
);

const _error = MessageWithParts(
  info: Message.error(
    id: "e",
    sessionID: _chatSessionId,
    agent: null,
    modelID: null,
    providerID: null,
    errorName: "APIError",
    errorMessage: "Provider unavailable",
    time: null,
  ),
  parts: [],
);

/// An assistant message as Claude Code's plugin and most other harnesses send
/// it: with no completion time, even once its turn has ended.
MessageWithParts _assistant({required MessageSender sender, String text = "Done."}) => MessageWithParts(
  info: Message.assistant(
    id: "a",
    sessionID: _chatSessionId,
    agent: null,
    modelID: null,
    providerID: null,
    sender: sender,
    time: const MessageTime(created: 1, completed: null),
    notice: null,
  ),
  parts: [
    if (text.isNotEmpty) MessagePart.text(id: "p", sessionID: _chatSessionId, messageID: "a", text: text),
  ],
);

void main() {
  setUpAll(() {
    registerFallbackValue(
      const ProductAnalyticsEvent.sesoriFunnelStep(milestone: SesoriFunnelMilestone.firstMessageSent),
    );
    registerFallbackValue(DateTime.utc(2026));
  });

  late _MockProductAnalyticsService analytics;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ProductAnalyticsState> analyticsState;
  late StreamController<AcceptedMessage> acceptedMessages;
  late _FakeStore store;
  late _FakeAttributionRepository attribution;
  late SesoriFunnelAnalyticsService Function() createService;
  late SesoriFunnelAnalyticsService service;
  late List<ProductAnalyticsEvent> logged;
  late AnalyticsDeliveryResult deliveryResult;

  setUp(() {
    analytics = _MockProductAnalyticsService();
    final profiles = _MockSesoriProfileService();
    final sessions = _MockSessionRepository();
    computer = BehaviorSubject.seeded(const SesoriComputerState.pending());
    analyticsState = BehaviorSubject.seeded(_active);
    acceptedMessages = StreamController.broadcast();
    store = _FakeStore()..sentPromptIds = {_sentPromptId};
    attribution = _FakeAttributionRepository();
    logged = [];
    deliveryResult = AnalyticsDeliveryResult.acceptedBySdk;
    when(() => profiles.computer).thenAnswer((_) => computer.stream);
    when(() => analytics.stateStream).thenAnswer((_) => analyticsState.stream);
    when(() => sessions.acceptedMessages).thenAnswer((_) => acceptedMessages.stream);
    when(() => analytics.state).thenAnswer((_) => analyticsState.value);
    when(
      () => analytics.logEvent(
        event: any(named: "event"),
        occurredAtUtc: any(named: "occurredAtUtc"),
      ),
    ).thenAnswer((invocation) async {
      logged.add(invocation.namedArguments[#event] as ProductAnalyticsEvent);
      return deliveryResult;
    });
    createService = () {
      final created = SesoriFunnelAnalyticsService(
        attributionRepository: attribution,
        analyticsService: analytics,
        profileService: profiles,
        sessionRepository: sessions,
        store: store,
      )..start();
      addTearDown(created.dispose);
      return created;
    };
    service = createService();
    addTearDown(() async {
      await computer.close();
      await analyticsState.close();
      await acceptedMessages.close();
    });
  });

  ProductAnalyticsEvent step(SesoriFunnelMilestone milestone) =>
      ProductAnalyticsEvent.sesoriFunnelStep(milestone: milestone);

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test("reports the first agent and the first completed agent work once each, from Sesori's state", () async {
    computer.add(_ready(profile: _profile()));
    await settle();
    expect(logged, isEmpty);

    computer.add(_ready(profile: _profile(agentCount: 1)));
    await settle();
    computer.add(_ready(profile: _profile(agentCount: 2, hasCompletedAgentWork: true)));
    await settle();
    computer.add(_ready(profile: _profile(agentCount: 2, hasCompletedAgentWork: true)));
    await settle();

    expect(logged, [
      step(SesoriFunnelMilestone.firstAgentCreated),
      step(SesoriFunnelMilestone.firstAgentWorkCompleted),
    ]);
    expect(store.reported, {SesoriFunnelMilestone.firstAgentCreated, SesoriFunnelMilestone.firstAgentWorkCompleted});
  });

  test("reports nothing this installation already reported", () async {
    store.reported.add(SesoriFunnelMilestone.firstAgentCreated);
    computer.add(_ready(profile: _profile(agentCount: 1)));
    await settle();
    expect(logged, isEmpty);
  });

  test("counts only messages accepted in Sesori's chat", () async {
    computer.add(_ready(profile: _profile()));
    await settle();
    acceptedMessages.add((sessionId: "another-session", promptId: "p1"));
    await settle();
    expect(logged, isEmpty);

    acceptedMessages
      ..add((sessionId: _chatSessionId, promptId: "p2"))
      ..add((sessionId: _chatSessionId, promptId: "p3"));
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstMessageSent)]);
  });

  test("counts Sesori's finished reply to the user, not to its own notices", () async {
    computer.add(_ready(profile: _profile()));
    await settle();

    // The opening brief and its reply.
    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _assistant(sender: MessageSender.sesori),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, isEmpty);

    // A reply still being written: the session is busy.
    final reply = [
      _assistant(sender: MessageSender.sesori),
      _assistant(sender: MessageSender.agent),
      _user(),
      _assistant(sender: MessageSender.agent),
    ];
    service.observeTranscript(sessionId: _chatSessionId, messages: reply, isIdle: false);
    await settle();
    expect(logged, isEmpty);

    // Another session's transcript doesn't count.
    service.observeTranscript(
      sessionId: "agent-session",
      messages: [
        _user(),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, isEmpty);
    expect(attribution.events, isEmpty);

    // The same reply once the session is idle, though no message carries a
    // completion time, as Claude Code's do not.
    service.observeTranscript(sessionId: _chatSessionId, messages: reply, isIdle: true);
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstReplyReceived)]);
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("counts a reply only once Sesori writes an answer, not at a step that only calls tools", () async {
    computer.add(_ready(profile: _profile()));
    await settle();

    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(),
        _assistant(sender: MessageSender.agent, text: ""),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, isEmpty);
    expect(attribution.events, isEmpty);

    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(),
        _assistant(sender: MessageSender.agent, text: ""),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstReplyReceived)]);
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("counts no reply in a turn that ended in an error, or that an empty user message started", () async {
    computer.add(_ready(profile: _profile()));
    await settle();

    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(),
        _error,
        _assistant(sender: MessageSender.agent),
        _user(text: ""),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, isEmpty);
    expect(attribution.events, isEmpty);

    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(),
        _error,
        _user(),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstReplyReceived)]);
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("counts no reply to another device's prompt after this installation's prompt failed", () async {
    computer.add(_ready(profile: _profile()));
    await settle();

    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(),
        _error,
        _user(promptId: "from-another-device"),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, isEmpty);
    expect(attribution.events, isEmpty);
  });

  test("counts a reply to a prompt sent to one profile after another profile's send", () async {
    store.sentPromptIds = {};
    await service.dispose();
    service = createService();
    computer.add(
      _ready(
        profile: _profile(),
        otherProfiles: [_profile(id: "home", chatSessionId: "home-chat")],
      ),
    );
    await settle();

    acceptedMessages
      ..add((sessionId: _chatSessionId, promptId: "to-work"))
      ..add((sessionId: "home-chat", promptId: "to-home"));
    await settle();
    expect(store.added, [
      (profileKey: "laptop/work", promptId: "to-work"),
      (profileKey: "laptop/home", promptId: "to-home"),
    ]);

    // The work chat answers its prompt; the home chat never answers.
    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(promptId: "to-work"),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstMessageSent), step(SesoriFunnelMilestone.firstReplyReceived)]);
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("looks again at a transcript seen before the sent prompts finished loading", () async {
    store.sentPromptIdsRead = Completer();
    await service.dispose();
    service = createService();
    computer.add(_ready(profile: _profile()));
    await settle();

    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, isEmpty);

    store.sentPromptIdsRead?.complete();
    await settle();
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstReplyReceived)]);
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("looks again at a transcript seen before Sesori first loaded", () async {
    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        _user(),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, isEmpty);

    computer.add(_ready(profile: _profile()));
    await settle();
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstReplyReceived)]);
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("offers activation's attribution at each sighting until the sink takes it", () async {
    computer.add(_ready(profile: _profile()));
    await settle();
    final reply = [_user(), _assistant(sender: MessageSender.agent)];

    attribution.result = AnalyticsDeliveryResult.failed;
    service.observeTranscript(sessionId: _chatSessionId, messages: reply, isIdle: true);
    await settle();
    attribution.result = AnalyticsDeliveryResult.acceptedBySdk;
    for (var i = 0; i < 2; i++) {
      service.observeTranscript(sessionId: _chatSessionId, messages: reply, isIdle: true);
      await settle();
    }

    expect(attribution.events, [AttributionEvent.sesoriFirstReply, AttributionEvent.sesoriFirstReply]);
    expect(logged, [step(SesoriFunnelMilestone.firstReplyReceived)]);
  });

  test("tries a milestone whose event was not taken again the next time product analytics becomes active", () async {
    deliveryResult = AnalyticsDeliveryResult.failed;
    computer.add(_ready(profile: _profile(agentCount: 1)));
    await settle();
    computer.add(_ready(profile: _profile(agentCount: 1)));
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstAgentCreated)]);
    expect(store.reported, isEmpty);

    deliveryResult = AnalyticsDeliveryResult.acceptedBySdk;
    analyticsState
      ..add(ProductAnalyticsState.initial)
      ..add(_active);
    await settle();
    await settle();

    expect(logged, [step(SesoriFunnelMilestone.firstAgentCreated), step(SesoriFunnelMilestone.firstAgentCreated)]);
    expect(store.reported, {SesoriFunnelMilestone.firstAgentCreated});
  });

  test("counts only a reply after the message this installation sent, not older history", () async {
    store.sentPromptIds = {};
    await service.dispose();
    service = createService();
    computer.add(_ready(profile: _profile()));
    await settle();
    // History from before this installation: an earlier prompt and its answer.
    final history = [
      _user(promptId: "older"),
      _assistant(sender: MessageSender.agent),
    ];

    service.observeTranscript(sessionId: _chatSessionId, messages: history, isIdle: true);
    await settle();
    expect(logged, isEmpty);

    acceptedMessages.add((sessionId: _chatSessionId, promptId: _sentPromptId));
    await settle();
    expect(store.added, [(profileKey: "laptop/work", promptId: _sentPromptId)]);

    // The new prompt is still unanswered: the old answer doesn't count.
    service.observeTranscript(sessionId: _chatSessionId, messages: [...history, _user()], isIdle: true);
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstMessageSent)]);
    expect(attribution.events, isEmpty);

    service.observeTranscript(
      sessionId: _chatSessionId,
      messages: [
        ...history,
        _user(),
        _assistant(sender: MessageSender.agent),
      ],
      isIdle: true,
    );
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstMessageSent), step(SesoriFunnelMilestone.firstReplyReceived)]);
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });

  test("stores a milestone only once its event is taken, sending it with the time it was seen", () async {
    // Seen while the preference is still unknown: nothing is sent or stored,
    // so a restart before analytics turns active loses nothing.
    analyticsState.add(ProductAnalyticsState.initial);
    computer.add(_ready(profile: _profile(agentCount: 1)));
    await settle();
    expect(logged, isEmpty);
    expect(store.reported, isEmpty);

    analyticsState.add(_active);
    await settle();
    await settle();
    expect(logged, [step(SesoriFunnelMilestone.firstAgentCreated)]);
    expect(store.reported, {SesoriFunnelMilestone.firstAgentCreated});
  });

  test("offers no attribution, and stops scanning, while the attribution sink is not ready", () async {
    attribution.isReady = false;
    computer.add(_ready(profile: _profile()));
    await settle();
    final reply = [_user(), _assistant(sender: MessageSender.agent)];
    for (var i = 0; i < 3; i++) {
      service.observeTranscript(sessionId: _chatSessionId, messages: reply, isIdle: true);
      await settle();
    }
    expect(attribution.events, isEmpty);
    expect(logged, [step(SesoriFunnelMilestone.firstReplyReceived)]);

    attribution.isReady = true;
    service.observeTranscript(sessionId: _chatSessionId, messages: reply, isIdle: true);
    await settle();
    expect(attribution.events, [AttributionEvent.sesoriFirstReply]);
  });
}
