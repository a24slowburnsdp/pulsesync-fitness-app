import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/workout_provider.dart';

class WeeklyActivityChart extends StatelessWidget {
  final List<DailyActivityPoint> points;

  const WeeklyActivityChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final maxMinutes = points.fold<int>(
      30,
          (prev, p) => math.max(prev, p.minutes),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '7 Day Active Minutes',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                Icon(Icons.bar_chart_rounded, color: AppTheme.primaryTeal),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 145,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(points.length, (index) {
                  final point = points[index];
                  final isToday = index == points.length - 1;
                  final ratio = (point.minutes / maxMinutes).clamp(0.0, 1.0);

                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          point.minutes > 0 ? '${point.minutes}m' : '',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Flexible(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: ratio),
                            duration: const Duration(milliseconds: 600),
                            builder: (context, val, _) {
                              return Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  width: 22,
                                  height: math.max(6, val * 95),
                                  decoration: BoxDecoration(
                                    color: point.minutes == 0
                                        ? Colors.grey.shade200
                                        : (isToday
                                        ? AppTheme.accentCoral
                                        : AppTheme.primaryTeal),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          point.dayLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                            isToday ? FontWeight.w700 : FontWeight.w500,
                            color: isToday
                                ? AppTheme.accentCoral
                                : AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}