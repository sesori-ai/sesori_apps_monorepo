import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late BehaviorSubject<AppleAccess?> deleted;
  late _Service service;

  setUp(() {
    deleted = BehaviorSubject.seeded(AppleAccess.notApplicable);
    service = _Service();
    when(() => service.deleted).thenAnswer((_) => deleted.stream);
    when(service.dismissDeleted).thenAnswer((_) => deleted.add(null));
  });

  test("the note goes by itself", () {
    fakeAsync((async) {
      final cubit = AccountDeletedCubit(service: service);
      async.elapse(const Duration(seconds: 5));
      expect(cubit.state, AppleAccess.notApplicable);
      async.elapse(const Duration(seconds: 2));
      expect(cubit.state, isNull);
    });
  });

  test("a note that asks for something waits for the user, and never comes back at a later sign-in screen", () {
    fakeAsync((async) {
      deleted.add(AppleAccess.notRemoved);
      final cubit = AccountDeletedCubit(service: service);
      async.elapse(const Duration(minutes: 5));
      expect(cubit.state, AppleAccess.notRemoved);
      cubit.close();
      async.flushMicrotasks();
      expect(AccountDeletedCubit(service: service).state, isNull);
    });
  });
}

class _Service() extends Mock implements AccountDeletionService;
