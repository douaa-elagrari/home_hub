/// Compile-time configuration.
///
/// Secrets are never hard-coded: pass them at build/run time, e.g.
///
/// ```sh
/// flutter run --dart-define-from-file=env/dev.json
/// ```
///
/// When the Supabase values are missing the app runs fully offline on the
/// local SQLite database and queues every change until a backend is set.
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Storage bucket used for uploaded pictures.
  static const String storageBucket =
      String.fromEnvironment('SUPABASE_BUCKET', defaultValue: 'media');

  static const String chatbotUrl = String.fromEnvironment(
    'CHATBOT_URL',
    defaultValue: 'https://hubi-chatbot.onrender.com/webhooks/rest/webhook',
  );

  /// Seeds demo accounts (debug builds only, see `DemoSeeder`).
  static const bool seedDemoAccounts =
      bool.fromEnvironment('SEED_DEMO_ACCOUNTS', defaultValue: true);

  static bool get isRemoteConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  /// How often the background sync loop runs while the app is open.
  static const Duration syncInterval = Duration(minutes: 2);

  /// Local sessions expire after this duration of inactivity.
  static const Duration sessionLifetime = Duration(days: 14);
}
