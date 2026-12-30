import 'package:checks/checks.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/data/services/app_function_bridge_service.dart';
import 'package:metronome/domain/models/app_function_command.dart';
import 'package:metronome/domain/models/bpm.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(
    MethodChannelAppFunctionBridgeService.channelName,
  );

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('MethodChannelAppFunctionBridgeService', () {
    test('returns pending cold-start command from platform channel', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method ==
                MethodChannelAppFunctionBridgeService
                    .methodConsumePendingCommand) {
              return <String, Object?>{
                'type': 'configureMetronome',
                'bpm': 160,
                'autoPlay': false,
              };
            }
            return null;
          });

      final service = MethodChannelAppFunctionBridgeService(
        isSupportedPlatform: true,
      );
      addTearDown(service.dispose);

      final pending = await service.consumePendingCommand();
      check(
        pending,
      ).equals(const ConfigureMetronomeCommand(bpm: Bpm(160), autoPlay: false));
    });

    test('emits warm-start commands received via onCommand', () async {
      final service = MethodChannelAppFunctionBridgeService(
        isSupportedPlatform: true,
      );
      addTearDown(service.dispose);

      final received = <AppFunctionCommand>[];
      final sub = service.commands.listen(received.add);
      addTearDown(sub.cancel);

      final encoded = const StandardMethodCodec().encodeMethodCall(
        const MethodCall(
          MethodChannelAppFunctionBridgeService.methodOnCommand,
          {'type': 'applyPreset', 'presetId': 'p_1', 'autoPlay': true},
        ),
      );
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(channel.name, encoded, (_) {});

      await Future<void>.delayed(Duration.zero);
      check(
        received,
      ).deepEquals([const ApplyPresetCommand(presetId: 'p_1', autoPlay: true)]);
    });

    test('returns null on unsupported platform', () async {
      final service = MethodChannelAppFunctionBridgeService(
        isSupportedPlatform: false,
      );
      addTearDown(service.dispose);

      final pending = await service.consumePendingCommand();
      check(pending).isNull;
    });
  });
}
