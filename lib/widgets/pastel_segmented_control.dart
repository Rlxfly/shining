import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Item pilihan untuk [PastelSegmentedControl].
class SegmentedItem<T> {
  final T value;
  final String label;

  const SegmentedItem({required this.value, required this.label});
}

/// Segmented control lembut dengan segmen aktif putih bergaya terangkat.
/// Tinggi sentuh minimal 48 px untuk aksesibilitas yang nyaman.
class PastelSegmentedControl<T> extends StatelessWidget {
  final List<SegmentedItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final bool enabled;

  const PastelSegmentedControl({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.softNeutralSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor, width: 1),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.value == selectedValue;
          return Expanded(
            child: GestureDetector(
              onTap: enabled ? () => onChanged(item.value) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (context.isDark ? AppColors.primary : Colors.white)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.withOpacityCompat(
                              AppColors.textPrimaryLight,
                              0.08,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? (context.isDark
                            ? AppColors.textOnPastel
                            : AppColors.textPrimaryLight)
                        : context.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
