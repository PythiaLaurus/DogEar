import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../platform/overlay_metrics.dart';
import '../../application/user_preferences.dart';

/// Compact slider and numeric input for the dog ear logical size.
class DogEarSizeSelector extends ConsumerStatefulWidget {
  const DogEarSizeSelector({super.key, required this.size});

  final int size;

  @override
  ConsumerState<DogEarSizeSelector> createState() => _DogEarSizeSelectorState();
}

class _DogEarSizeSelectorState extends ConsumerState<DogEarSizeSelector> {
  late final TextEditingController _sizeController;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _sizeController = TextEditingController(
      text: '${clampOverlayLogicalSize(widget.size)}',
    );
    _focusNode = FocusNode()..addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant DogEarSizeSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && oldWidget.size != widget.size) {
      _setSizeText(clampOverlayLogicalSize(widget.size));
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChanged);
    _focusNode.dispose();
    _sizeController.dispose();
    super.dispose();
  }

  void _setSizeText(int size) {
    final text = '$size';
    if (_sizeController.text == text) return;
    _sizeController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _handleFocusChanged() {
    if (mounted) setState(() {});
    if (_focusNode.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_focusNode.hasFocus) return;
        _sizeController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _sizeController.text.length,
        );
      });
      return;
    }
    _commitTypedSize();
  }

  void _commitTypedSize() {
    final currentSize = clampOverlayLogicalSize(widget.size);
    final parsed = int.tryParse(_sizeController.text.trim());
    final nextSize = parsed == null
        ? currentSize
        : clampOverlayLogicalSize(parsed);
    _setSizeText(nextSize);
    unawaited(
      ref
          .read(userPreferencesControllerProvider.notifier)
          .updateDogEarSize(nextSize),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = clampOverlayLogicalSize(widget.size);
    final sizeController = ref.read(userPreferencesControllerProvider.notifier);
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;
    final accent = Theme.of(context).colorScheme.primary;
    final selectionColor = Color.alphaBlend(
      appColors.textPrimary.withValues(alpha: 0.18),
      appColors.primary,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 190,
          height: 40,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                activeTrackColor: accent,
                inactiveTrackColor: accent.withValues(alpha: 0.16),
                thumbColor: accent,
                overlayColor: accent.withValues(alpha: 0.12),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                trackShape: const RoundedRectSliderTrackShape(),
                tickMarkShape: SliderTickMarkShape.noTickMark,
                showValueIndicator: ShowValueIndicator.never,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Slider(
                value: size.toDouble(),
                min: UserPrefsDefaults.dogEarSizeMin.toDouble(),
                max: UserPrefsDefaults.dogEarSizeMax.toDouble(),
                divisions:
                    UserPrefsDefaults.dogEarSizeMax -
                    UserPrefsDefaults.dogEarSizeMin,
                semanticFormatterCallback: (value) => '${value.round()}',
                onChanged: (value) =>
                    sizeController.previewDogEarSize(value.round()),
                onChangeEnd: (value) =>
                    unawaited(sizeController.updateDogEarSize(value.round())),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 46,
          height: 40,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _sizeController,
            builder: (context, value, child) {
              final selection = value.selection;
              final allSelected =
                  value.text.isNotEmpty &&
                  selection.isValid &&
                  !selection.isCollapsed &&
                  selection.start == 0 &&
                  selection.end == value.text.length;
              return Container(
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: allSelected ? selectionColor : appColors.primary,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _focusNode.hasFocus ? accent : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: TextSelectionTheme(
                  data: TextSelectionTheme.of(context).copyWith(
                    selectionColor: allSelected
                        ? Colors.transparent
                        : selectionColor,
                  ),
                  child: child!,
                ),
              );
            },
            child: SizedBox(
              height: 28,
              child: TextField(
                controller: _sizeController,
                focusNode: _focusNode,
                textAlign: TextAlign.center,
                textAlignVertical: TextAlignVertical.center,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                maxLength: 2,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: appTextStyles.control.copyWith(
                  height: 2,
                  leadingDistribution: TextLeadingDistribution.even,
                ),
                cursorColor: accent,
                cursorWidth: 1.5,
                cursorHeight: 16,
                onSubmitted: (_) {
                  _commitTypedSize();
                  _focusNode.unfocus();
                },
                onTapOutside: (_) => _focusNode.unfocus(),
                decoration: const InputDecoration(
                  counterText: '',
                  isDense: true,
                  isCollapsed: true,
                  contentPadding: EdgeInsets.zero,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
