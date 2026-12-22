import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/main.dart';

void main() {
  testWidgets('Full Run flow opens Share Studio and saves back to Dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    // Bottom navigation tabs render on Dashboard.
    expect(find.text('Workouts'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    // Open Choose Activity drawer and start Run setup.
    await tester.tap(find.text('Start Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Activity'), findsOneWidget);

    await tester.tap(find.text('Start Run'));
    await tester.pumpAndSettle();
    expect(find.text('Route Templates'), findsOneWidget);

    // Start tracking from Run setup.
    await tester.tap(find.text('Start Run'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Pause'), findsOneWidget);

    // Finish tracking and go to summary.
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Activity Complete'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Save Activity'), findsOneWidget);

    // Open Share Studio from summary and exercise controls.
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Share Activity'), findsOneWidget);
    expect(find.text('Photo Overlay'), findsOneWidget);
    expect(find.text('Transparent PNG'), findsOneWidget);

    await tester.ensureVisible(find.text('Transparent PNG'));
    await tester.tap(find.text('Transparent PNG'));
    await tester.pump();
    await tester.ensureVisible(find.text('Centered Route'));
    await tester.tap(find.text('Centered Route'));
    await tester.pump();
    await tester.ensureVisible(find.text('Stats Only'));
    await tester.tap(find.text('Stats Only'));
    await tester.pump();
    await tester.ensureVisible(find.text('White'));
    await tester.tap(find.text('White'));
    await tester.pump();
    expect(find.text('Save PNG'), findsOneWidget);

    // Return to summary and save back to Dashboard.
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Activity'));
    await tester.pumpAndSettle();
    expect(find.text('City Park Loop'), findsOneWidget);
  });

  testWidgets('Tapping Morning Run card opens Share Activity studio', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Morning Run'));
    await tester.pumpAndSettle();

    expect(find.text('Share Activity'), findsOneWidget);
    expect(find.text('6.2 km'), findsOneWidget);
    expect(find.text('31:40'), findsOneWidget);
    expect(find.text('5:06 /km'), findsOneWidget);
  });
}
