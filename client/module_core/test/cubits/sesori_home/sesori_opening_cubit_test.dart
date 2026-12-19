import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockRepository() extends Mock implements SesoriOpeningRepository;

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
    when(() => repository.markDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async {});
  });

  test("starts unknown, then opens for a chat the user has not acted in", () async {
    when(() => repository.isDone(sessionId: "ses-1")).thenAnswer((_) async => false);
    final cubit = SesoriOpeningCubit(repository: repository, sessionId: "ses-1");
    expect(cubit.state, SesoriOpeningState.unknown);

    await pumpEventQueue();

    expect(cubit.state, SesoriOpeningState.opening);
    await cubit.close();
  });

  test("is done at once for a chat the user already acted in", () async {
    when(() => repository.isDone(sessionId: "ses-1")).thenAnswer((_) async => true);
    final cubit = SesoriOpeningCubit(repository: repository, sessionId: "ses-1");

    await pumpEventQueue();

    expect(cubit.state, SesoriOpeningState.done);
    await cubit.close();
  });

  test("markDone ends the opening and remembers it once", () async {
    when(() => repository.isDone(sessionId: "ses-1")).thenAnswer((_) async => false);
    final cubit = SesoriOpeningCubit(repository: repository, sessionId: "ses-1");
    await pumpEventQueue();

    await cubit.markDone();
    await cubit.markDone();

    expect(cubit.state, SesoriOpeningState.done);
    verify(() => repository.markDone(sessionId: "ses-1")).called(1);
    await cubit.close();
  });

  test("an action before the read finished is not undone by the read", () async {
    final read = Completer<bool>();
    when(() => repository.isDone(sessionId: "ses-1")).thenAnswer((_) => read.future);
    final cubit = SesoriOpeningCubit(repository: repository, sessionId: "ses-1");

    await cubit.markDone();
    read.complete(false);
    await pumpEventQueue();

    expect(cubit.state, SesoriOpeningState.done);
    await cubit.close();
  });
}
