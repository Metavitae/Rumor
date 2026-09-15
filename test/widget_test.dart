import 'package:flutter_test/flutter_test.dart';

import 'package:rumor/main.dart';

void main() {
  testWidgets('RumorApp shows the nearby placeholder screen', (tester) async {
    await tester.pumpWidget(const RumorApp());

    expect(find.text('RUMOR — nearby screen placeholder'), findsOneWidget);
  });
}
