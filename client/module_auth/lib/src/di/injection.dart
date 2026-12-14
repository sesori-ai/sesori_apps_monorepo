import "package:get_it/get_it.dart";
import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show RelayCryptoService;

import "injection.config.dart";

// Platform capabilities → persistence → auth → core.
// Both shells configure shared persistence before these lazy auth consumers.
@InjectableInit(ignoreUnregisteredTypes: [SecureStorageRepository, RelayCryptoService])
void configureAuthDependencies(GetIt getIt) => getIt.init();
