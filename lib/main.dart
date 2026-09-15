import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  runApp(const RumorApp());
}

class RumorApp extends StatelessWidget {
  const RumorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RUMOR',
      theme: ThemeData(useMaterial3: true),
      home: const NearbyScreen(),
    );
  }
}

/// Placeholder for the camera + GPS/compass "nearest spots" screen (build order step 4).
/// Unstyled on purpose — visual design comes from Claude Design separately.
class NearbyScreen extends StatelessWidget {
  const NearbyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('RUMOR — nearby screen placeholder')),
    );
  }
}
