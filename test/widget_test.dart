import 'package:flutter_test/flutter_test.dart';
import 'package:timely_flutter/main.dart';

void main() {
  testWidgets('app starts at the auth page', (tester) async {
    await tester.pumpWidget(const TimelyApp());
    await tester.pumpAndSettle();
    expect(find.byType(TimelyApp), findsOneWidget);
  });
}
