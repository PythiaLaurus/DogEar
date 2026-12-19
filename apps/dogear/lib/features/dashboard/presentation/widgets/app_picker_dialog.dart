import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/panel_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../platform/installed_apps_service.dart';
import '../../../../platform/providers.dart';
import '../../../settings/application/user_preferences.dart';

class AppPickerDialog extends ConsumerStatefulWidget {
  const AppPickerDialog({super.key});

  @override
  ConsumerState<AppPickerDialog> createState() => _AppPickerDialogState();
}

class _AppPickerDialogState extends ConsumerState<AppPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<InstalledApp> _apps = const [];
  bool _loading = true;
  bool _failed = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final apps = await ref
          .read(installedAppsServiceProvider)
          .listInstalledApps();
      if (!mounted) return;
      setState(() {
        _apps = apps;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _choosePath() async {
    final path = await ref.read(fileDialogServiceProvider).pickExecutable();
    if (!mounted || path == null || path.trim().isEmpty) return;
    final trimmed = path.trim();
    Navigator.of(context).pop(
      AutoPinApp(
        displayName: appNameFromPath(trimmed),
        executablePath: trimmed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final styles = context.appTextStyles;
    final l10n = context.l10n;
    final accent = Theme.of(context).colorScheme.primary;
    final query = _query.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _apps
        : _apps
              .where(
                (app) =>
                    app.name.toLowerCase().contains(query) ||
                    app.executablePath.toLowerCase().contains(query),
              )
              .toList(growable: false);

    return Dialog(
      backgroundColor: appColors.background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: SizedBox(
          width: 420,
          height: 500,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(l10n.t('picker.title'), style: styles.title),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      visualDensity: VisualDensity.compact,
                      mouseCursor: SystemMouseCursors.click,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _searchController,
                  style: styles.body,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: l10n.t('picker.searchHint'),
                    hintStyle: styles.body.copyWith(
                      color: appColors.textDisabled,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: appColors.textDisabled,
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 38,
                      minHeight: 36,
                    ),
                    filled: true,
                    fillColor: appColors.primary,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: accent, width: 1),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: PanelTextButton(
                    icon: Icons.folder_open_rounded,
                    label: l10n.t('picker.choosePath'),
                    onPressed: _choosePath,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Expanded(
                child: _buildBody(
                  context,
                  filtered,
                  l10n,
                  appColors,
                  styles,
                  accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<InstalledApp> filtered,
    AppLocalizations l10n,
    AppColors appColors,
    AppTextStyles styles,
    Color accent,
  ) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: accent),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.t('picker.loading'),
              style: styles.bodySmall.copyWith(color: appColors.textDisabled),
            ),
          ],
        ),
      );
    }
    if (_failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.t('picker.error'),
              style: styles.bodySmall.copyWith(color: appColors.textDisabled),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            PanelTextButton(
              label: l10n.t('picker.retry'),
              onPressed: _loadApps,
            ),
          ],
        ),
      );
    }
    if (filtered.isEmpty) {
      return Center(
        child: Text(
          l10n.t('picker.empty'),
          style: styles.bodySmall.copyWith(color: appColors.textDisabled),
        ),
      );
    }
    // The list viewport spans the dialog width so its scrollbar sits in the
    // right gutter; horizontal list padding keeps item margins unchanged.
    return ScrollbarTheme(
      data: const ScrollbarThemeData(crossAxisMargin: 6),
      child: ListView.separated(
        padding: const EdgeInsets.only(top: 8, left: 20, right: 20),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 2),
        itemBuilder: (context, index) {
          final app = filtered[index];
          return _InstalledAppRow(
            app: app,
            onTap: () => Navigator.of(context).pop(
              AutoPinApp(
                displayName: app.name,
                executablePath: app.executablePath,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InstalledAppRow extends StatelessWidget {
  const _InstalledAppRow({required this.app, required this.onTap});

  final InstalledApp app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final styles = context.appTextStyles;
    final accent = Theme.of(context).colorScheme.primary;
    final trimmedName = app.name.trim();
    final initial = trimmedName.isEmpty
        ? '?'
        : trimmedName.substring(0, 1).toUpperCase();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        hoverColor: appColors.onHover,
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  initial,
                  style: styles.bodyLarge.copyWith(
                    color: accent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      app.executablePath,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.bodyExtraSmall.copyWith(
                        color: appColors.textDisabled,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
