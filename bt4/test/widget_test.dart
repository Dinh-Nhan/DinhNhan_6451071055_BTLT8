import 'package:flutter_test/flutter_test.dart';
import 'package:expense_app/main.dart';

void main() {
  testWidgets('Smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ExpenseApp());
    expect(find.text('Chi Tiêu'), findsOneWidget);
  });
}
