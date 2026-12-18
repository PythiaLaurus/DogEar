import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../configs/app_config.dart';

/// Manages launching DogEar with the current user at sign-in.
abstract interface class AutostartService {
  Future<bool> isEnabled();

  /// Applies the requested state and returns whether it succeeded.
  Future<bool> setEnabled(bool enabled);
}

/// Registers a logon task with the highest run level.
///
/// DogEar's manifest requires administrator elevation. A per-user Run entry
/// would trigger a UAC prompt at sign-in, so autostart uses a Task Scheduler
/// logon task that starts the app elevated without an interactive prompt.
class WindowsAutostartService implements AutostartService {
  static const String taskName = '${AppConfig.appName}AutostartTask';
  static const String _runKey =
      r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';

  @override
  Future<bool> isEnabled() async {
    final result = await Process.run('schtasks', [
      '/query',
      '/tn',
      taskName,
    ]);
    return result.exitCode == 0;
  }

  @override
  Future<bool> setEnabled(bool enabled) async {
    if (enabled) {
      final result = await Process.run('schtasks', [
        '/create',
        '/tn',
        taskName,
        '/tr',
        '"${Platform.resolvedExecutable}" ${AppConfig.argSilent}',
        '/sc',
        'onlogon',
        '/rl',
        'highest',
        '/f',
      ]);
      if (result.exitCode != 0) return false;
      return await _removeLegacyRunValue() && await isEnabled();
    }

    if (await isEnabled()) {
      final result = await Process.run('schtasks', [
        '/delete',
        '/tn',
        taskName,
        '/f',
      ]);
      if (result.exitCode != 0) return false;
    }
    return await _removeLegacyRunValue() && !await isEnabled();
  }

  /// Removes the HKCU Run value written by older builds.
  Future<bool> _removeLegacyRunValue() async {
    final query = await Process.run('reg', [
      'query',
      _runKey,
      '/v',
      AppConfig.appName,
    ]);
    if (query.exitCode != 0) return true;
    final deleted = await Process.run('reg', [
      'delete',
      _runKey,
      '/v',
      AppConfig.appName,
      '/f',
    ]);
    return deleted.exitCode == 0;
  }
}

final autostartServiceProvider = Provider<AutostartService>(
  (ref) => WindowsAutostartService(),
);
