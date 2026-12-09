import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class ReadinessGauge extends StatelessWidget {
  final int score;
  final String recommendation;
  final double size;

  const ReadinessGauge({
    super.key,
    required this.score,
    required this.recommendation,
    this.size = 180,
  });

  Color _scoreColor(int value) {
    if (value >= 75) return AppTheme.successGreen;
    if (value >= 45) return AppTheme.warningAmber;
    return AppTheme.dangerRed;
  }

  @override
  Widget build(BuildContext context) {
    final clampedScore = score.clamp(0, 100);
    final activeColor = _scoreColor(clampedScore);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clampedScore / 100.0),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) {
            final animatedNumber = (progress * 100).round();
            return SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _ReadinessArcPainter(
                  progress: progress,
                  activeColor: activeColor,
                  trackColor: Colors.grey.shade200,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$animatedNumber%',
                        style: TextStyle(
                          fontSize: size * 0.21,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'READINESS',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                          color: activeColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: activeColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            recommendation,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: activeColor,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadinessArcPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  _ReadinessArcPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 15.0;
    const startAngle = math.pi * 0.75; // 135 degrees
    const totalSweep = math.pi * 1.5; // 270 degree arc in the gauge

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        startAngle,
        totalSweep * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ReadinessArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}