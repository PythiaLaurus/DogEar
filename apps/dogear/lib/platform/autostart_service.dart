import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../configs/app_config.dart';

/// Manages launching DogEar with the current user at sign-in.
abstract interface class AutostartService {
  Future<bool> isEnabled();

  /// Applies the requested state and returns whether it succeeded.
  Future<bool> setEnabled(bool enabled);
}

/// Registers the app in the per-user Run key, which requires no elevation.
class WindowsAutostartService implements AutostartService {
  static const String _runKey =
      r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';

  @override
  Future<bool> isEnabled() async {
    final result = await Process.run('reg', [
      'query',
      _runKey,
      '/v',
      AppConfig.appName,
    ]);
    return result.exitCode == 0;
  }

  @override
  Future<bool> setEnabled(bool enabled) async {
    if (!enabled && !await isEnabled()) return true;

    final args = enabled
        ? [
            'add',
            _runKey,
            '/v',
            AppConfig.appName,
            '/t',
            'REG_SZ',
            '/d',
            '"${Platform.resolvedExecutable}" ${AppConfig.argSilent}',
            '/f',
          ]
        : ['delete', _runKey, '/v', AppConfig.appName, '/f'];

    final result = await Process.run('reg', args);
    if (result.exitCode != 0) return false;
    return await isEnabled() == enabled;
  }
}

final autostartServiceProvider = Provider<AutostartService>(
  (ref) => WindowsAutostartService(),
);
