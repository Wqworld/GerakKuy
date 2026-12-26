import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/main.dart';

void main() {
  testWidgets('Full Run flow opens Detail, Share Studio, and deletes activity', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Dashboard starts clean with no hardcoded dummy activities.
    expect(find.text('Workouts'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('0 sessions'), findsOneWidget);
    expect(
      find.text('Belum ada aktivitas. Tekan Start Activity untuk mulai.'),
      findsOneWidget,
    );

    // Open Choose Activity drawer and start Run setup.
    await tester.tap(find.text('Start Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Activity'), findsOneWidget);

    await tester.tap(find.text('Start Run'));
    await tester.pumpAndSettle();
    expect(find.text('Route Templates'), findsOneWidget);
    expect(find.text('Rute'), findsOneWidget);
    expect(find.text('GPX'), findsOneWidget);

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

    expect(find.text('1 sessions'), findsOneWidget);
    expect(find.text('City Park Loop'), findsOneWidget);

    // Tapping saved card opens Detail -> Share PNG -> back -> Delete -> 0 sessions.
    await tester.tap(find.text('City Park Loop'));
    await tester.pumpAndSettle();
    expect(find.text('Share PNG'), findsOneWidget);

    await tester.tap(find.text('Share PNG'));
    await tester.pumpAndSettle();
    expect(find.text('Share Activity'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Hapus aktivitas ini?'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('0 sessions'), findsOneWidget);
  });

  testWidgets('Calendar sheet and See all page render cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.calendar_today_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Aktivitas Bulan Ini'), findsOneWidget);
    expect(find.text('0 hari beruntun'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.text('All Activities'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Hiking'), findsOneWidget);
  });

  testWidgets('Creates custom Gym template, tests cancel guard, logs reps, and rests', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Choose Gym from drawer.
    await tester.tap(find.text('Start Activity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gym'));
    await tester.pump();
    await tester.tap(find.text('Start Gym'));
    await tester.pumpAndSettle();

    expect(find.text('Gym Templates'), findsOneWidget);

    // Create a new Gym template dynamically.
    await tester.tap(find.text('Baru'));
    await tester.pumpAndSettle();
    expect(find.text('Template Gym Baru'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nama rutinitas (mis. Push Day)'),
      'Push Day',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama gerakan (mis. Squat)'),
      'Overhead Press',
    );
    await tester.ensureVisible(find.text('Simpan Template'));
    await tester.tap(find.text('Simpan Template'));
    await tester.pumpAndSettle();

    expect(find.text('Push Day'), findsOneWidget);

    // Start workout and verify cancel confirmation guard keeps session alive.
    await tester.tap(find.text('Start Gym Workout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Batalkan Aktivitas?'), findsOneWidget);
    await tester.tap(find.text('Lanjutkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('0/3 sets'), findsOneWidget);

    // Bump reps on S1 (12 -> 13) and mark S1 complete -> starts Rest timer.
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pump();
    expect(find.text('13 r'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.radio_button_unchecked_rounded).first);
    await tester.pump();
    expect(find.text('1/3 sets'), findsOneWidget);
    expect(find.textContaining('Rest '), findsOneWidget);

    // Finish workout and verify summary reflects actual sets & reps.
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();
    expect(find.text('1 sets'), findsOneWidget);
    expect(find.text('13 reps'), findsOneWidget);
  });

  testWidgets('Profile tab shows Personal Records and opens AuthPage validation flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Personal Records'), findsOneWidget);
    expect(find.text('Mode Offline'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Atau masuk dengan Email'), findsOneWidget);

    await tester.tap(find.text('Atau masuk dengan Email'));
    await tester.pumpAndSettle();

    expect(find.text('Akun GerakKuy'), findsOneWidget);
    expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
    await tester.tap(find.text('Daftar'));
    await tester.pump();
    await tester.ensureVisible(find.text('Buat Akun'));
    await tester.tap(find.text('Buat Akun'));
    await tester.pump();
    expect(find.text('Nama lengkap tidak boleh kosong.'), findsOneWidget);

    await tester.ensureVisible(find.text('Lanjut Tanpa Akun'));
    await tester.tap(find.text('Lanjut Tanpa Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Personal Records'), findsOneWidget);
  });
}
