# DogEar Architecture

This document is the architectural source of truth for the repository.

## Scope

- DogEar is a Windows-only Flutter desktop app (`apps/dogear`). Do not add mobile, web, or macOS branches.
- Product behavior: a global hotkey pins or unpins the window under the mouse cursor; pinned windows are raised to topmost and get a native corner overlay. A panel/dashboard provides Settings, Pinned, and Auto-pin pages.
- Settings cover the shortcut, dog ear color, dog ear size, theme mode, interface language, close-to-tray, tray icon visibility, and autostart. Auto-pin rules keep matching applications pinned on startup and whenever their windows appear.
- The interface is localized in English and Simplified Chinese, with a system-language option. The accent color follows the selected dog ear color.

## Directory Layout

```text
apps/dogear/lib/
  main.dart                     composition root: single instance, window bootstrap, preload preferences, ProviderScope overrides
  app/
    app.dart                    DogEarApp: MaterialApp, dynamic themes, locale, startup trigger
    app_startup.dart            one-shot startup orchestration (tray init, initial preference effects, auto-pin reconcile)
    app_window_controller.dart  main window lifecycle, close-to-tray, maximize state (normal/maximized)
  core/
    theme/                      ThemeData builder, AppColors ThemeExtension, AppTextStyles and font families
    widgets/                    shared UI: app bar, shortcut recorder, color picker, panel controls, theme selector
  features/
    dashboard/
      presentation/             DashboardPage, page switcher, Settings/Pinned/Auto-pin tabs, app picker dialog
    settings/
      domain/                   UserPreferencesState, defaults, SettingsItem/Category, AutoPinApp
      data/                     PreferencesRepository over PreferencesStore
      application/              UserPreferencesController (single source of truth for settings)
      presentation/             settings body and preference widgets
    window_pinning/
      domain/                   PinnedWindow model
      application/              WindowPinningController (pinned list, hotkey toggle, auto-pin watcher)
  l10n/                         AppLanguage, AppLocalizations keyed strings, localization delegate
  platform/
    *.dart                      capability contracts, overlay metrics, Riverpod providers
    windows/                    Win32 / plugin implementations of the contracts
```

### Dependency Rules

- `main.dart` and `app/` may import anything. They are the composition root and lifecycle layer.
- `features/*/domain` and `features/*/application` must not import `win32`, `window_manager`, `hotkey_manager`, `tray_manager`, or `shared_preferences`. They depend on contracts in `lib/platform/` through Riverpod providers.
- `platform/*.dart` contracts use primitive handles (`int windowHandle`) and value types, never `HWND` or feature presentation widgets.
- `platform/windows/` is the only code that talks to Win32; plugin-backed implementations live beside the contracts' providers. Pure metric helpers under `platform/` stay free of native calls.
- `core/` holds reusable theme and widgets only; it must not import `features/` or `platform/windows/`. It may import `l10n/` for shared labels.
- Every platform capability is a class instance supplied by a Riverpod provider and replaceable in tests. Native callback trampolines may reference the single active callback owner, but no capability or service is a mutable global singleton.

## Platform Contracts

- `PreferencesStore`: `readJson(key)`, `writeJson(key, value)`. Default implementation uses `SharedPreferencesAsync`.
- `HotkeyService`: `register(hotKey, onPressed)`, `unregister(hotKey)`, `pause()`, `resume()`, `unregisterAll()`. One handler per hotkey; pause unregisters while retaining bindings.
- `TrayService`: `initialize({onShow, onHide, onExit})`, `setVisible(bool)`, `setLabels({open, hide, exit})`, `dispose()`. Implemented with the native `TrayIcon` API from official `tray_manager` (backed by `nativeapi`), not the legacy `trayManager` API. Hiding and re-showing toggles visibility without recreating the icon, so menu, tooltip, and listeners remain intact. Menu labels are updated in place when the interface language changes. On Windows, `TrayManagerService` selects an exact-size PNG (`assets/system/tray_icon_<size>.png`) matching the system small-icon metric so `nativeapi`'s GDI+ HICON path does not scale or produce translucent-edge fringes; `tray_icon.ico` remains the fallback.
- `AutostartService`: `isEnabled()`, `setEnabled(bool)` returning success. Implementation uses the per-user Task Scheduler logon task `DogEarAutostartTask` (`schtasks /create ... /sc onlogon /rl highest`) running `"<executable>" --silent`, so the elevation-requiring app starts at sign-in without a UAC prompt. Applying the setting also removes the legacy `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\DogEar` value; `AppStartup` applies the saved autostart state on every launch to reconcile it with the task.
- `WindowService`: `foregroundWindowHandle`, `toggleUnderCursorTopmost()`, `getProcessName(handle)`, `setTopmost(handle, topmost)`, `setForegroundWindow(handle)`, `describeWindow(handle)`, `listVisibleWindows()`, `setWindowShownHandler(callback)`, `dispose()`. Handles are opaque non-zero integers; `0` means none.
  - `WindowInfo` carries `handle`, `title`, `processName`, and `executablePath`.
  - Window enumeration selects visible, unowned, non-tool, top-level windows with a non-empty title. Unowned excludes owned dialogs and popups.
  - Shown notifications listen to top-level show events and accept an unowned visible window before a title is assigned, falling back to the process name.
- `OverlayService`: `onTargetDestroyed` callback, `addOverlay(targetHandle)`, `removeOverlay(targetHandle)`, `updateColor(color)`, `updateLogicalSize(logicalSize)`, `dispose()`. Implementation owns native overlay windows, a window-class registration, and WinEvent hooks.
  - Overlay physical size is derived from the configured logical size (12 to 40, default 20) and the target window's DPI relative to the standard 96 DPI baseline. Changing the logical size resizes every tracked overlay immediately; new overlays use the current value. Region polygons and window dimensions are rebuilt when the size or target DPI changes.
  - The overlay stays anchored to the target's extended-frame top-right corner and is re-evaluated on target show and location-change events.
- `InstalledAppsService`: `listInstalledApps()` returns `InstalledApp(name, executablePath)` entries from Start Menu shortcuts whose targets are existing `.exe` files. Entries are de-duplicated by normalized path and exclude uninstall, readme, documentation, and website shortcuts. Enumeration failures propagate to the caller so the picker can show a retry state.
- `FileDialogService`: `pickExecutable()` opens the native Windows Open File dialog filtered to executables and returns the selected path, or `null` when cancelled. The blocking dialog runs off the UI isolate so the Flutter panel stays responsive.

## State Ownership

- `UserPreferencesController` is the single source of truth for all user settings: shortcut, dog ear color, dog ear size, close-to-tray, tray icon visibility, autostart, theme mode, interface language, and auto-pin application rules. Initial state is preloaded in `main.dart` before `runApp` and injected through `initialPreferencesProvider`, so the UI never renders defaults before saved values load.
- Settings mutations are explicit async commands. Each command applies the platform side effect, keeps the old state on failure, updates state, and persists through `PreferencesRepository`.
  - Size values outside the supported range are clamped. `previewDogEarSize` updates in-memory state and all existing overlays without persisting; committing on slider release persists the value. Reset restores the default size and resizes overlays.
  - `updateLanguage` persists the language and updates tray menu labels immediately.
  - Auto-pin commands normalize executable paths case-insensitively and compare with forward and backward slashes treated alike. Adding duplicate rules is a no-op; removing a rule stops future automatic pinning without unpinning windows that are already pinned.
  - Color preview updates the in-memory color and overlay without persisting. Cancelling a preview restores the original color and overlay; confirming persists the color. The app theme follows the same in-memory color during preview. Size preview follows the same in-memory pattern while dragging and persists on release.
- `WindowPinningController` owns the immutable list of `PinnedWindow(handle, title, processName, executablePath)` and never stores native handles beyond the opaque id or imports Win32 types.
  - Hotkey toggling pins or unpins the window under the cursor. Pinning creates the overlay and records window details; unpinning removes the overlay and clears topmost state.
  - `unpin(handle)` and `unpinMany(handles)` clear topmost state, remove overlays, and drop the windows from state.
  - Auto-pin reconciliation listens to rule changes and window-shown events. Matching uses the normalized executable path. Existing visible matching windows are pinned when rules change or at startup; newly shown matching windows are pinned as they appear.
  - Pin failures never add state. If overlay creation fails after setting topmost, topmost is reverted and no pinned window is recorded.
  - The overlay service callback removes destroyed target windows from state.
- `AppWindowController` owns main window events, maximize state, and close behavior through `window_manager`'s native `Window` API (`package:window_manager/window_manager.dart`, not the deprecated `legacy.dart` bridge). A `WindowCloseRequestedEvent` is cancelled and the window hidden when `closeToTray` is enabled; otherwise the close proceeds. Tray "Exit" closes without close-to-tray.
- The main window must not use a Flutter-drawn custom window frame, transparent margin, custom radius, or `setAsFrameless()`. On Windows 11 the native frame (`TitleBarStyle.hidden`, without `setAsFrameless`) provides DWM rounded corners and edge resizing; the custom app bar only provides drag-to-move and caption buttons.
- Silent startup (`--silent`, used by autostart) must not show the main window at any point. `main.dart` configures the native `Window` before `runApp` and uses the native will-show hook for one shot to suppress the Flutter runner's first-frame automatic `Show()`; non-silent launches rely on the runner showing the window after the first frame. Tray/panel show actions must work after a silent start.
- `AppStartup` runs once after the first frame: clears stale hotkey registrations, initializes the tray with window callbacks, applies tray visibility, applies the saved shortcut, overlay color, tray labels, and autostart state, then reconciles auto-pin rules against visible windows.
- Pinning failures never escalate privileges or relaunch the app. To pin elevated windows the user launches DogEar as administrator, as documented in `README.md` and `README.zh-CN.md`.
- Close button in the app bar calls `requestClose()` on `AppWindowController`; it must not decide close-to-tray behavior itself.

## Native Layer Rules

- `NativeWindowBridge` and `NativeOverlayOrchestrator` are instance classes injected with their dependencies; no module-level service singletons.
- Controllers never hold long-lived `calloc` pointers. Native memory is allocated and freed within the same call, including monitor/work-area queries.
- Overlay hooks register only the required events (`EVENT_OBJECT_DESTROY`, `EVENT_OBJECT_SHOW`, `EVENT_OBJECT_HIDE`, `EVENT_OBJECT_LOCATIONCHANGE`) instead of one broad range, and are filtered to `OBJID_WINDOW` targets. The window-service shown hook filters to unowned, non-tool, visible top-level windows.
- Overlay class registration and unregistration use the same module instance handle.
- Native call logging is debug-only.

## Theme and UI

- `MaterialApp` watches `themeMode`, `language`, and `dogEarColorArgb` from user preferences. It defines `theme`, `darkTheme`, `themeMode`, `locale`, `supportedLocales`, and localization delegates.
- `buildAppTheme(brightness, accentColor)` strips alpha from the dog ear color, derives a Material `ColorScheme` from it, and overrides `primary` with the selected color and `onPrimary` with a contrasting foreground. All accent-colored controls, headings, switches, selection indicators, and focus borders use `colorScheme.primary`, so the overlay and app accent stay in sync.
- `AppColors` is a neutral light/dark `ThemeExtension` attached to both themes. `AppTextStyles` is derived from the active `AppColors` through a `BuildContext` extension. Widgets never watch theme providers.
- Bundled `NotoSans` is the primary Latin family with `NotoSansSC` as the CJK fallback. The theme's text styles, list-tile text styles, and `AppTextStyles` apply both families so Chinese text does not fall back to an unrelated system font.
- Interface strings live in `AppLocalizations` keyed maps for English and Simplified Chinese. `AppLanguage` supports system, Simplified Chinese, and English; system resolves through the platform locale. The main panel title displays the application name `DogEar` in both languages. Simplified Chinese copy uses 折角 for the dog-ear concept (`折角颜色`), while English keeps Dog Ear terminology.
- The app has one screen with in-place page switching, so `go_router` is not used.
- `DashboardPage` renders a Cupertino-style segmented page switcher with Settings, Pinned, and Auto-pin pages.
  - Settings keeps the existing preference controls and adds language selection. Appearance places Dog Ear Size directly below Dog Ear Color using the same title-only row style as App Theme: a longer, slightly thicker accent slider (12 to 40, integer steps, default 20) and a compact numeric input that matches the 40-pixel height, 10-pixel corner radius, and normal control text style of the language and shortcut fields. Dragging previews the size on existing overlays and release persists it; typed values clamp to the range and commit on submit or focus loss. The language picker is a dropdown menu rather than a segmented control so additional languages fit without relayout. The theme selector, shortcut recorder, and language selector share the same 40-pixel control height, and the language selector uses a 14-pixel left inset and a 10-pixel right inset around its trailing arrow so the icon does not make the right side feel wider than the left. Its hover highlight uses the same 10-pixel rounded corners as the button. Language changes apply immediately without restarting.
  - Pinned lists each pinned window's title, handle, process name, and executable path with a leading checkbox. Rows are clickable to toggle selection, row text is selectable, and select-all/clear-selection is available. Unpin and auto-pin selected actions are text buttons disabled when nothing is selected. Auto-pin selected adds deduplicated rules for the selected windows.
  - Auto-pin lists saved rules with leading checkboxes, selectable text, clickable rows, select-all/clear-selection, a Custom application action, and a Remove action disabled without a selection.
- Compact text action buttons (select all, unpin, add/remove, choose path, retry) use standard visual density with 10-by-5 padding, a 1.2 line height distributed evenly, and a 27-pixel minimum height. The shared minimum height keeps action bars with and without leading icons aligned across tabs, and hover and focus backgrounds center CJK and Latin labels vertically.
- All newly added clickable controls resolve to the click cursor while enabled: page switcher, theme selector, language button and menu items, window and auto-pin rows, picker rows, and text action buttons. Disabled actions defer to the default cursor.
- The application picker dialog has a live search field filtering installed apps by name and path, an executable-path action in the header to the right of the dialog title and before the close button, and loading, empty, error-with-retry, and result states. The results list follows the search field directly; its 4-pixel top inset keeps the first result close to the search field, and its 16-pixel bottom inset gives the last result breathing room when scrolled to the end. The list viewport spans the full dialog width and its scrollbar uses a 6-pixel cross-axis margin in the right gutter, while the list's 20-pixel horizontal sliver padding keeps item visual margins unchanged. The list viewport reaches the dialog's bottom edge so scrolling content mid-list is clipped naturally by the dialog background. Clicking outside the dialog does not dismiss it.
- The color picker dialog has a non-dismissible barrier. It previews the selected color live through the preferences controller (overlay and app theme), restores the original color when closed without confirming, and persists only when Done is activated. RGBA and HEX input fields use a stronger neutral selection fill blended from the foreground text color at 18% over the dialog background so selected text remains obvious in both light and dark themes.

## Error Handling and Logging

- Preference commands keep their previous state when applying a platform side effect or persisting fails.
- Preference loading tolerates missing, corrupt, or legacy JSON by falling back to defaults and writing them back; missing language and auto-pin fields default to system language and an empty rule list.
- Native wrappers return success/failure values; callers check them before mutating app state.
- Installed-app enumeration failures surface as a picker error state with retry. A cancelled executable-path dialog leaves rules unchanged.

## Testing

- Platform contracts are always replaced by fakes in tests.
- Required unit coverage: preference JSON round-trip and legacy/corrupt-data fallback, repository save, `UserPreferencesController` updates and failure rollback (shortcut, autostart, color preview/cancel/confirm, size preview/commit/clamp, theme, language/tray labels, tray visibility, auto-pin deduplication/removal, reset), `WindowPinningController` add/remove/destroyed-window, multi-unpin, and auto-pin reconciliation flows, and overlay logical-size scaling, clamping, and DPI conversion.
- Tests target behavior and state invariants. Do not add assertions on interface copy, layout metrics, hover shapes, or cursor styling.
