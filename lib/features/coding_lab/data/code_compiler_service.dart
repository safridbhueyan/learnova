import 'package:dio/dio.dart';

class CodeExecutionResult {
  final bool success;
  final String stdout;
  final String stderr;
  final int exitCode;
  final int elapsedMs;
  final String engineLabel;

  const CodeExecutionResult({
    required this.success,
    required this.stdout,
    required this.stderr,
    required this.exitCode,
    required this.elapsedMs,
    required this.engineLabel,
  });
}

class CompilerLanguage {
  final String id;
  final String label;
  final String fileName;
  final String pistonLang;
  final String pistonVersion;
  final String wandboxCompiler;

  const CompilerLanguage({
    required this.id,
    required this.label,
    required this.fileName,
    required this.pistonLang,
    required this.pistonVersion,
    required this.wandboxCompiler,
  });

  static const dart = CompilerLanguage(
    id: 'dart',
    label: 'Dart',
    fileName: 'main.dart',
    pistonLang: 'dart',
    pistonVersion: '*',
    wandboxCompiler: 'dart-head',
  );

  static const python = CompilerLanguage(
    id: 'python',
    label: 'Python 3',
    fileName: 'main.py',
    pistonLang: 'python',
    pistonVersion: '3.10.0',
    wandboxCompiler: 'cpython-3.12.7',
  );

  static const javascript = CompilerLanguage(
    id: 'javascript',
    label: 'JavaScript',
    fileName: 'index.js',
    pistonLang: 'javascript',
    pistonVersion: '18.15.0',
    wandboxCompiler: 'nodejs-20.17.0',
  );

  static const cpp = CompilerLanguage(
    id: 'cpp',
    label: 'C++20',
    fileName: 'main.cpp',
    pistonLang: 'c++',
    pistonVersion: '10.2.0',
    wandboxCompiler: 'gcc-13.2.0',
  );

  static const go = CompilerLanguage(
    id: 'go',
    label: 'Go',
    fileName: 'main.go',
    pistonLang: 'go',
    pistonVersion: '1.16.2',
    wandboxCompiler: 'go-1.23.2',
  );

  static const java = CompilerLanguage(
    id: 'java',
    label: 'Java',
    fileName: 'Main.java',
    pistonLang: 'java',
    pistonVersion: '15.0.2',
    wandboxCompiler: 'openjdk-jdk-22+36',
  );

  static const List<CompilerLanguage> all = [
    dart,
    python,
    javascript,
    cpp,
    go,
    java,
  ];

  static CompilerLanguage forStack(String stack) {
    return switch (stack) {
      'Flutter' => dart,
      'Backend' => javascript,
      'Frontend' || 'UI/UX' => javascript,
      'Machine Learning' || 'Data Science' => python,
      'CP' || 'Algorithms' => cpp,
      _ => dart,
    };
  }
}

/// Real remote compiler service executing user code via Wandbox (primary) and
/// Piston (fallback) over HTTPS using [Dio].
class CodeCompilerService {
  final Dio _dio;

  CodeCompilerService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 18),
              headers: const {'Content-Type': 'application/json'},
            ),
          );

  Future<CodeExecutionResult> execute({
    required CompilerLanguage language,
    required String sourceCode,
    String stdin = '',
  }) async {
    final stopwatch = Stopwatch()..start();

    // 1. Primary: Wandbox public compiler API (no API key required)
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        'https://wandbox.org/api/compile.json',
        data: {
          'compiler': language.wandboxCompiler,
          'code': sourceCode,
          'stdin': stdin,
        },
      );
      stopwatch.stop();
      final data = resp.data ?? const <String, dynamic>{};
      final status = int.tryParse('${data['status'] ?? 0}') ?? 0;
      final out = (data['program_output'] as String?) ?? '';
      final err =
          ((data['compiler_error'] as String?) ?? '') +
          ((data['program_error'] as String?) ?? '');
      return CodeExecutionResult(
        success: status == 0 && err.trim().isEmpty,
        stdout: out.trimRight(),
        stderr: err.trimRight(),
        exitCode: status,
        elapsedMs: stopwatch.elapsedMilliseconds,
        engineLabel: 'Wandbox Cloud Compiler',
      );
    } catch (_) {
      // Fall through to Piston API.
    }

    // 2. Fallback: Piston public execution API
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        'https://emkc.org/api/v2/piston/execute',
        data: {
          'language': language.pistonLang,
          'version': language.pistonVersion,
          'files': [
            {'name': language.fileName, 'content': sourceCode},
          ],
          'stdin': stdin,
        },
      );
      stopwatch.stop();
      final run =
          (resp.data?['run'] as Map<String, dynamic>?) ??
          const <String, dynamic>{};
      final code = (run['code'] as int?) ?? 0;
      final out = (run['stdout'] as String?) ?? '';
      final err = (run['stderr'] as String?) ?? '';
      return CodeExecutionResult(
        success: code == 0 && err.trim().isEmpty,
        stdout: out.trimRight(),
        stderr: err.trimRight(),
        exitCode: code,
        elapsedMs: stopwatch.elapsedMilliseconds,
        engineLabel: 'Piston Cloud Compiler',
      );
    } catch (e) {
      stopwatch.stop();
      return CodeExecutionResult(
        success: false,
        stdout: '',
        stderr:
            'Cloud compiler unreachable (check internet connection on device/emulator).\nDetails: $e',
        exitCode: -1,
        elapsedMs: stopwatch.elapsedMilliseconds,
        engineLabel: 'Offline',
      );
    }
  }
}
