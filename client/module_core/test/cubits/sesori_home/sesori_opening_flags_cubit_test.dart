import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockRepository() extends Mock implements SesoriOpeningRepository;

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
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

  test("reads each chat only once, even while a read is in flight", () async {
    final cubit = SesoriOpeningFlagsCubit(repository: repository);

    await Future.wait([cubit.read(sessionId: "ses-1"), cubit.read(sessionId: "ses-1")]);
    await cubit.read(sessionId: "ses-1");

    verify(() => repository.isDone(sessionId: "ses-1")).called(1);
    await cubit.close();
  });
}
