import 'package:flutter_test/flutter_test.dart';
import 'package:pemesanan_tiket_bus_app/main.dart';

void main() {
  testWidgets('BusGoApp renders login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const BusGoApp());

    expect(find.text('BusGo Ticket'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}