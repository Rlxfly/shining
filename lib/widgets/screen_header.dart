import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Header standar tiap layar: teks kecil abu di atas dan judul besar (26 px bold,
/// letter-spacing sedikit rapat) di bawahnya tanpa band berwarna.
class ScreenHeader extends StatelessWidget {
  final String subtitle;
  final String title;
  final Widget? trailing;

  const ScreenHeader({
    super.key,
    required this.subtitle,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      height: 1.15,
                    ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

/// Kartu putih standar dengan sudut 22 dan bayangan lembut.
class PjuCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  const PjuCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? context.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: borderColor ?? context.borderColor,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.withOpacityCompat(
              isDark ? Colors.black : AppColors.textPrimaryLight,
              isDark ? 0.22 : 0.05,
            ),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}
