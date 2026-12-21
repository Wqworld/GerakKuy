import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/main.dart';

void main() {
  testWidgets('Choose Activity sheet selects option and adds activity', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('Start Activity'), findsOneWidget);

    await tester.tap(find.text('Start Activity'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Activity'), findsOneWidget);
    expect(find.text('Start Run'), findsOneWidget);

    await tester.tap(find.text('Gym'));
    await tester.pump();
    expect(find.text('Start Gym'), findsOneWidget);

    await tester.tap(find.text('Start Gym'));
    await tester.pumpAndSettle();

    expect(find.text('Gym'), findsOneWidget);
  });
}
