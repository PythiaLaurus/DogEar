import 'package:freezed_annotation/freezed_annotation.dart';

part 'auto_pin_app.freezed.dart';
part 'auto_pin_app.g.dart';

String normalizeExecutablePath(String path) =>
    path.trim().replaceAll('/', r'\').toLowerCase();

/// Derives a friendly display name from an executable path.
String appNameFromPath(String path) {
  final normalized = path.trim().replaceAll('/', r'\');
  final baseName = normalized.split(r'\').last;
  final dot = baseName.lastIndexOf('.');
  final name = (dot > 0 ? baseName.substring(0, dot) : baseName).trim();
  return name.isEmpty ? baseName : name;
}

/// An application whose top-level window is pinned automatically when it appears.
@freezed
abstract class AutoPinApp with _$AutoPinApp {
  const factory AutoPinApp({
    required String displayName,
    required String executablePath,
  }) = _AutoPinApp;

  factory AutoPinApp.fromJson(Map<String, dynamic> json) =>
      _$AutoPinAppFromJson(json);
}
