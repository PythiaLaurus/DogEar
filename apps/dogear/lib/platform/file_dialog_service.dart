/// Opens the native file picker for choosing an executable.
abstract interface class FileDialogService {
  /// Returns the selected executable path, or null when cancelled.
  Future<String?> pickExecutable();
}
