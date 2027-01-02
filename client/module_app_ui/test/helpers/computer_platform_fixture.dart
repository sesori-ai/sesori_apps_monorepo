import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart" show testBridgeSummary;
import "package:sesori_shared/sesori_shared.dart";

class _MockBridgeIdentityCubit() extends MockCubit<BridgeIdentityState> implements BridgeIdentityCubit;

/// The app works on a computer that runs [platform].
BlocProvider<BridgeIdentityCubit> computerRunning({required BridgePlatform platform}) {
  final cubit = _MockBridgeIdentityCubit();
  when(() => cubit.state).thenReturn(
    BridgeIdentityState.named(bridge: testBridgeSummary().copyWith(platform: platform)),
  );
  return BlocProvider.value(value: cubit);
}
