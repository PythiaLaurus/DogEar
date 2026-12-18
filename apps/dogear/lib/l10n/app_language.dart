import 'dart:ui' show Locale;

/// Interface language preference. [system] follows the operating system locale.
enum AppLanguage { system, zh, en }

extension AppLanguageLocale on AppLanguage {
  Locale? get locale => switch (this) {
    AppLanguage.system => null,
    AppLanguage.zh => const Locale('zh'),
    AppLanguage.en => const Locale('en'),
  };
}
