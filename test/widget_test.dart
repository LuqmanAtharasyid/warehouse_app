import 'package:flutter_test/flutter_test.dart';
import 'package:warehouse_app/main.dart';

void main() {
  testWidgets('Warehouse App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const WarehouseApp());

    // Settle splash timer
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Verify app renders cleanly
    expect(find.byType(WarehouseApp), findsOneWidget);
  });
}
