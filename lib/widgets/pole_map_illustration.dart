import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Peta ilustrasi sederhana lokasi tiang PJU menggunakan [CustomPaint]:
/// jalan putih di atas latar 0xFF80CEFF (25%), pin ungu 0xFFB180FF ber-halo,
/// dan chip label tiang.
class PoleMapIllustration extends StatelessWidget {
  final String label;

  const PoleMapIllustration({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 158,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.withOpacityCompat(AppColors.secondary, 0.25),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.borderColor, width: 1),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _RoadMapPainter(isDark: context.isDark),
              ),
            ),
            // Pin ungu ber-halo di titik lokasi tiang
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.withOpacityCompat(
                          AppColors.accent,
                          0.28,
                        ),
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.withOpacityCompat(
                              AppColors.textOnPastel,
                              0.20,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 20,
                        color: AppColors.textOnPastel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  constraints: const BoxConstraints(maxWidth: 250),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.withOpacityCompat(
                          AppColors.textPrimaryLight,
                          0.12,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textOnPastel,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadMapPainter extends CustomPainter {
  final bool isDark;

  _RoadMapPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final roadColor =
        isDark ? AppColors.withOpacityCompat(Colors.white, 0.85) : Colors.white;

    final mainRoadPaint = Paint()
      ..color = roadColor
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final sideRoadPaint = Paint()
      ..color = AppColors.withOpacityCompat(roadColor, 0.82)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final dashedCenterPaint = Paint()
      ..color = AppColors.withOpacityCompat(AppColors.primary, 0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Jalan utama melengkung dari kiri bawah ke kanan atas
    final mainRoad = Path()
      ..moveTo(-10, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.62,
        size.width + 12,
        size.height * 0.25,
      );
    canvas.drawPath(mainRoad, mainRoadPaint);
    canvas.drawPath(mainRoad, dashedCenterPaint);

    // Persimpangan jalan sekunder
    final sideRoadA = Path()
      ..moveTo(size.width * 0.28, -8)
      ..lineTo(size.width * 0.48, size.height * 0.57)
      ..lineTo(size.width * 0.62, size.height + 10);
    canvas.drawPath(sideRoadA, sideRoadPaint);

    final sideRoadB = Path()
      ..moveTo(size.width * 0.76, size.height * 0.41)
      ..lineTo(size.width + 10, size.height * 0.72);
    canvas.drawPath(sideRoadB, sideRoadPaint);
  }

  @override
  bool shouldRepaint(covariant _RoadMapPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
