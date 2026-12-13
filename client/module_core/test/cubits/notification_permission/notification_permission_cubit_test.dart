import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/src/cubits/notification_permission/notification_permission_cubit.dart";
import "package:sesori_dart_core/src/foundation/models/notification_permission.dart";
import "package:sesori_dart_core/src/platform/lifecycle_source.dart";
import "package:sesori_dart_core/src/services/notification_registration_service.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockNotificationRegistrationService() extends Mock implements NotificationRegistrationService;

void main() {
  late _MockNotificationRegistrationService service;
  late FakeLifecycleSource lifecycleSource;

  setUp(() {
    service = _MockNotificationRegistrationService();
    lifecycleSource = FakeLifecycleSource();
  });

  tearDown(() => lifecycleSource.dispose());

  test("reads the permission when created and again on every resume", () async {
    when(() => service.notificationPermission()).thenAnswer((_) async => NotificationPermission.denied);
    final cubit = NotificationPermissionCubit(service: service, lifecycleSource: lifecycleSource);
    await pumpEventQueue();
    expect(cubit.state, NotificationPermission.denied);

    when(() => service.notificationPermission()).thenAnswer((_) async => NotificationPermission.granted);
    lifecycleSource.emitState(LifecycleState.paused);
    await pumpEventQueue();
    expect(cubit.state, NotificationPermission.denied);

    lifecycleSource.emitState(LifecycleState.resumed);
    await pumpEventQueue();
    expect(cubit.state, NotificationPermission.granted);
    await cubit.close();
  });

  test("a failure to open settings is logged, not thrown", () async {
    when(() => service.notificationPermission()).thenAnswer((_) async => NotificationPermission.denied);
    when(() => service.openNotificationSettings()).thenThrow(StateError("no settings app"));
    final cubit = NotificationPermissionCubit(service: service, lifecycleSource: lifecycleSource);

    await cubit.openSettings();

    verify(() => service.openNotificationSettings()).called(1);
    await cubit.close();
  });
}
