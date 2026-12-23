import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/env_config.dart';

/// Tracks whether [Supabase.initialize] succeeded during application startup.
final supabaseInitializedProvider = Provider<bool>((ref) => false);

/// Exposes the active [SupabaseClient] when initialized, or `null` in isolated
/// unit/widget test harnesses that do not initialize native plugins.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  final isInitialized = ref.watch(supabaseInitializedProvider);
  if (!isInitialized) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
});

/// Configured [Dio] HTTP client for communicating with the FastAPI ML service
/// and external REST endpoints, automatically attaching the active Supabase
/// bearer access token when available.
final dioClientProvider = Provider<Dio>((ref) {
  final env = ref.watch(envConfigProvider);
  final supabase = ref.watch(supabaseClientProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: env.mlApiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 20),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = supabase?.auth.currentSession?.accessToken;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );

  return dio;
});
