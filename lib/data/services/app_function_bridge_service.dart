import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/models/app_function_command.dart';

/// Abstraction over the native Android AppFunctions bridge so real platform
/// channels and test fakes are interchangeable (NFR-MAN-02).
abstract interface class AppFunctionBridgeService {
  /// Broadcast stream of commands received while the Flutter engine is alive.
  Stream<AppFunctionCommand> get commands;

  /// Retrieves and clears any command that launched the app from a cold start.
  Future<AppFunctionCommand?> consumePendingCommand();

  /// Releases platform channel listeners and stream resources.
  Future<void> dispose();
}

/// No-op implementation used on unsupported platforms and in widget tests.
class NoopAppFunctionBridgeService implements AppFunctionBridgeService {
  const NoopAppFunctionBridgeService();

  @override
  Stream<AppFunctionCommand> get commands =>
      const Stream<AppFunctionCommand>.empty();

  @override
  Future<AppFunctionCommand?> consumePendingCommand() async => null;

  @override
  Future<void> dispose() async {}
}

/// [MethodChannel]-backed implementation of [AppFunctionBridgeService] for
/// Android AppFunctions.
class MethodChannelAppFunctionBridgeService
    implements AppFunctionBridgeService {
  MethodChannelAppFunctionBridgeService({
    MethodChannel? channel,
    bool? isSupportedPlatform,
  }) : _channel = channel ?? const MethodChannel(channelName),
       _isSupportedPlatform =
           isSupportedPlatform ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    if (_isSupportedPlatform) {
      _channel.setMethodCallHandler(_handleMethodCall);
    }
  }

  static const String channelName =
      'com.mateusnavarro77.metronome/app_functions';
  static const String methodConsumePendingCommand = 'consumePendingCommand';
  static const String methodOnCommand = 'onCommand';

  final MethodChannel _channel;
  final bool _isSupportedPlatform;
  final StreamController<AppFunctionCommand> _commandsController =
      StreamController<AppFunctionCommand>.broadcast();

  @override
  Stream<AppFunctionCommand> get commands => _commandsController.stream;

  @override
  Future<AppFunctionCommand?> consumePendingCommand() async {
    if (!_isSupportedPlatform) return null;
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        methodConsumePendingCommand,
      );
      if (raw == null) return null;
      return AppFunctionCommand.tryFromMap(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _handleMethodCall(MethodCall call) async {
    if (call.method != methodOnCommand) return;
    final arguments = call.arguments;
    if (arguments is! Map<Object?, Object?>) return;
    final command = AppFunctionCommand.tryFromMap(arguments);
    if (command == null || _commandsController.isClosed) return;
    _commandsController.add(command);
  }

  @override
  Future<void> dispose() async {
    if (_isSupportedPlatform) {
      _channel.setMethodCallHandler(null);
    }
    await _commandsController.close();
  }
}
