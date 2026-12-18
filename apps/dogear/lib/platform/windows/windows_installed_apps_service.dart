import 'dart:convert';
import 'dart:io';

import '../installed_apps_service.dart';

/// Enumerates Start Menu shortcuts and resolves their executable targets.
class WindowsInstalledAppsService implements InstalledAppsService {
  List<InstalledApp>? _cache;

  static const String _script = r'''
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ws = New-Object -ComObject WScript.Shell
$roots = @("$env:APPDATA\Microsoft\Windows\Start Menu\Programs", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs")
$list = New-Object System.Collections.ArrayList
$seen = @{}
foreach ($root in $roots) {
  if (-not (Test-Path -LiteralPath $root)) { continue }
  Get-ChildItem -LiteralPath $root -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | ForEach-Object {
    $target = $null
    try { $target = $ws.CreateShortcut($_.FullName).TargetPath } catch { }
    if (-not $target) { return }
    if ($target -notmatch '(?i)\.exe$') { return }
    if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { return }
    $key = $target.ToLowerInvariant()
    if ($seen.ContainsKey($key)) { return }
    $seen[$key] = $true
    [void]$list.Add([pscustomobject]@{ name = $_.BaseName; path = $target })
  }
}
ConvertTo-Json -InputObject @($list) -Compress
''';

  @override
  Future<List<InstalledApp>> listInstalledApps() async {
    final cached = _cache;
    if (cached != null) return cached;

    final result = await Process.run(
      'powershell',
      [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-Command',
        _script,
      ],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    if (result.exitCode != 0) {
      throw ProcessException(
        'powershell',
        const ['-NoProfile', '-NonInteractive', '-Command', '<enumerate>'],
        (result.stderr as String).trim(),
        result.exitCode,
      );
    }

    final output = (result.stdout as String).trim();
    if (output.isEmpty) return const [];
    final apps = <InstalledApp>[];
    final decoded = jsonDecode(output);
    final entries = decoded is List
        ? decoded
        : decoded is Map
        ? [decoded]
        : const [];
    final seen = <String>{};
    for (final entry in entries) {
      if (entry is! Map) continue;
      final name = (entry['name'] as String?)?.trim() ?? '';
      final path = (entry['path'] as String?)?.trim() ?? '';
      if (name.isEmpty || path.isEmpty) continue;
      if (RegExp(
        r'uninstall|unins\d|卸载|readme|documentation|website',
        caseSensitive: false,
      ).hasMatch(name)) {
        continue;
      }
      if (!seen.add(path.toLowerCase())) continue;
      apps.add(InstalledApp(name: name, executablePath: path));
    }
    apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _cache = apps;
    return apps;
  }
}
