import 'package:sesori_plugin_interface/sesori_plugin_interface.dart';
import 'package:test/test.dart';

void main() {
  group('BridgePluginDescriptor', () {
    test('is const-constructible and inert', () {
      const descriptor = _MinimalDescriptor();
      expect(descriptor.id, 'noop');
      expect(descriptor.options, isEmpty);
      expect(descriptor.stateStorage, PluginStateStorage.isolated);
      expect(descriptor.sessionOptionsScope, PluginSessionOptionsScope.plugin);
      expect(descriptor.supportsPromptAttachments, isFalse);
      expect(descriptor.injectsSesoriTools, isFalse);
      expect(descriptor.supportsSideQuestions, isFalse);
      expect(descriptor.replaysHistoryDuringTurn, isTrue);
      expect(descriptor.historyMessageId(promptId: "prm_1"), isNull);
      expect(descriptor.modelLimitCovers(limitedModel: "Large", modelId: "small"), isTrue);
      expect(descriptor.mcpCapabilities, isEmpty);
      expect(descriptor.mcpScopes, isEmpty);
    });

    test('validateConfig accepts everything by default', () {
      const descriptor = _MinimalDescriptor();
      expect(() => descriptor.validateConfig(const PluginConfig.empty()), returnsNormally);
    });

    test('uses configured transient residency by default', () {
      const descriptor = _MinimalDescriptor();

      expect(
        descriptor.residencyPolicy(config: const PluginConfig.empty()),
        PluginResidencyPolicy.transient,
      );
    });

    test('activates on demand by default', () {
      const descriptor = _MinimalDescriptor();

      expect(
        descriptor.activationPolicy(config: const PluginConfig.empty()),
        PluginActivationPolicy.onDemand,
      );
    });

    test('supports every management capability by default', () {
      const descriptor = _MinimalDescriptor();

      expect(
        descriptor.managementCapabilities(config: const PluginConfig.empty()),
        const {
          PluginControlCapability.lifecycle,
          PluginControlCapability.setupRefresh,
          PluginControlCapability.idleTimeout,
        },
      );
    });

    test('the default installRuntime fails without a plugin implementation', () async {
      const descriptor = _MinimalDescriptor();

      final events = await descriptor
          .installRuntime(
            config: const PluginConfig.empty(),
            processes: const _UnusedProcessService(),
            environment: const {},
            stateDirectory: '/state',
            startAborted: StartAbortSignal.never,
            runtimeInUse: RuntimeInUseSignal.never,
          )
          .toList();

      expect(events, hasLength(1));
      expect(events.single, isA<ProvisionFailed>());
      expect((events.single as ProvisionFailed).message, contains('does not support installing'));
    });

    test('the default descriptor never asks for a managed runtime upgrade', () async {
      const descriptor = _MinimalDescriptor();

      expect(
        await descriptor.needsManagedRuntimeUpgrade(
          config: const PluginConfig.empty(),
          processes: const _UnusedProcessService(),
          environment: const {},
          stateDirectory: '/state',
        ),
        isFalse,
      );
    });

    test('a descriptor can reject configuration with PluginConfigException', () {
      const descriptor = _ValidatingDescriptor();
      const config = PluginConfig(values: {'no-auto-start': true, 'port': null});

      expect(
        () => descriptor.validateConfig(config),
        throwsA(isA<PluginConfigException>()),
      );
    });

    test('inspectSetup reports ready without process work by default', () async {
      const descriptor = _MinimalDescriptor();

      final setup = await descriptor.inspectSetup(
        config: const PluginConfig.empty(),
        processes: const _UnusedProcessService(),
        environment: const <String, String>{},
        stateDirectory: "/state",
      );

      expect(setup, const PluginSetupReady());
    });

    test('a newer version is part of a versioned setup state', () {
      const current = PluginSetupReady.versioned(runtimeVersion: "1.2.3", newerRuntimeVersion: null);
      const behind = PluginSetupReady.versioned(runtimeVersion: "1.2.3", newerRuntimeVersion: "1.3.0");

      expect(behind.newerRuntimeVersion, "1.3.0");
      expect(behind, isNot(current));
    });

    test('versioned setup states retain only the selected runtime version', () {
      expect(
        const PluginSetupReady.versioned(runtimeVersion: "1.2.3", newerRuntimeVersion: null).runtimeVersion,
        "1.2.3",
      );
      expect(
        const PluginSetupAuthenticationRequired.versioned(
          actionHint: "Sign in.",
          runtimeVersion: "2.3.4",
          newerRuntimeVersion: null,
        ).runtimeVersion,
        "2.3.4",
      );
      expect(
        const PluginSetupUnknown.versioned(
          actionHint: "Authentication could not be determined.",
          runtimeVersion: "3.4.5",
        ).runtimeVersion,
        "3.4.5",
      );
      expect(
        const PluginSetupRuntimeOutdated(
          actionHint: "Update the runtime.",
          runtimeVersion: "4.5.6",
        ),
        const PluginSetupRuntimeOutdated(
          actionHint: "Update the runtime.",
          runtimeVersion: "4.5.6",
        ),
      );
      expect(
        const PluginSetupRuntimeOutdated(
          actionHint: "Update for ACP support.",
          runtimeVersion: null,
        ).runtimeVersion,
        isNull,
      );
      expect(const PluginSetupReady().runtimeVersion, isNull);
      expect(const PluginSetupRuntimeMissing(actionHint: null).runtimeVersion, isNull);
    });
  });

  group('PluginOption', () {
    test('a flag option carries its defaults', () {
      const option = PluginFlagOption(
        name: 'no-auto-start',
        help: 'Skip auto-starting the server',
        defaultsTo: false,
        negatable: false,
      );
      expect(option.defaultsTo, isFalse);
      expect(option.negatable, isFalse);
    });

    test('a value option carries default, allowed values, and value help', () {
      const option = PluginValueOption(
        name: 'opencode-bin',
        help: 'Path to opencode binary',
        defaultsTo: 'opencode',
        allowedValues: null,
        valueHelp: 'path',
        validate: null,
      );
      expect(option.defaultsTo, 'opencode');
      expect(option.allowedValues, isNull);
      expect(option.valueHelp, 'path');
    });

    test('the legacy OpenCode option set is expressible', () {
      const options = <PluginOption>[
        PluginValueOption.integer(
          name: 'port',
          help: 'Port for opencode server to listen on',
          defaultsTo: null,
          valueHelp: null,
        ),
        PluginFlagOption(
          name: 'no-auto-start',
          help: 'Skip auto-starting opencode server',
          defaultsTo: false,
          negatable: false,
        ),
        PluginValueOption(
          name: 'password',
          help: 'Override server password',
          defaultsTo: '',
          allowedValues: null,
          valueHelp: null,
          validate: null,
        ),
        PluginValueOption(
          name: 'opencode-bin',
          help: 'Path to opencode binary',
          defaultsTo: 'opencode',
          allowedValues: null,
          valueHelp: null,
          validate: null,
        ),
      ];
      expect(options.map((option) => option.name), ['port', 'no-auto-start', 'password', 'opencode-bin']);
    });

    test('an integer option validates its raw value at parse time', () {
      const option = PluginValueOption.integer(name: 'port', help: 'Port', defaultsTo: null, valueHelp: null);

      final validate = option.validate ?? fail('integer option has no validator');
      expect(() => validate('port', '4096'), returnsNormally);
      expect(
        () => validate('port', 'not-a-port'),
        throwsA(
          isA<PluginConfigException>().having(
            (exception) => exception.message,
            'message',
            "The --port option expects an integer, got 'not-a-port'.",
          ),
        ),
      );
    });

    test('a plain value option has no validate hook', () {
      const option = PluginValueOption(
        name: 'password',
        help: 'Password',
        defaultsTo: null,
        allowedValues: null,
        valueHelp: null,
        validate: null,
      );
      expect(option.validate, isNull);
    });
  });
}

class const _MinimalDescriptor() extends BridgePluginDescriptor {
  @override
  String get id => 'noop';

  @override
  String get displayName => 'No-op plugin';

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.native;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.plugin;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.steer;

  @override
  List<PluginOption> get options => const [];

  @override
  Future<BridgePlugin> start(PluginHost host) {
    throw UnsupportedError('start is not exercised in this test');
  }
}

/// The default setup inspection ignores its process service, so this fake
/// throws on every call to prove the default never touches it.
class const _UnusedProcessService() implements HostProcessService {
  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) => throw UnimplementedError();

  @override
  Future<ProcessIdentity?> inspect({required int pid}) => throw UnimplementedError();

  @override
  Future<SignalResult> signalGraceful({required int pid}) => throw UnimplementedError();

  @override
  Future<SignalResult> signalForce({required int pid}) => throw UnimplementedError();
}

class const _ValidatingDescriptor() extends BridgePluginDescriptor {
  @override
  String get id => 'validating';

  @override
  String get displayName => 'Validating plugin';

  @override
  PluginProjectOwnership get projectOwnership => PluginProjectOwnership.native;

  @override
  PluginSessionOptionsScope get sessionOptionsScope => PluginSessionOptionsScope.project;

  @override
  PluginBusyPromptHandling get busyPromptHandling => PluginBusyPromptHandling.steer;

  @override
  List<PluginOption> get options => const [
    PluginValueOption(
      name: 'port',
      help: 'Port',
      defaultsTo: null,
      allowedValues: null,
      valueHelp: null,
      validate: null,
    ),
    PluginFlagOption(name: 'no-auto-start', help: 'Attach to an existing server', defaultsTo: false, negatable: false),
  ];

  @override
  void validateConfig(PluginConfig config) {
    if (config.flag('no-auto-start') && config.intValue('port') == null) {
      throw const PluginConfigException('The --no-auto-start flag requires --port to be set.');
    }
  }

  @override
  Future<BridgePlugin> start(PluginHost host) {
    throw UnsupportedError('start is not exercised in this test');
  }
}
