import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

const _signIn = DeleteAccountState.signingIn(problem: null, waiting: false);
const _appleProof = AppleSignInProof(idToken: "id-token", nonce: "nonce", authorizationCode: "code");

void main() {
  late _Service service;
  late DeleteAccountCubit cubit;
  late int hostCleanups;

  Future<void> open({required bool offered}) async {
    when(service.isOffered).thenAnswer((_) async => offered);
    cubit = DeleteAccountCubit(service: service, onDeleted: ({required userId}) async => hostCleanups++);
    addTearDown(() => cubit.close());
    await pumpEventQueue();
  }

  void answerPassword({required AccountProof proof}) =>
      when(() => service.proveWithPassword(password: "secret")).thenAnswer((_) async => proof);

  void answerDelete({required AccountDeletionOutcome outcome}) =>
      when(() => service.deleteAccount(deletionPass: "pass-1")).thenAnswer((_) async => outcome);

  setUp(() {
    service = _Service();
    when(() => service.mayBeDeleted).thenReturn(false);
    hostCleanups = 0;
  });

  test("a server that doesn't offer it keeps it away", () async {
    await open(offered: false);
    cubit
      ..confirm()
      ..cancel();
    expect(cubit.state, const DeleteAccountState.unavailable());
  });

  test("confirm, prove and delete, also when the page closes meanwhile", () async {
    await open(offered: true);
    expect(cubit.state, const DeleteAccountState.confirming());
    cubit.confirm();
    expect(cubit.state, _signIn);

    answerPassword(proof: const AccountProofPassed(deletionPass: "pass-1"));
    final deleted = Completer<AccountDeletionOutcome>();
    when(() => service.deleteAccount(deletionPass: "pass-1")).thenAnswer((_) => deleted.future);
    final done = cubit.proveWithPassword(password: "secret");
    await pumpEventQueue();
    expect(cubit.state, const DeleteAccountState.deleting());
    // The server is already deleting, so there is nothing left to cancel.
    cubit.cancel();
    expect(cubit.state, const DeleteAccountState.deleting());

    await cubit.close();
    deleted.complete(const AccountDeleted(userId: "user-1"));
    await done;
    expect(hostCleanups, 1);
  });

  test("another account and a wrong password ask again; stepping back shows no problem", () async {
    await open(offered: true);
    cubit.confirm();
    for (final (proof, state) in [
      (
        const AccountProofDifferentAccount(),
        const DeleteAccountState.signingIn(problem: DeleteAccountProofProblem.differentAccount, waiting: false),
      ),
      (
        const AccountProofWrongPassword(),
        const DeleteAccountState.signingIn(problem: DeleteAccountProofProblem.wrongPassword, waiting: false),
      ),
      (const AccountProofWithdrawn(), _signIn),
      (const AccountProofFailed(), const DeleteAccountState.failed(mayBeDeleted: false)),
    ]) {
      answerPassword(proof: proof);
      await cubit.proveWithPassword(password: "secret");
      expect(cubit.state, state);
    }
  });

  test("closing Apple's sheet asks again", () async {
    await open(offered: true);
    cubit.confirm();
    await cubit.proveWithApple(showSheet: () async => null);
    expect(cubit.state, _signIn);
  });

  test("Apple's sheet that ends after Cancel sends nothing", () async {
    await open(offered: true);
    cubit.confirm();
    final sheet = Completer<AppleSignInProof?>();
    final done = cubit.proveWithApple(showSheet: () => sheet.future);
    cubit.cancel();
    sheet.complete(_appleProof);
    await done;
    expect(cubit.state, const DeleteAccountState.confirming());
    verifyNever(() => service.proveWithApple(proof: _appleProof));
  });

  test("a cancelled browser proof never deletes", () async {
    await open(offered: true);
    cubit.confirm();
    final proof = Completer<AccountProof>();
    late bool Function() isCancelled;
    when(() => service.proveInBrowser(isCancelled: any(named: "isCancelled"))).thenAnswer((call) {
      isCancelled = call.namedArguments[#isCancelled] as bool Function();
      return proof.future;
    });
    unawaited(cubit.proveInBrowser());
    expect(cubit.state, const DeleteAccountState.signingIn(problem: null, waiting: true));
    expect(isCancelled(), isFalse);

    cubit.cancel();
    expect(isCancelled(), isTrue);
    proof.complete(const AccountProofPassed(deletionPass: "pass-1"));
    await pumpEventQueue();
    expect(cubit.state, const DeleteAccountState.confirming());
    verifyNever(() => service.deleteAccount(deletionPass: any(named: "deletionPass")));
  });

  test("a deletion nobody answered isn't called failed for sure, also when something throws", () async {
    await open(offered: true);
    cubit.confirm();
    answerPassword(proof: const AccountProofPassed(deletionPass: "pass-1"));
    when(() => service.mayBeDeleted).thenReturn(true);
    answerDelete(outcome: const AccountDeletionFailed());
    await cubit.proveWithPassword(password: "secret");
    expect(cubit.state, const DeleteAccountState.failed(mayBeDeleted: true));

    when(() => service.deleteAccount(deletionPass: "pass-1")).thenThrow(StateError("keychain"));
    await cubit.retry();
    expect(cubit.state, const DeleteAccountState.failed(mayBeDeleted: true));
  });

  test("Try again sends the pass again while it still counts, else asks for a new proof", () async {
    await open(offered: true);
    cubit.confirm();
    answerPassword(proof: const AccountProofPassed(deletionPass: "pass-1"));
    answerDelete(outcome: const AccountDeletionFailed());
    await cubit.proveWithPassword(password: "secret");
    expect(cubit.state, const DeleteAccountState.failed(mayBeDeleted: false));

    answerDelete(outcome: const AccountDeletionNeedsProof());
    await cubit.retry();
    expect(cubit.state, const DeleteAccountState.failed(mayBeDeleted: false));
    verify(() => service.deleteAccount(deletionPass: "pass-1")).called(2);

    await cubit.retry();
    expect(cubit.state, _signIn);
    expect(hostCleanups, 0);
  });
}

class _Service() extends Mock implements AccountDeletionService;
