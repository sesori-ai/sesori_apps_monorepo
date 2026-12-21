import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockOmnioRepository() extends Mock implements OmnioRepository;

void main() {
  late _MockOmnioRepository repository;
  late StreamController<bool> switchChanges;

  setUp(() {
    repository = _MockOmnioRepository();
    switchChanges = StreamController<bool>();
    when(() => repository.watchEnabled()).thenAnswer((_) => switchChanges.stream);
  });

  OmnioVoiceSwitchCubit build() {
    final cubit = OmnioVoiceSwitchCubit(repository: repository);
    addTearDown(cubit.close);
    return cubit;
  }

  test("stays hidden for an account the server does not allow", () async {
    when(() => repository.isAllowed()).thenAnswer((_) async => false);
    final cubit = build();
    expect(cubit.state, isA<OmnioVoiceSwitchChecking>());

    await pumpEventQueue();

    expect(cubit.state, isA<OmnioVoiceSwitchHidden>());
    verifyNever(() => repository.watchEnabled());
  });

  test("shows an allowed account's switch and follows its changes", () async {
    when(() => repository.isAllowed()).thenAnswer((_) async => true);
    final cubit = build();

    switchChanges.add(false);
    await pumpEventQueue();
    expect(cubit.state, isA<OmnioVoiceSwitchShown>().having((state) => state.enabled, "enabled", isFalse));

    switchChanges.add(true);
    await pumpEventQueue();
    expect(cubit.state, isA<OmnioVoiceSwitchShown>().having((state) => state.enabled, "enabled", isTrue));
  });
}
