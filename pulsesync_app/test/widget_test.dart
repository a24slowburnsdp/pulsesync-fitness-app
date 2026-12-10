// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pulsesync_app/models/recovery_log_model.dart';
import 'package:pulsesync_app/widgets/readiness_gauge.dart';

void main() {
  test('Readiness score increases with better sleep and energy', () {
    final highScore = RecoveryLogModel.computeReadinessScore(
      sleepHours: 8,
      waterGlasses: 8,
      energyLevel: 5,
      sorenessLevel: 1,
    );
    final lowScore = RecoveryLogModel.computeReadinessScore(
      sleepHours: 4,
      waterGlasses: 2,
      energyLevel: 2,
      sorenessLevel: 5,
    );

    expect(highScore, 100);
    expect(lowScore, lessThan(45));
  });

  testWidgets('ReadinessGauge displays score and recommendation', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReadinessGauge(
            score: 85,
            recommendation: 'Push Hard (High Intensity)',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('85%'), findsOneWidget);
    expect(find.text('Push Hard (High Intensity)'), findsOneWidget);
  });
}
