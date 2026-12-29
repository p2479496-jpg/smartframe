import 'package:flutter_test/flutter_test.dart';
import 'package:smartframe/main.dart';
void main() {
  testWidgets('Muestra el nombre SmartFrame', (tester) async {
    await tester.pumpWidget(const SmartFrame());
    expect(find.text('SmartFrame'), findsOneWidget);
  });
}
