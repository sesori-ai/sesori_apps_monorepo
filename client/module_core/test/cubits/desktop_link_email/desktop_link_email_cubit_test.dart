import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockDesktopLinkEmailService() extends Mock implements DesktopLinkEmailService;

void main() {
  late _MockDesktopLinkEmailService service;

  setUp(() {
    service = _MockDesktopLinkEmailService();
  });

  test("starts idle", () {
    final cubit = DesktopLinkEmailCubit(service: service);
    addTearDown(cubit.close);
    expect(cubit.state, const DesktopLinkEmailState.idle());
  });

  blocTest<DesktopLinkEmailCubit, DesktopLinkEmailState>(
    "a sent email names the address",
    setUp: () => when(service.send).thenAnswer((_) async => const DesktopLinkEmailSent(email: "ada@example.com")),
    build: () => DesktopLinkEmailCubit(service: service),
    act: (cubit) => cubit.send(),
    expect: () => const [DesktopLinkEmailState.sending(), DesktopLinkEmailState.sent(email: "ada@example.com")],
  );

  for (final reason in DesktopLinkEmailNotSentReason.values) {
    blocTest<DesktopLinkEmailCubit, DesktopLinkEmailState>(
      "a send not made for ${reason.name} says why",
      setUp: () => when(service.send).thenAnswer((_) async => DesktopLinkEmailNotSent(reason: reason)),
      build: () => DesktopLinkEmailCubit(service: service),
      act: (cubit) => cubit.send(),
      expect: () => [const DesktopLinkEmailState.sending(), DesktopLinkEmailState.notSent(reason: reason)],
    );
  }

  blocTest<DesktopLinkEmailCubit, DesktopLinkEmailState>(
    "an unexpected answer shows as a send that failed",
    setUp: () => when(service.send).thenAnswer(
      (_) async => const DesktopLinkEmailUnexpected(
        answer: DesktopLinkEmailUnexpectedAnswer(
          kind: DesktopLinkEmailUnexpectedKind.generic,
          status: null,
          serverError: null,
          thrownType: null,
        ),
        stackTrace: StackTrace.empty,
      ),
    ),
    build: () => DesktopLinkEmailCubit(service: service),
    act: (cubit) => cubit.send(),
    expect: () => const [
      DesktopLinkEmailState.sending(),
      DesktopLinkEmailState.notSent(reason: DesktopLinkEmailNotSentReason.sendFailed),
    ],
  );

  blocTest<DesktopLinkEmailCubit, DesktopLinkEmailState>(
    "a second tap while sending sends once",
    setUp: () {
      final pending = Completer<DesktopLinkEmailResult>();
      when(service.send).thenAnswer((_) => pending.future);
      addTearDown(() => pending.complete(const DesktopLinkEmailSent(email: "ada@example.com")));
    },
    build: () => DesktopLinkEmailCubit(service: service),
    act: (cubit) {
      unawaited(cubit.send());
      unawaited(cubit.send());
    },
    expect: () => const [DesktopLinkEmailState.sending()],
    verify: (_) => verify(service.send).called(1),
  );

  blocTest<DesktopLinkEmailCubit, DesktopLinkEmailState>(
    "a send after a refusal tries again",
    setUp: () => when(service.send).thenAnswer((_) async => const DesktopLinkEmailSent(email: "ada@example.com")),
    build: () => DesktopLinkEmailCubit(service: service),
    seed: () => const DesktopLinkEmailState.notSent(reason: DesktopLinkEmailNotSentReason.sendFailed),
    act: (cubit) => cubit.send(),
    expect: () => const [DesktopLinkEmailState.sending(), DesktopLinkEmailState.sent(email: "ada@example.com")],
  );
}
