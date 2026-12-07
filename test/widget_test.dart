import 'package:flutter_test/flutter_test.dart';
import 'package:apartment_maintenance_app/main.dart';

void main() {
  testWidgets('App builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ApartmentMaintenanceApp());
    expect(find.byType(ApartmentMaintenanceApp), findsOneWidget);
  });
}
