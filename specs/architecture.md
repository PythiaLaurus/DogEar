# DogEar Architecture

This document is the architectural source of truth for the repository.

## Scope

- DogEar is a Windows-only Flutter desktop app (`apps/dogear`). Do not add mobile, web, or macOS branches.
- Product behavior: a global hotkey pins or unpins the window under the mouse cursor; pinned windows are raised to topmost and get a native corner overlay; settings cover shortcut, overlay color, theme mode, close-to-tray, tray icon visibility, and autostart.

## Directory Layout

```text
apps/dogear/lib/
  main.dart                     composition root: single instance, window bootstrap, preload preferences, ProviderScope overrides
  app/
    app.dart                    DogEarApp: MaterialApp, themes, startup trigger
    app_startup.dart            one-shot startup orchestration (tray init, initial preference effects)
    app_window_controller.dart  main window lifecycle, close-to-tray, maximize state (normal/maximized)
  core/
    theme/                      ThemeData builder, AppColors ThemeExtension, AppTextStyles derived from Theme
    widgets/                    shared UI: app bar, shortcut recorder, color picker
  features/
    settings/
      domain/                   UserPreferencesState (immutable, JSON serializable) and defaults
      data/                     PreferencesRepository over PreferencesStore
      application/              UserPreferencesController (single source of truth for settings)
      presentation/             SettingsPage and settings widgets
    window_pinning/
      domain/                   PinnedWindow model
      application/              WindowPinningController (pinned window list and toggle pipeline)
  platform/
    *.dart                      capability contracts and Riverpod providers
    windows/                    Win32 / plugin implementations of the contracts
```

### Dependency Rules

- `main.dart` and `app/` may import anything. They are the composition root and lifecycle layer.
- `features/*/domain` and `features/*/application` must not import `win32`, `window_manager`, `hotkey_manager`, `tray_manager`, or `shared_preferences`. They depend on contracts in `lib/platform/` through Riverpod providers.
- `platform/*.dart` contracts use primitive handles (`int windowHandle`) and value types, never `HWND` or feature presentation widgets.
- `platform/windows/` is the only code that talks to Win32; plugin-backed implementations live beside the contracts' providers.
- `core/` holds reusable theme and widgets only; it must not import `features/` or `platform/windows/`.
- No top-level mutable singletons. Every platform capability is a class instance supplied by a Riverpod provider and replaceable in tests.

## Platform Contracts

- `PreferencesStore`: `readJson(key)`, `writeJson(key, value)`. Default implementation uses `SharedPreferencesAsync`.
- `HotkeyService`: `register(hotKey, onPressed)`, `unregister(hotKey)`, `pause()`, `resume()`, `unregisterAll()`. One handler per hotkey; pause unregisters while retaining bindings.
- `TrayService`: `initialize({onShow, onHide, onExit})`, `setVisible(bool)`, `dispose()`. Implemented with the native `TrayIcon` API from official `tray_manager` (backed by `nativeapi`), not the legacy `trayManager` API. Hiding and re-showing toggles visibility without recreating the icon, so menu, tooltip, and listeners remain intact. On Windows, `TrayManagerService` selects an exact-size PNG (`assets/system/tray_icon_<size>.png`) matching the system small-icon metric so `nativeapi`'s GDI+ HICON path does not scale or produce translucent-edge fringes; `tray_icon.ico` remains the fallback.
- `AutostartService`: `isEnabled()`, `setEnabled(bool)` returning success. Implementation uses the per-user Task Scheduler logon task `DogEarAutostartTask` (`schtasks /create ... /sc onlogon /rl highest`) running `"<executable>" --silent`, so the elevation-requiring app starts at sign-in without a UAC prompt. Applying the setting also removes the legacy `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\DogEar` value; `AppStartup` applies the saved autostart state on every launch to reconcile it with the task.
- `WindowService`: `foregroundWindowHandle`, `toggleUnderCursorTopmost()`, `getProcessName(handle)`, `setTopmost(handle, topmost)`, `setForegroundWindow(handle)`. Handles are opaque non-zero integers; `0` means none.
- `OverlayService`: `onTargetDestroyed` callback, `addOverlay(targetHandle)`, `removeOverlay(targetHandle)`, `updateColor(color)`, `dispose()`. Implementation owns native overlay windows, a window-class registration, and WinEvent hooks.

## State Ownership

- `UserPreferencesController` is the single source of truth for all user settings, including `themeMode`. Initial state is preloaded in `main.dart` before `runApp` and injected through `initialPreferencesProvider`, so the UI never renders defaults before saved values load.
- Settings mutations are explicit async commands. Each command applies the platform side effect, keeps the old state on failure, updates state, and persists through `PreferencesRepository`.
- `WindowPinningController` owns only the immutable list of `PinnedWindow(handle, processName)`. It never stores native handles beyond the opaque id and never imports Win32 types. The overlay service callback removes destroyed windows from state.
- `AppWindowController` owns main window events, maximize state, and close behavior through `window_manager`'s native `Window` API (`package:window_manager/window_manager.dart`, not the deprecated `legacy.dart` bridge). A `WindowCloseRequestedEvent` is cancelled and the window hidden when `closeToTray` is enabled; otherwise the close proceeds. Tray "Exit" closes without close-to-tray.
- The main window must not use a Flutter-drawn custom window frame, transparent margin, custom radius, or `setAsFrameless()`. On Windows 11 the native frame (`TitleBarStyle.hidden`, without `setAsFrameless`) provides DWM rounded corners and edge resizing; the custom app bar only provides drag-to-move and caption buttons.
- Silent startup (`--silent`, used by autostart) must not show the main window at any point. `main.dart` configures the native `Window` before `runApp` and uses the native will-show hook for one shot to suppress the Flutter runner's first-frame automatic `Show()`; non-silent launches rely on the runner showing the window after the first frame. Tray/panel show actions must work after a silent start.
- `AppStartup` runs once after the first frame: clears stale hotkey registrations, initializes the tray with window callbacks, applies tray visibility, and applies the saved shortcut, overlay color, and autostart state.
- Pinning failures never escalate privileges or relaunch the app. To pin elevated windows the user launches DogEar as administrator, as documented in `README.md`.
- Close button in the app bar calls `requestClose()` on `AppWindowController`; it must not decide close-to-tray behavior itself.

## Native Layer Rules

- `NativeWindowBridge` and `NativeOverlayOrchestrator` are instance classes injected with their dependencies; no module-level singletons.
- Controllers never hold long-lived `calloc` pointers. Native memory is allocated and freed within the same call, including monitor/work-area queries.
- Overlay hooks register only the required events (`EVENT_OBJECT_DESTROY`, `EVENT_OBJECT_SHOW`, `EVENT_OBJECT_HIDE`, `EVENT_OBJECT_LOCATIONCHANGE`) instead of one broad range, and are filtered to `OBJID_WINDOW` targets.
- Overlay class registration and unregistration use the same module instance handle.
- Native call logging is debug-only.

## Theme and UI

- `MaterialApp` defines `theme`, `darkTheme`, and `themeMode` from `UserPreferencesState.themeMode`. There is no custom platform-brightness provider.
- `AppColors` is a `ThemeExtension` attached to both themes. `AppTextStyles` is derived from the active `AppColors` through a `BuildContext` extension. Widgets never watch theme providers.
- The app has one screen, so `go_router` is not used.
- Color picker dialogs keep preview state inside the dialog and only commit through the preferences controller on confirm.

## Error Handling and Logging

- Preference commands keep their previous state when applying a platform side effect or persisting fails.
- Preference loading tolerates missing, corrupt, or legacy JSON by falling back to defaults and writing them back.
- Native wrappers return success/failure values; callers check them before mutating app state.

## Testing

- Platform contracts are always replaced by fakes in tests.
- Required unit coverage: preference JSON round-trip and corrupt-data fallback, repository save, `UserPreferencesController` updates and failure rollback (shortcut, autostart, color/theme/tray), `WindowPinningController` add/remove/destroyed-window flows.
- Widget tests cover rendering the settings page with overridden providers and a fake platform layer.
