import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockApi() extends Mock implements RestartImpactApi;

const _computer = OnlyComputer(bridgeId: "br_1");

const _impact = RestartImpact(
  commandCount: 1,
  commandNames: ["npm run dev"],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

void main() {
  late _MockApi api;
  late RestartImpactRepository repository;

  setUp(() {
    api = _MockApi();
    repository = RestartImpactRepository(api: api);
  });

  test("passes on what the bridge says a restart stops", () async {
    when(() => api.getImpact(computer: _computer)).thenAnswer((_) async => ApiResponse.success(_impact));
    expect(await repository.read(computer: _computer), _impact);
  });

  for (final (bridge, status) in [("an older bridge", 404), ("a bridge with a harness that didn't answer", 503)]) {
    test("$bridge doesn't know", () async {
      when(() => api.getImpact(computer: _computer)).thenAnswer(
        (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: status, rawErrorString: null)),
      );
      expect(await repository.read(computer: _computer), isNull);
    });
  }

  test("a bridge that takes too long counts as not knowing", () {
    fakeAsync((async) {
      when(() => api.getImpact(computer: _computer)).thenAnswer((_) => Completer<ApiResponse<RestartImpact>>().future);
      var answered = false;
      unawaited(repository.read(computer: _computer).then((impact) => answered = impact == null));
      async.elapse(RestartImpactRepository.timeout);
      expect(answered, isTrue);
    });
  });

  test("only what can be lost needs a warning, not a running turn", () {
    final nothing = _impact.copyWith(commandCount: 0, commandNames: []);
    expect(nothing.copyWith(agentTurnRunning: true).stopsNothing, isTrue);
    for (final lost in [
      _impact,
      nothing.copyWith(subAgentCount: 1),
      nothing.copyWith(requestCount: 1),
      nothing.copyWith(secretCount: 1),
      nothing.copyWith(scheduledJobCount: 1),
      nothing.copyWith(unseenPluginIds: ["cursor"]),
    ]) {
      expect(lost.stopsNothing, isFalse, reason: "$lost");
    }
  });
}
