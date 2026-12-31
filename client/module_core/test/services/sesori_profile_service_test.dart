import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriRepository() extends Mock implements SesoriRepository;

class _MockInboxRepository() extends Mock implements InboxRepository;

class _MemoryPersister() extends Fake implements PersisterRepository {
  final values = <String, String>{};

  /// When set, writes land only once it completes, like a slow disk.
  Completer<void>? writeGate;

  /// When true, reads fail, like a broken disk.
  bool readsFail = false;

  @override
  Future<String?> readString({required StringPersistenceKey key}) async {
    if (readsFail) throw StateError("disk read failed");
    return values[key.storageKey];
  }

  @override
  Future<void> writeString({required StringPersistenceKey key, required String value}) async {
    await writeGate?.future;
    values[key.storageKey] = value;
  }
}

const _harness = SesoriEligibleHarness(
  pluginId: "claude-code",
  name: "Claude Code",
  available: true,
  unavailableReason: null,
);

SesoriProfileSummary _profile({required String id}) => SesoriProfileSummary(
  id: id,
  name: "Profile $id",
  pluginId: "claude-code",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "scratch",
    sessionNumber: 1,
    sessionId: "orchestrator-$id",
  ),
);

SesoriState _sesori({required List<String> profileIds}) => SesoriState(
  profiles: [for (final id in profileIds) _profile(id: id)],
  eligibleHarnesses: const [_harness],
);

ServerConnectionConfig _config({required String? bridgeId}) =>
    ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: bridgeId);

ConnectionStatus _connected({required String bridgeId, String version = "2.0.0"}) => ConnectionStatus.connected(
  config: _config(bridgeId: bridgeId),
  health: HealthResponse(healthy: true, version: version, filesystemAccessDegraded: false, bridgeKind: BridgeKind.cli),
);

ConnectionStatus _reconnecting({required String bridgeId}) =>
    ConnectionStatus.reconnecting(config: _config(bridgeId: bridgeId));

/// Matches a ready computer that lists exactly [profileIds], in order.
Matcher _listing({required List<String> profileIds}) => isA<SesoriComputerReady>().having(
  (ready) => ready.sesori.profiles.map((profile) => profile.id),
  "profile ids",
  profileIds,
);

SesoriProfileAddAttempt _attempt({required String name, required String pluginId}) =>
    SesoriProfileAddAttempt(profileName: name, pluginId: pluginId);

final _sesoriA = _sesori(profileIds: ["a1", "a2"]);
final _sesoriB = _sesori(profileIds: ["b1", "b2"]);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late MockConnectionService connectionService;
  late BehaviorSubject<ConnectionStatus> status;
  late StreamController<SseEvent> events;
  late _MockSesoriRepository repository;
  late _MemoryPersister persister;
  late Map<String, SesoriState> sesoriByBridge;

  /// When set, loads answer only once it completes, with the state then.
  Completer<void>? loadGate;

  SesoriProfileService createService() {
    final service = SesoriProfileService(
      connectionService: connectionService,
      repository: repository,
      openProfileStore: OpenSesoriProfileStore(persister: persister),
    );
    addTearDown(service.onDispose);
    return service;
  }

  Future<void> switchTo({required String bridgeId}) async {
    status.add(_reconnecting(bridgeId: bridgeId));
    await pumpEventQueue();
    status.add(_connected(bridgeId: bridgeId));
    await pumpEventQueue();
  }

  setUp(() {
    connectionService = MockConnectionService();
    status = BehaviorSubject.seeded(const ConnectionStatus.disconnected());
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => connectionService.currentStatus).thenAnswer((_) => status.value);
    events = StreamController.broadcast();
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    repository = _MockSesoriRepository();
    persister = _MemoryPersister();
    sesoriByBridge = {"computer-a": _sesoriA, "computer-b": _sesoriB};
    loadGate = null;
    when(() => repository.loadState()).thenAnswer((_) async {
      await loadGate?.future;
      return ApiResponse.success(sesoriByBridge[status.value.targetBridgeId] ?? _sesori(profileIds: []));
    });
  });

  tearDown(() async {
    await status.close();
    await events.close();
  });

  group("profiles changed elsewhere", () {
    test("reloads and lists a profile another surface added", () async {
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      expect(service.computer.value, _listing(profileIds: ["a1", "a2"]));

      sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      await pumpEventQueue();

      expect(service.computer.value, _listing(profileIds: ["a1", "a2", "a3"]));
      // The open profile stays the one the user had open.
      expect(service.selection.value?.profileId, "a1");
      verify(() => repository.loadState()).called(2);
    });

    test("shows the added profile in the profile switcher", () async {
      final service = createService();
      final inboxRepository = _MockInboxRepository();
      when(() => inboxRepository.countChanges).thenAnswer((_) => const Stream.empty());
      final cubit = ProfileSwitcherCubit(
        profileService: service,
        inboxRepository: inboxRepository,
        connectionService: connectionService,
      );
      addTearDown(cubit.close);
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      await pumpEventQueue();

      expect(
        cubit.state,
        isA<ProfileSwitcherReady>().having(
          (ready) => ready.profiles.map((profile) => profile.id),
          "profile ids",
          ["a1", "a2", "a3"],
        ),
      );
    });

    test("keeps the restored open profile when storage fails during the reload", () async {
      await OpenSesoriProfileStore(persister: persister).write(bridgeId: "computer-a", profileId: "a2");
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      expect(service.selection.value?.profileId, "a2");

      persister.readsFail = true;
      sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      await pumpEventQueue();

      expect(service.computer.value, _listing(profileIds: ["a1", "a2", "a3"]));
      expect(service.selection.value?.profileId, "a2");
    });

    test("loads again when a local add drops a reload that lists a profile added elsewhere", () async {
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      when(
        () => repository.addProfile(
          profileName: "Profile a4",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(_profile(id: "a4")));

      final gate = Completer<void>();
      loadGate = gate;
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      await pumpEventQueue();
      await service.addProfile(
        attempt: _attempt(name: "Profile a4", pluginId: "claude-code"),
      );
      expect(service.computer.value, _listing(profileIds: ["a1", "a2", "a4"]));

      sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3", "a4"]);
      gate.complete();
      await pumpEventQueue();

      expect(service.computer.value, _listing(profileIds: ["a1", "a2", "a3", "a4"]));
      expect(service.selection.value?.profileId, "a4");
    });

    for (final profileIds in [
      <String>[],
      ["a1"],
    ]) {
      test("reloads when a listed harness's check ends, with profiles $profileIds", () async {
        SesoriState listing({required SesoriEligibleHarness harness}) =>
            _sesori(profileIds: profileIds).copyWith(eligibleHarnesses: [harness]);
        const changed = SesoriSseEvent.pluginManagementChanged(snapshotToken: "next");
        sesoriByBridge["computer-a"] = listing(
          harness: _harness.copyWith(available: false, unavailableReason: SesoriHarnessUnavailableReason.checking),
        );
        final service = createService();
        status.add(_connected(bridgeId: "computer-a"));
        await pumpEventQueue();

        sesoriByBridge["computer-a"] = listing(harness: _harness);
        events.add(SseEvent(data: changed));
        await pumpEventQueue();

        final harnesses = switch (service.computer.value) {
          SesoriComputerNotSetUp(:final eligibleHarnesses) => eligibleHarnesses,
          SesoriComputerReady(:final sesori) => sesori.eligibleHarnesses,
          final other => fail("Unexpected $other"),
        };
        expect(harnesses, [_harness]);

        // Nothing is being checked any more, so the next change loads nothing
        // once Sesori is set up.
        events.add(SseEvent(data: changed));
        await pumpEventQueue();
        verify(() => repository.loadState()).called(profileIds.isEmpty ? 3 : 2);
      });
    }

    test("offers a harness on the first run that the bridge lists only after its check", () async {
      sesoriByBridge["computer-a"] = _sesori(profileIds: []).copyWith(eligibleHarnesses: []);
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      sesoriByBridge["computer-a"] = _sesori(profileIds: []).copyWith(eligibleHarnesses: [_harness]);
      events.add(SseEvent(data: const SesoriSseEvent.pluginManagementChanged(snapshotToken: "next")));
      await pumpEventQueue();

      expect(
        service.computer.value,
        isA<SesoriComputerNotSetUp>().having((state) => state.eligibleHarnesses, "eligibleHarnesses", [_harness]),
      );
    });

    test("reloads once when a harness's check ends while the first load is still on its way", () async {
      const changed = SesoriSseEvent.pluginManagementChanged(snapshotToken: "next");
      final checking = _sesori(profileIds: []).copyWith(
        eligibleHarnesses: [
          _harness.copyWith(available: false, unavailableReason: SesoriHarnessUnavailableReason.checking),
        ],
      );
      final checked = _sesori(profileIds: []).copyWith(eligibleHarnesses: [_harness]);
      final firstLoad = Completer<ApiResponse<SesoriState>>();
      final answers = [firstLoad.future, Future.value(ApiResponse.success(checked))];
      when(() => repository.loadState()).thenAnswer((_) => answers.removeAt(0));
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      events.add(SseEvent(data: changed));
      await pumpEventQueue();
      firstLoad.complete(ApiResponse.success(checking));
      await pumpEventQueue();

      expect(
        service.computer.value,
        isA<SesoriComputerNotSetUp>().having((state) => state.eligibleHarnesses, "eligibleHarnesses", [_harness]),
      );
      // A third load would find no answer.
      verify(() => repository.loadState()).called(2);
    });

    test("does not reload on other events", () async {
      createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      events.add(SseEvent(data: const SesoriSseEvent.scheduledTasksChanged()));
      await pumpEventQueue();

      verify(() => repository.loadState()).called(1);
    });
  });

  group("version gate", () {
    test("asks to update a bridge older than 2.0.0 without loading Sesori", () async {
      final service = createService();

      status.add(_connected(bridgeId: "computer-a", version: "1.17.0"));
      await pumpEventQueue();

      expect(
        service.computer.value,
        const SesoriComputerState.bridgeOutdated(
          bridgeId: "computer-a",
          bridgeVersion: "1.17.0",
          bridgeKind: BridgeKind.cli,
        ),
      );
      expect(service.selection.value, isNull);
      verifyNever(() => repository.loadState());
    });

    test("lets an internal 2.0 build through, which semver orders before 2.0.0", () async {
      final service = createService();

      status.add(_connected(bridgeId: "computer-a", version: "2.0.0-internal.1400"));
      await pumpEventQueue();

      expect(service.computer.value, isA<SesoriComputerReady>());
    });

    test("treats a version it cannot read as too old", () async {
      final service = createService();

      status.add(_connected(bridgeId: "computer-a", version: "dev"));
      await pumpEventQueue();

      expect(service.computer.value, isA<SesoriComputerBridgeOutdated>());
    });

    test("loads Sesori once the same computer reconnects after its bridge updated", () async {
      final service = createService();
      status.add(_connected(bridgeId: "computer-a", version: "1.17.0"));
      await pumpEventQueue();

      status.add(_connected(bridgeId: "computer-a", version: "2.0.0"));
      await pumpEventQueue();

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a1"));
    });
  });

  group("open profile", () {
    test("opens the oldest profile on a computer with no remembered one", () async {
      final service = createService();

      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      expect(
        service.computer.value,
        SesoriComputerState.ready(
          bridgeId: "computer-a",
          sesori: _sesoriA,
          openProfile: _profile(id: "a1"),
        ),
      );
      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a1"));
    });

    test("offers the first run on a computer without profiles", () async {
      sesoriByBridge["computer-a"] = _sesori(profileIds: []);
      final service = createService();

      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      expect(
        service.computer.value,
        const SesoriComputerState.notSetUp(bridgeId: "computer-a", eligibleHarnesses: [_harness]),
      );
      expect(service.selection.value, isNull);
    });

    test("remembers the open profile per computer across switches", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      await service.select(profileId: "a2");

      status.add(_reconnecting(bridgeId: "computer-b"));
      await pumpEventQueue();
      expect(service.computer.value, const SesoriComputerState.pending());
      expect(service.selection.value, isNull);

      status.add(_connected(bridgeId: "computer-b"));
      await pumpEventQueue();
      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-b", profileId: "b1"));

      await switchTo(bridgeId: "computer-a");
      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a2"));
    });

    test("remembers the open profile across app restarts", () async {
      final first = createService();
      await switchTo(bridgeId: "computer-a");
      await first.select(profileId: "a2");

      final second = createService();
      await pumpEventQueue();

      expect(second.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a2"));
    });

    test("opens the oldest profile when the remembered one is gone", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      await service.select(profileId: "a2");

      sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1"]);
      await service.refresh();

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a1"));
    });

    test("ignores a profile the computer does not have", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");

      await service.select(profileId: "b1");

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a1"));
      expect(persister.values, isEmpty);
    });
  });

  group("connection changes", () {
    test("keeps the state while reconnecting to the same computer", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      final selections = <SesoriProfileSelection?>[];
      final subscription = service.selection.skip(1).listen(selections.add);
      addTearDown(subscription.cancel);

      status.add(_reconnecting(bridgeId: "computer-a"));
      await pumpEventQueue();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      expect(service.computer.value, isA<SesoriComputerReady>());
      expect(selections, isEmpty);
    });

    test("forgets the computer on disconnect", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");

      status.add(const ConnectionStatus.disconnected());
      await pumpEventQueue();

      expect(service.computer.value, const SesoriComputerState.pending());
      expect(service.selection.value, isNull);
    });

    test("drops an older answer that a reconnect to the same computer superseded", () async {
      final older = Completer<ApiResponse<SesoriState>>();
      when(() => repository.loadState()).thenAnswer((_) => older.future);
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      final newer = _sesori(profileIds: ["a1", "a2", "a3"]);
      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.success(newer));
      await switchTo(bridgeId: "computer-a");
      older.complete(ApiResponse.success(_sesoriA));
      await pumpEventQueue();

      expect(service.computer.value, isA<SesoriComputerReady>().having((ready) => ready.sesori, "sesori", newer));
    });

    test("keeps a profile chosen this run while its write is still landing", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      persister.writeGate = Completer<void>();
      unawaited(service.select(profileId: "a2"));

      await switchTo(bridgeId: "computer-b");
      await switchTo(bridgeId: "computer-a");

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a2"));
      persister.writeGate?.complete();
    });

    test("drops a slow answer from a computer the app switched away from", () async {
      final answer = Completer<ApiResponse<SesoriState>>();
      when(() => repository.loadState()).thenAnswer((_) => answer.future);
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      status.add(_reconnecting(bridgeId: "computer-b"));
      answer.complete(ApiResponse.success(_sesoriA));
      await pumpEventQueue();

      expect(service.computer.value, const SesoriComputerState.pending());
      expect(service.selection.value, isNull);
    });
  });

  group("load failures", () {
    test("reports a failed first load and recovers on refresh", () async {
      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final service = createService();
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      expect(service.computer.value, const SesoriComputerState.loadFailed(bridgeId: "computer-a"));

      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.success(_sesoriA));
      await service.refresh();

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a1"));
    });

    test("keeps the loaded Sesori when a reload fails", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      var loads = 0;
      service.loads.listen((_) => loads++);

      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      await service.refresh();
      await pumpEventQueue();

      expect(service.computer.value, isA<SesoriComputerReady>());
      expect(loads, 0);

      // An answer that changes nothing is a load too.
      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.success(_sesoriA));
      await service.refresh();
      await pumpEventQueue();
      expect(loads, 1);
    });
  });

  group("setUp", () {
    test("opens the new profile when setup succeeds", () async {
      sesoriByBridge["computer-a"] = _sesori(profileIds: []);
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.setUp(
          profileName: "Main",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(_sesori(profileIds: ["main"])));

      final response = await service.setUp(profileName: "Main", pluginId: "claude-code");

      expect(response, isA<SuccessResponse<SesoriState>>());
      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "main"));
    });

    for (final succeeds in [true, false]) {
      test("a change during a running setup does not end it early, succeeds: $succeeds", () async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: []);
        final service = createService();
        await switchTo(bridgeId: "computer-a");
        final answer = Completer<ApiResponse<SesoriState>>();
        when(
          () => repository.setUp(
            profileName: "Main",
            pluginId: "claude-code",
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) => answer.future);
        final setUp = service.setUp(profileName: "Main", pluginId: "claude-code");

        // The bridge lists the profile before its chat exists.
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["main"]);
        events
          ..add(SseEvent(data: const SesoriSseEvent.pluginManagementChanged(snapshotToken: "next")))
          ..add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
        await pumpEventQueue();
        expect(service.computer.value, isA<SesoriComputerNotSetUp>());
        verify(() => repository.loadState()).called(1);

        answer.complete(
          succeeds
              ? ApiResponse.success(_sesori(profileIds: ["main"]))
              : ApiResponse.error(ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null)),
        );
        await setUp;

        expect(service.computer.value, isA<SesoriComputerReady>());
        // Only a failed setup loads what it skipped.
        succeeds ? verifyNever(() => repository.loadState()) : verify(() => repository.loadState()).called(1);
      });
    }

    test("returns a refusal and keeps the first run", () async {
      sesoriByBridge["computer-a"] = _sesori(profileIds: []);
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      final refusal = ApiResponse<SesoriState>.error(ApiError.nonSuccessCode(errorCode: 409, rawErrorString: null));
      when(
        () => repository.setUp(
          profileName: "Main",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => refusal);

      final response = await service.setUp(profileName: "Main", pluginId: "claude-code");

      expect(response, refusal);
      expect(service.computer.value, isA<SesoriComputerNotSetUp>());
    });

    test("reloads after a failure, opening a profile the bridge kept", () async {
      sesoriByBridge["computer-a"] = _sesori(profileIds: []);
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.setUp(
          profileName: "Main",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["main"]);
        return ApiResponse.error(ApiError.generic());
      });

      await service.setUp(profileName: "Main", pluginId: "claude-code");

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "main"));
    });
  });

  group("addProfile", () {
    test("lists and opens the new profile, and remembers it", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.addProfile(
          profileName: "Game idea",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(_profile(id: "a3")));

      final response = await service.addProfile(
        attempt: _attempt(name: "Game idea", pluginId: "claude-code"),
      );

      expect(response, isA<SuccessResponse<SesoriProfileSummary>>());
      expect(service.computer.value, _listing(profileIds: ["a1", "a2", "a3"]));
      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a3"));
      expect(await OpenSesoriProfileStore(persister: persister).read(bridgeId: "computer-a"), "a3");
    });

    test("replaces a listing of the new profile that a reload during the add brought", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.addProfile(
          profileName: "Game idea",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        await service.refresh();
        return ApiResponse.success(_profile(id: "a3"));
      });

      await service.addProfile(
        attempt: _attempt(name: "Game idea", pluginId: "claude-code"),
      );

      expect(service.computer.value, _listing(profileIds: ["a1", "a2", "a3"]));
    });

    test("opens a profile the bridge kept from a failed add, so a retry adds no second one", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      final failure = ApiResponse<SesoriProfileSummary>.error(
        ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null),
      );
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        return failure;
      });

      final response = await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );

      expect(response, ApiResponse.success(_profile(id: "a3")));
      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a3"));
    });

    test("reloads after a failure and returns it when no new profile has that name", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      final failure = ApiResponse<SesoriProfileSummary>.error(
        ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null),
      );
      when(
        () => repository.addProfile(
          profileName: "Game idea",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        return failure;
      });

      final response = await service.addProfile(
        attempt: _attempt(name: "Game idea", pluginId: "claude-code"),
      );

      expect(response, failure);
      expect(service.computer.value, _listing(profileIds: ["a1", "a2", "a3"]));
      expect(service.selection.value?.profileId, "a1");
    });

    test("opens the kept profile once the connection that dropped before the answer is back", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      final kept = <SesoriKeptProfileAdd>[];
      service.keptProfileAdds.listen(kept.add);
      final dropped = ApiResponse<SesoriProfileSummary>.error(ApiError.generic());
      when(
        () => repository.addProfile(
          profileName: " Profile a3 ",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        // The bridge stores the profile, but the connection drops before
        // its answer arrives.
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        status.add(_reconnecting(bridgeId: "computer-a"));
        await pumpEventQueue();
        return dropped;
      });

      final response = await service.addProfile(
        attempt: _attempt(name: " Profile a3 ", pluginId: "claude-code"),
      );

      expect(response, dropped);
      expect(service.selection.value?.profileId, "a1");
      expect(kept, isEmpty);

      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a3"));
      expect(await OpenSesoriProfileStore(persister: persister).read(bridgeId: "computer-a"), "a3");
      expect([for (final add in kept) add.profile], [_profile(id: "a3")]);
    });

    /// Adds "Profile a3" on computer-a, where the bridge stores it but the
    /// connection drops before its answer.
    Future<void> dropAddOnA({required SesoriProfileService service}) async {
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        status.add(_reconnecting(bridgeId: "computer-a"));
        await pumpEventQueue();
        return ApiResponse.error(ApiError.generic());
      });
      await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );
    }

    test("refuses a retry before a load has shown whether the bridge kept the add, then opens it", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      await dropAddOnA(service: service);

      final retry = await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );

      expect(retry, isA<ErrorResponse<SesoriProfileSummary>>());
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      expect(service.selection.value?.profileId, "a3");
      verify(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("adds nothing again when the retry's reload fails", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      await dropAddOnA(service: service);
      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      final retry = await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );

      expect(retry, isA<ErrorResponse<SesoriProfileSummary>>());
      verify(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("adds again once the retry's reload shows the bridge kept nothing", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        status.add(_reconnecting(bridgeId: "computer-a"));
        await pumpEventQueue();
        return ApiResponse.error(ApiError.generic());
      });
      await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );
      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.success(_sesoriA));

      await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );

      verify(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).called(2);
    });

    for (final (label, lookup) in [
      ("fails", ApiResponse<SesoriState>.error(ApiError.generic())),
      ("does not list the profile", ApiResponse.success(_sesoriA)),
    ]) {
      test("adds nothing when the screen closes while the retry's reload $label", () async {
        final service = createService();
        await switchTo(bridgeId: "computer-a");
        final kept = <SesoriKeptProfileAdd>[];
        service.keptProfileAdds.listen(kept.add);
        when(
          () => repository.addProfile(
            profileName: "Profile a3",
            pluginId: "claude-code",
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async {
          status.add(_reconnecting(bridgeId: "computer-a"));
          await pumpEventQueue();
          return ApiResponse.error(ApiError.generic());
        });
        await service.addProfile(
          attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
        );
        when(() => repository.loadState()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        status.add(_connected(bridgeId: "computer-a"));
        await pumpEventQueue();
        final heldLoad = Completer<ApiResponse<SesoriState>>();
        when(() => repository.loadState()).thenAnswer((_) => heldLoad.future);

        final attempt = _attempt(name: "Profile a3", pluginId: "claude-code");
        final retrying = service.addProfile(attempt: attempt);
        await pumpEventQueue();
        service.forgetAdd(attempt: attempt);
        heldLoad.complete(lookup);

        expect(await retrying, isA<ErrorResponse<SesoriProfileSummary>>());
        verify(
          () => repository.addProfile(
            profileName: "Profile a3",
            pluginId: "claude-code",
            computer: any(named: "computer"),
          ),
        ).called(1);
        // The add stays forgotten: a profile with that name showing up later
        // does not open in its name.
        when(() => repository.loadState()).thenAnswer(
          (_) async => ApiResponse.success(_sesori(profileIds: ["a1", "a2", "a3"])),
        );
        await service.refresh();
        expect(service.selection.value?.profileId, "a1");
        expect(kept, isEmpty);
      });
    }

    test("sends no retry to the computer the app switched to during its reload", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      await dropAddOnA(service: service);
      final heldLoad = Completer<ApiResponse<SesoriState>>();
      when(() => repository.loadState()).thenAnswer((_) => heldLoad.future);
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      final retrying = service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );
      when(() => repository.loadState()).thenAnswer(
        (_) async => ApiResponse.success(sesoriByBridge[status.value.targetBridgeId] ?? _sesori(profileIds: [])),
      );
      await switchTo(bridgeId: "computer-b");
      heldLoad.complete(ApiResponse.success(_sesori(profileIds: ["a1", "a2"])));

      expect(await retrying, isA<ErrorResponse<SesoriProfileSummary>>());
      verify(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("ignores a superseded load that lists the kept profile, and opens it on the current one", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      final kept = <SesoriKeptProfileAdd>[];
      service.keptProfileAdds.listen(kept.add);
      await dropAddOnA(service: service);
      final heldLoad = Completer<ApiResponse<SesoriState>>();
      when(() => repository.loadState()).thenAnswer((_) => heldLoad.future);
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      when(() => repository.loadState()).thenAnswer(
        (_) async => ApiResponse.success(sesoriByBridge[status.value.targetBridgeId] ?? _sesori(profileIds: [])),
      );
      await switchTo(bridgeId: "computer-b");

      heldLoad.complete(ApiResponse.success(sesoriByBridge["computer-a"] ?? _sesori(profileIds: [])));
      await pumpEventQueue();

      expect(kept, isEmpty);
      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-b", profileId: "b1"));

      await switchTo(bridgeId: "computer-a");

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a3"));
      expect([for (final add in kept) add.profile.id], ["a3"]);
    });

    test("opens a profile added while the app switched computers once it is back there", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        await switchTo(bridgeId: "computer-b");
        return ApiResponse.success(_profile(id: "a3"));
      });
      await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );
      expect(service.selection.value?.bridgeId, "computer-b");

      await switchTo(bridgeId: "computer-a");

      expect(service.selection.value, const SesoriProfileSelection(bridgeId: "computer-a", profileId: "a3"));
    });

    test("answers a retry with the kept profile even after it opened", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        status.add(_reconnecting(bridgeId: "computer-a"));
        await pumpEventQueue();
        return ApiResponse.error(ApiError.generic());
      });
      await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();
      await service.select(profileId: "a1");

      final retry = await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );

      expect(retry, ApiResponse.success(_profile(id: "a3")));
      expect(service.selection.value?.profileId, "a3");
      verify(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("forgets a refused add, so a same-named profile made elsewhere later does not open", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 409, rawErrorString: null)),
      );
      await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );

      // Another device adds a profile with that name and harness.
      sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
      await service.refresh();

      expect(service.selection.value?.profileId, "a1");
    });

    test("forgets a dropped add once the load after the reconnect does not list it", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        status.add(_reconnecting(bridgeId: "computer-a"));
        await pumpEventQueue();
        return ApiResponse.error(ApiError.generic());
      });
      await service.addProfile(
        attempt: _attempt(name: "Profile a3", pluginId: "claude-code"),
      );
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
      await service.refresh();

      expect(service.selection.value?.profileId, "a1");
    });

    test("forgets an add whose screen closed", () async {
      final service = createService();
      await switchTo(bridgeId: "computer-a");
      final attempt = _attempt(name: "Profile a3", pluginId: "claude-code");
      when(
        () => repository.addProfile(
          profileName: "Profile a3",
          pluginId: "claude-code",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        sesoriByBridge["computer-a"] = _sesori(profileIds: ["a1", "a2", "a3"]);
        status.add(_reconnecting(bridgeId: "computer-a"));
        await pumpEventQueue();
        return ApiResponse.error(ApiError.generic());
      });
      await service.addProfile(attempt: attempt);

      service.forgetAdd(attempt: attempt);
      status.add(_connected(bridgeId: "computer-a"));
      await pumpEventQueue();

      expect(service.selection.value?.profileId, "a1");
    });
  });
}
