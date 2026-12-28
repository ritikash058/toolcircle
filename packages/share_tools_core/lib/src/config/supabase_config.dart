class SupabaseConfig {
  SupabaseConfig._();

  static const String _envUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String _envPublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static const String _envAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static String _runtimeUrl = '';
  static String _runtimeKey = '';

  static const String toolImagesBucket = 'tool-images';

  /// Configure Supabase credentials at startup (for example from a `.env` file).
  static void configure({
    String? url,
    String? key,
  }) {
    if (url != null && url.trim().isNotEmpty) {
      _runtimeUrl = url.trim();
    }
    if (key != null && key.trim().isNotEmpty) {
      _runtimeKey = key.trim();
    }
  }

  static String get url {
    if (_runtimeUrl.isNotEmpty) return _runtimeUrl;
    return _envUrl.trim();
  }

  static String get publishableKey {
    if (_runtimeKey.isNotEmpty) return _runtimeKey;
    if (_envPublishableKey.trim().isNotEmpty) return _envPublishableKey.trim();
    return _envAnonKey.trim();
  }

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
