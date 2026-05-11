import 'package:flutter_test/flutter_test.dart';
import 'package:pak_tailor_measure/main.dart';

void main() {
  testWidgets('App renders dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const PakTailorApp());
    await tester.pumpAndSettle();

    // Verify dashboard title appears
    expect(find.text('PakTailor'), findsOneWidget);
    expect(find.text('Paperless Measurements'), findsOneWidget);
  });
}
