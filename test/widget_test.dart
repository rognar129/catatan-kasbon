import 'package:catatan_kasbon/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App renders Petty Cash title', (WidgetTester tester) async {
    await tester.pumpWidget(const CatatanKasbonApp());
    await tester.pumpAndSettle();

    expect(find.text('Petty Cash Kantor'), findsOneWidget);
  });
}
