import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockRepository() extends Mock implements SesoriOpeningRepository;

void main() {
  late _MockRepository repository;
  late StreamController<String> doneSessions;

  setUp(() {
    repository = _MockRepository();
    doneSessions = StreamController<String>.broadcast();
    addTearDown(doneSessions.close);
    when(() => repository.doneSessions).thenAnswer((_) => doneSessions.stream);
    when(() => repository.isDone(sessionId: "ses-1")).thenAnswer((_) async => true);
    when(() => repository.isDone(sessionId: "ses-2")).thenAnswer((_) async => false);
  });

  test("knows no chat until it reads one", () async {
    final cubit = SesoriOpeningFlagsCubit(repository: repository);
    expect(cubit.state, isEmpty);
    await cubit.close();
  });

  test("keeps each chat's flag once read", () async {
    final cubit = SesoriOpeningFlagsCubit(repository: repository);

    await cubit.read(sessionId: "ses-1");
    await cubit.read(sessionId: "ses-2");

    expect(cubit.state, {"ses-1": true, "ses-2": false});
    await cubit.close();
  });

  test("a chat the user acts in reads as done, and a later read never undoes it", () async {
    final read = Completer<bool>();
    when(() => repository.isDone(sessionId: "ses-2")).thenAnswer((_) => read.future);
    final cubit = SesoriOpeningFlagsCubit(repository: repository);
    final reading = cubit.read(sessionId: "ses-2");

    doneSessions.add("ses-2");
    await pumpEventQueue();
    read.complete(false);
    await reading;

    expect(cubit.state, {"ses-2": true});
    await cubit.close();
  });

  test("reads each chat only once, even while a read is in flight", () async {
    final cubit = SesoriOpeningFlagsCubit(repository: repository);

    await Future.wait([cubit.read(sessionId: "ses-1"), cubit.read(sessionId: "ses-1")]);
    await cubit.read(sessionId: "ses-1");

    verify(() => repository.isDone(sessionId: "ses-1")).called(1);
    await cubit.close();
  });
}
