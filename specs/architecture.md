# DogEar Architecture

This document is the architectural source of truth for the repository.

## Scope

- DogEar is a Windows-only Flutter desktop app (`apps/dogear`). Do not add mobile, web, or macOS targets.
- A global hotkey pins or unpins the window under the mouse cursor. Pinned windows are raised to topmost and marked with a native corner overlay.
- A dashboard provides Settings, Pinned, and Auto-pin pages. Auto-pin rules keep matching applications pinned at startup and when their windows appear.
- Settings manage the shortcut, dog ear color, dog ear size, theme mode, interface language, close-to-tray, tray icon visibility, and autostart.
- The interface supports English, Simplified Chinese, and the system language. The application accent follows the selected dog ear color.

## Directory Layout

```text
apps/dogear/lib/
  main.dart                     composition root: single instance, window bootstrap, preference preload, ProviderScope overrides
  app/
    app.dart                    DogEarApp: MaterialApp, dynamic themes, locale, startup trigger
    app_startup.dart            startup orchestration: tray initialization, preference effects, auto-pin reconciliation
    app_window_controller.dart  main window lifecycle, close-to-tray, maximize state
  core/
    theme/                      ThemeData builder, AppColors ThemeExtension, AppTextStyles, shared control styling
    widgets/                    shared widgets: app bar, shortcut recorder, color picker, panel controls, theme selector
  features/
    dashboard/
      presentation/             DashboardPage, page switcher, Settings/Pinned/Auto-pin pages, app picker dialog
    settings/
      domain/                   UserPreferencesState, defaults, settings catalog, AutoPinApp
      data/                     PreferencesRepository over PreferencesStore
      application/              UserPreferencesController
      presentation/             settings body and preference controls
    window_pinning/
      domain/                   PinnedWindow
      application/              WindowPinningController
  l10n/                         AppLanguage, AppLocalizations, localization delegate
  platform/
    *.dart                      capability contracts, overlay metrics, Riverpod providers
    windows/                    Win32 and plugin-backed implementations
```

### Dependency Rules

- `main.dart` and `app/` form the composition root and lifecycle layer.
- `features/*/domain` and `features/*/application` depend on platform contracts through Riverpod providers. They must not import `win32`, `window_manager`, `hotkey_manager`, `tray_manager`, or `shared_preferences`.
- `platform/*.dart` contracts expose primitive handles (`int windowHandle`) and immutable value types, never `HWND` or presentation widgets.
- `platform/windows/` is the only layer that calls Win32. Pure helpers under `platform/` remain free of native calls.
- `core/` contains reusable theme and widget code only. It must not import `features/` or `platform/windows/`; it may import `l10n/`.
- Platform capabilities are class instances supplied by Riverpod providers and replaceable in tests. No capability or service is a mutable global singleton.

## Platform Contracts

- `PreferencesStore`: `readJson(key)` and `writeJson(key, value)`. The default implementation uses `SharedPreferencesAsync`.
- `HotkeyService`: `register(hotKey, onPressed)`, `unregister(hotKey)`, `pause()`, `resume()`, and `unregisterAll()`. Each hotkey has one handler; pause unregisters while retaining bindings.
- `TrayService`: `initialize({onShow, onHide, onExit})`, `setVisible(bool)`, `setLabels({open, hide, exit})`, and `dispose()`. Implemented with the native `TrayIcon` API from `tray_manager`, not the legacy `trayManager` API. Visibility toggles do not recreate the icon or its menu. Menu labels update in place when the language changes. The tray icon uses the exact-size PNG matching the system small-icon metric, with `tray_icon.ico` as fallback.
- `AutostartService`: `isEnabled()` and `setEnabled(bool)`, returning success. Autostart uses the per-user Task Scheduler logon task `DogEarAutostartTask` (`schtasks /create ... /sc onlogon /rl highest /f`) running `"<executable>" --silent`. Applying or reconciling autostart removes any legacy `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\DogEar` value and creates or removes the scheduled task from the saved setting.
- `WindowService`: `foregroundWindowHandle`, `toggleUnderCursorTopmost()`, `getProcessName(handle)`, `setTopmost(handle, topmost)`, `setForegroundWindow(handle)`, `describeWindow(handle)`, `listVisibleWindows()`, `setWindowShownHandler(callback)`, and `dispose()`. Handles are opaque non-zero integers; `0` means none.
  - `WindowInfo` contains `handle`, `title`, `processName`, and `executablePath`.
  - Window enumeration selects visible, unowned, non-tool, top-level windows with a title. Unowned excludes owned dialogs and popups.
  - Shown notifications observe top-level show events and accept visible unowned windows before a title is assigned, falling back to the process name.
- `OverlayService`: `onTargetDestroyed` callback, `addOverlay(targetHandle)`, `removeOverlay(targetHandle)`, `updateColor(color)`, `updateLogicalSize(logicalSize)`, and `dispose()`. Implementations own native overlay windows, window-class registration, and WinEvent hooks.
  - Overlay physical size is derived from the configured logical size (12 to 40, default 20) and the target window's DPI relative to the 96 DPI baseline.
  - Changing the logical size resizes every tracked overlay immediately; new overlays use the current value. Region geometry and window bounds update when size or target DPI changes.
  - Overlays stay anchored to the target window's extended-frame top-right corner and re-evaluate on show and location-change events.
- `InstalledAppsService`: `listInstalledApps()` returns de-duplicated `InstalledApp(name, executablePath)` entries from Start Menu shortcuts whose targets are existing `.exe` files. Uninstall, readme, documentation, and website shortcuts are excluded. Failures propagate so the picker can offer retry.
- `FileDialogService`: `pickExecutable()` opens the native Windows Open File dialog filtered to executables and returns the selected path or `null` when cancelled. The blocking dialog runs off the UI isolate.

## State Ownership

- `UserPreferencesController` is the single source of truth for persisted settings: shortcut, dog ear color, dog ear size, close-to-tray, tray icon visibility, autostart, theme mode, interface language, and auto-pin rules. Initial state is preloaded before `runApp` through `initialPreferencesProvider`.
- Settings mutations apply their platform side effect, retain the previous state on failure, update state, and persist through `PreferencesRepository`.
  - Out-of-range sizes are clamped. Size preview updates in-memory state and existing overlays without persisting; committing persists the value. Reset restores the default size and resizes overlays.
  - Language changes persist and update tray menu labels immediately.
  - Auto-pin paths normalize case and slash direction. Duplicate rules are ignored. Removing a rule stops future automatic pinning without unpinning existing windows.
  - Color preview updates the in-memory color and overlay without persisting; cancelling restores the original color and overlay, while confirming persists it. The app theme follows the preview color. Size preview follows the same live-preview rule.
- `WindowPinningController` owns the immutable `PinnedWindow(handle, title, processName, executablePath)` list and depends only on platform contracts.
  - Hotkey toggling pins or unpins the window under the cursor. Pinning creates the overlay and records window details; unpinning removes the overlay and clears topmost state.
  - `unpin` and `unpinMany` clear topmost state, remove overlays, and drop windows from state.
  - Auto-pin reconciliation subscribes to rule changes and window-shown events. Existing matching visible windows are pinned when rules change or at startup; newly shown matching windows are pinned when they appear.
  - Failed pins never add state. If overlay creation fails after setting topmost, topmost is reverted. Destroyed target callbacks remove windows from state.
- `AppWindowController` owns main window events, maximize state, and close behavior through the native `Window` API. Close-to-tray cancels the close event and hides the window; otherwise the window closes. Tray Exit closes without close-to-tray.
- The main window uses the native window frame (`TitleBarStyle.hidden`, without `setAsFrameless`) for DWM rounded corners and edge resizing. The custom app bar provides only drag-to-move and caption buttons.
- Silent startup (`--silent`) must not show the main window. `main.dart` configures the native window before `runApp` and uses the will-show hook to suppress the runner's first-frame show. Tray and panel actions work after silent startup.
- `AppStartup` runs once after the first frame: clears stale hotkey registrations, initializes the tray with window callbacks, applies tray visibility, applies the saved shortcut, overlay color and size, tray labels and autostart state, then reconciles auto-pin rules against visible windows.
- Pinning failures never escalate privileges or relaunch the app. Pinning elevated windows requires launching DogEar as administrator, as documented in `README.md` and `README.zh-CN.md`.
- The app bar close button delegates to `AppWindowController.requestClose()`.

## Native Layer Rules

- `NativeWindowBridge` and `NativeOverlayOrchestrator` are injected instance classes. No module-level service singletons.
- Native memory allocated with `calloc` is freed within the same call. Controllers never retain native pointers.
- Overlay hooks register only destroy, show, hide, and location-change events, filtered to `OBJID_WINDOW`. The window-shown hook filters to unowned, non-tool, visible top-level windows.
- Class registration and unregistration use the same module instance handle.
- Native call logging is debug-only.

## Theme and UI

- `MaterialApp` watches `themeMode`, `language`, and `dogEarColorArgb`. It defines light and dark themes, `themeMode`, locale, supported locales, and localization delegates.
- `buildAppTheme(brightness, accentColor)` strips alpha from the dog ear color, derives a Material `ColorScheme`, and sets `primary` to the selected color with a contrasting `onPrimary`. Accent controls, headings, switches, selection indicators, and focus borders use `colorScheme.primary`.
- `AppColors` is a neutral light/dark `ThemeExtension`. `AppTextStyles` derives text styles from `AppColors` through a `BuildContext` extension. Widgets do not watch theme providers.
- Bundled `NotoSans` is the primary Latin family with `NotoSansSC` as the CJK fallback. Theme text styles, list-tile styles, and `AppTextStyles` apply both families so Chinese text does not fall back to an unrelated system font.
- Interface strings live in `AppLocalizations` keyed maps for English and Simplified Chinese. `AppLanguage` supports system, Simplified Chinese, and English; system resolves through the platform locale. The panel title displays `DogEar` in both languages. Simplified Chinese copy uses 折角 terminology.
- The app has one screen with in-place page switching, so `go_router` is not used.
- `DashboardPage` provides a segmented switcher for Settings, Pinned, and Auto-pin pages.
  - Settings contains the shortcut, appearance, and system controls. Language selection is a dropdown menu. Dog Ear Size sits below Dog Ear Color using the same title-only row structure as App Theme; it combines an accent slider with an editable numeric field. Both stay synchronized, allow the supported range, preview live, and persist on release or submit.
  - Pinned lists each pinned window's title, handle, process name, and executable path with a leading checkbox. Rows toggle selection when clicked; row text is selectable. Select-all and clear-selection are available. Unpin and auto-pin actions are disabled without a selection; auto-pin adds normalized rules for selected windows.
  - Auto-pin lists saved rules with leading checkboxes, selectable text, clickable rows, select-all/clear-selection, an add action, and a remove action disabled without selection.
- Shared dashboard controls provide consistent heights, rounded backgrounds, focus and hover feedback, and click cursors while enabled. Text labels are vertically centered in buttons. Numeric input fields use the same control height, corner radius, and typography as the shortcut and language fields, and selected text remains clearly visible.
- The application picker dialog contains a live search field filtering by name and path, an executable-path action in the header, and loading, empty, error-with-retry, and result states. The results viewport spans the full dialog width so its scrollbar sits in the outer gutter while content insets preserve row alignment. The final row has bottom breathing room when scrolled to the end. Mid-list content is clipped by the dialog edge. Clicking outside does not dismiss the dialog.
- The color picker dialog has a non-dismissible barrier. It previews color through the preferences controller, affecting overlays and the app theme; closing without confirming restores the original color, while confirmation persists it. RGBA and HEX fields use a clearly visible text selection highlight.

## Error Handling and Logging

- Failed settings commands retain their previous state when a platform side effect or persistence fails.
- Preference loading tolerates missing, corrupt, or legacy JSON by falling back to defaults and writing them back. Missing fields default to system language, default dog ear size, and an empty auto-pin list.
- Native wrappers return success or failure; callers verify results before changing state.
- Installed-app enumeration failures produce a picker error state with retry. Cancelling an executable-path dialog leaves rules unchanged.

## Testing

- Platform contracts are replaced with fakes in tests.
- Unit tests cover preference persistence and legacy/corrupt fallback, settings commands and failure rollback (shortcut, autostart, color and size preview/commit, theme, language/tray labels, tray visibility, auto-pin normalization, reset), pinning and auto-pin reconciliation, and overlay size/DPI calculations.
- Tests focus on behavior and state invariants.
