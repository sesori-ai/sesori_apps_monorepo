import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:test/test.dart";

class _MockPersister() extends Mock implements PersisterRepository;

void main() {
  late _MockPersister storage;
  late NotificationAskRepository repository;

  setUp(() {
    storage = _MockPersister();
    repository = NotificationAskRepository(persister: storage);
  });

  test("reads and stores the flag under its key", () async {
    const key = BoolPreferenceKey.notificationPermissionAsked;
    when(() => storage.readBoolOrDefault(key: key, defaultValue: false)).thenAnswer((_) async => true);
    when(() => storage.writeBool(key: key, value: true)).thenAnswer((_) async {});

    expect(await repository.wasAsked(), isTrue);
    await repository.markAsked();

    verify(() => storage.writeBool(key: key, value: true)).called(1);
  });

  test("a failing store counts as not asked and never blocks asking", () async {
    const key = BoolPreferenceKey.notificationPermissionAsked;
    when(() => storage.readBoolOrDefault(key: key, defaultValue: false)).thenThrow(StateError("read failed"));
    when(() => storage.writeBool(key: key, value: true)).thenThrow(StateError("write failed"));

    expect(await repository.wasAsked(), isFalse);
    await repository.markAsked();
  });
}
