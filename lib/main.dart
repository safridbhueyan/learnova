import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app.dart';
import 'core/config/env_config.dart';
import 'core/network/supabase_and_dio_providers.dart';

export 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final envConfig = EnvConfig.fromEnvironment();
  var supabaseReady = false;

  if (envConfig.isSupabaseConfigured) {
    try {
      await Supabase.initialize(
        url: envConfig.supabaseUrl,
        publishableKey: envConfig.supabaseAnonKey,
      );
      supabaseReady = true;
    } catch (e) {
      debugPrint('Supabase initialization warning: $e');
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(envConfig),
        supabaseInitializedProvider.overrideWithValue(supabaseReady),
      ],
      child: const LearnovaApp(),
    ),
  );
}
