import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:rumor/main.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-key',
      debug: false,
    );
  });

  testWidgets('RumorApp shows sign-in when signed out', (tester) async {
    await tester.pumpWidget(const RumorApp());
    await tester.pump();

    expect(find.text('RUMOR — sign in placeholder'), findsOneWidget);
  });
}
