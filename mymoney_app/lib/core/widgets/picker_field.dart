import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'form_helpers.dart';

class PickerOption<T> {
  const PickerOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.color,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color? color;
}

class _Picked<T> {
  const _Picked(this.value);
  final T? value;
}

/// Pengganti dropdown: field yang membuka bottom sheet berisi daftar pilihan.
class PickerField<T> extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Pilih',
    this.allowClear = false,
    this.clearLabel = 'Tanpa pilihan',
    this.errorText,
  });

  final String label;
  final List<PickerOption<T>> options;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String placeholder;
  final bool allowClear;
  final String clearLabel;
  final String? errorText;

  PickerOption<T>? get _selected {
    for (final option in options) {
      if (option.value == value) return option;
    }
    return null;
  }

  Future<void> _open(BuildContext context) async {
    final result = await showAppSheet<_Picked<T>>(
      context,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: SheetHeader(title: label),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (allowClear)
                      ListTile(
                        leading: const Icon(Icons.block, color: AppColors.textMuted),
                        title: Text(clearLabel),
                        onTap: () => Navigator.of(ctx).pop(_Picked<T>(null)),
                      ),
                    for (final option in options)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              (option.color ?? AppColors.primary).withValues(alpha: 0.18),
                          child: Icon(
                            option.icon ?? Icons.circle,
                            size: 18,
                            color: option.color ?? AppColors.primary,
                          ),
                        ),
                        title: Text(option.label),
                        subtitle: option.subtitle == null ? null : Text(option.subtitle!),
                        trailing: option.value == value
                            ? const Icon(Icons.check_circle, color: AppColors.primary)
                            : null,
                        onTap: () => Navigator.of(ctx).pop(_Picked<T>(option.value)),
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null) onChanged(result.value);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _open(context),
      child: InputDecorator(
        decoration: appInputDecoration(label, errorText: errorText),
        child: Row(
          children: [
            if (selected?.icon != null) ...[
              Icon(selected!.icon, size: 18, color: selected.color ?? AppColors.primary),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                selected?.label ?? placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected == null ? AppColors.textMuted : AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
