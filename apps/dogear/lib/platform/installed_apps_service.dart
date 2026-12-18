/// An application discovered from the Windows Start Menu.
class InstalledApp {
  const InstalledApp({required this.name, required this.executablePath});

  final String name;
  final String executablePath;
}

/// Lists registered desktop applications for the application picker.
abstract interface class InstalledAppsService {
  Future<List<InstalledApp>> listInstalledApps();
}
