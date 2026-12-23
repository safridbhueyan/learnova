import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Application environment tiers.
enum AppEnvironment {
  development,
  staging,
  production;

  static AppEnvironment fromString(String raw) {
    return switch (raw.trim().toLowerCase()) {
      'prod' || 'production' => AppEnvironment.production,
      'stage' || 'staging' => AppEnvironment.staging,
      _ => AppEnvironment.development,
    };
  }
}

/// Immutable runtime configuration for Learnova.
///
/// Enforces client-side security boundaries by rejecting Supabase service-role
/// keys if accidentally supplied via `--dart-define` or runtime overrides.
class EnvConfig {
  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String mlApiBaseUrl;
  final String youtubeApiKey;

  const EnvConfig({
    required this.environment,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.mlApiBaseUrl,
    required this.youtubeApiKey,
  });

  /// Loads configuration from `--dart-define` compile-time constants,
  /// defaulting to the project's public Supabase URL and publishable key.
  factory EnvConfig.fromEnvironment() {
    final config = EnvConfig(
      environment: AppEnvironment.fromString(
        const String.fromEnvironment('APP_ENV', defaultValue: 'development'),
      ),
      supabaseUrl: const String.fromEnvironment(
        'SUPABASE_URL',
        defaultValue: 'https://xqpjzklmjdvqomfgvxuj.supabase.co',
      ),
      supabaseAnonKey: const String.fromEnvironment(
        'SUPABASE_ANON_KEY',
        defaultValue: 'sb_publishable_M725GEdQCgNoibBPu5lCDQ_RIe7-MZy',
      ),
      mlApiBaseUrl: const String.fromEnvironment(
        'ML_API_BASE_URL',
        defaultValue: 'http://127.0.0.1:8000/api/v1',
      ),
      youtubeApiKey: const String.fromEnvironment('YOUTUBE_API_KEY'),
    );
    config.assertNoServiceRoleKey();
    return config;
  }

  /// True when valid Supabase URL and public anon/publishable key are present.
  bool get isSupabaseConfigured {
    if (supabaseUrl.trim().isEmpty || supabaseAnonKey.trim().isEmpty) {
      return false;
    }
    if (supabaseUrl.contains('your-project-ref')) {
      return false;
    }
    final uri = Uri.tryParse(supabaseUrl);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
  }

  /// True when an ML FastAPI endpoint URL is configured.
  bool get isMlApiConfigured {
    final uri = Uri.tryParse(mlApiBaseUrl);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
  }

  /// True when a YouTube Data API v3 key is configured.
  bool get isYoutubeApiConfigured =>
      youtubeApiKey.trim().isNotEmpty &&
      !youtubeApiKey.contains('your-youtube-data-api');

  /// Verifies that a privileged Supabase service-role secret was never passed
  /// to the Flutter client binary.
  void assertNoServiceRoleKey() {
    final key = supabaseAnonKey.trim();
    if (key.isEmpty) return;

    if (key.startsWith('sb_secret_')) {
      throw StateError(
        'Security Violation: Supabase secret key (sb_secret_*) detected in '
        'Flutter client configuration. Use only the public anon/publishable key.',
      );
    }

    // Inspect JWT payload role claim if the key is a 3-segment JWT.
    final parts = key.split('.');
    if (parts.length == 3) {
      try {
        final normalized = base64Url.normalize(parts[1]);
        final payloadJson = utf8.decode(base64Url.decode(normalized));
        final payload = jsonDecode(payloadJson);
        if (payload is Map<String, dynamic> &&
            payload['role'] == 'service_role') {
          throw StateError(
            'Security Violation: Supabase service_role JWT detected in '
            'Flutter client configuration. Never bundle service_role keys in Flutter.',
          );
        }
      } on FormatException {
        // Non-JWT opaque key; safe to ignore JWT payload inspection.
      }
    }
  }
}

/// Global Riverpod provider exposing the active [EnvConfig].
final envConfigProvider = Provider<EnvConfig>((ref) {
  return EnvConfig.fromEnvironment();
});
