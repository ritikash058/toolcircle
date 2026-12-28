import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:share_tools_core/share_tools_core.dart';
import 'package:share_tools_ui/share_tools_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'state/auth_controller.dart';
import 'state/requests_controller.dart';
import 'state/tools_controller.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/setup_required_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
    SupabaseConfig.configure(
      url: dotenv.maybeGet('SUPABASE_URL'),
      key: dotenv.maybeGet('SUPABASE_PUBLISHABLE_KEY') ??
          dotenv.maybeGet('SUPABASE_ANON_KEY'),
    );
  } catch (_) {
    // Missing or empty .env falls through to --dart-define or SetupRequiredScreen.
  }

  if (!SupabaseConfig.isConfigured) {
    runApp(const ShareToolsUnconfiguredApp());
    return;
  }

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  final service = SupabaseService(Supabase.instance.client);
  runApp(ShareToolsApp(service: service));
}

class ShareToolsUnconfiguredApp extends StatelessWidget {
  const ShareToolsUnconfiguredApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShareTools',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SetupRequiredScreen(),
    );
  }
}

class ShareToolsApp extends StatelessWidget {
  const ShareToolsApp({super.key, required this.service});

  final SupabaseService service;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController(service)),
        ChangeNotifierProvider(create: (_) => ToolsController(service)),
        ChangeNotifierProvider(create: (_) => RequestsController(service)),
      ],
      child: MaterialApp(
        title: 'ShareTools',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    if (auth.isInitializing) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (!auth.isAuthenticated) {
      return const AuthScreen();
    }

    if (auth.profile == null) {
      return const _ProfileSetupFallback();
    }

    return const HomeShell();
  }
}

class _ProfileSetupFallback extends StatefulWidget {
  const _ProfileSetupFallback();

  @override
  State<_ProfileSetupFallback> createState() => _ProfileSetupFallbackState();
}

class _ProfileSetupFallbackState extends State<_ProfileSetupFallback> {
  final _nameCtrl = TextEditingController();
  final _hoodCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hoodCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
        actions: [
          TextButton(
            onPressed: auth.signOut,
            child: const Text('Sign Out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Tell us your name and neighborhood so we can show you tools from your neighbors.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _hoodCtrl,
                  decoration: const InputDecoration(labelText: 'Neighborhood'),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: auth.isSubmitting
                      ? null
                      : () {
                          if (!_formKey.currentState!.validate()) return;
                          auth.updateProfile(
                            fullName: _nameCtrl.text,
                            neighborhood: _hoodCtrl.text,
                          );
                        },
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
