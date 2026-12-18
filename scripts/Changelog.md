### What's Changed

- **Native window frame**: Removed the custom Flutter-drawn window frame; DogEar now uses the native Windows 11 frame, rounded corners, and resize borders.
- **System tray**: Migrated to the official `tray_manager` 0.9.2 (backed by `nativeapi`) with a native right-click menu and click-to-show behavior. Tray icons now match the legacy footprint and render without the gray edge fringe.
- **Theme selector**: Restored the Cupertino sliding segmented control for switching between system, light, and dark themes.
- **Icons**: Added standardized SVG app and tray logos, generated multi-size Windows icons, and added per-DPI tray icon assets.
- **Architecture**: Rebuilt the app around injectable platform services and expanded unit and widget test coverage for settings and window pinning.
