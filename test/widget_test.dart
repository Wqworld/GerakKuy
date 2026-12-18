import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/main.dart';

void main() {
  testWidgets('Dashboard renders activities and toggles Start Activity', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('Morning Run'), findsOneWidget);
    expect(find.text('Start Activity'), findsOneWidget);

    await tester.tap(find.text('Start Activity'));
    await tester.pump();

    expect(find.text('Stop Activity'), findsOneWidget);
  });
}
