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
      home: const AuthGate(),
    );
  }
}

/// Real accounts are required (decided 2026-09-14) — every screen past this
/// gate assumes a signed-in Supabase Auth user.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<AuthState> _authStateChanges;

  @override
  void initState() {
    super.initState();
    _authStateChanges = Supabase.instance.client.auth.onAuthStateChange;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authStateChanges,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        return session == null ? const SignInScreen() : const NearbyScreen();
      },
    );
  }
}

/// Placeholder sign-up/login screen (build order step 3.5, added after the
/// real-accounts decision). Unstyled on purpose — visual design comes from
/// Claude Design separately. Email/password only for now; Google/Apple sign-in
/// come once real OAuth credentials exist.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _error;
  bool _isSubmitting = false;

  Future<void> _signUp() => _submit(
        (client) => client.auth.signUp(
          email: _emailController.text,
          password: _passwordController.text,
        ),
      );

  Future<void> _signIn() => _submit(
        (client) => client.auth.signInWithPassword(
          email: _emailController.text,
          password: _passwordController.text,
        ),
      );

  Future<void> _submit(
    Future<void> Function(SupabaseClient client) action,
  ) async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await action(Supabase.instance.client);
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('RUMOR — sign in placeholder'),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
              ),
              if (_error != null) Text(_error!),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _signIn,
                child: const Text('Sign in'),
              ),
              TextButton(
                onPressed: _isSubmitting ? null : _signUp,
                child: const Text('Create account'),
              ),
            ],
          ),
        ),
      ),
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
