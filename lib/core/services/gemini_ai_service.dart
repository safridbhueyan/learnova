import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../config/local_secrets.dart';

class GeminiTurn {
  final String role; // 'user' or 'model'
  final String text;

  const GeminiTurn({required this.role, required this.text});
}

/// Real Google Gemini REST client powering Learnova's AI Career Advisor & Tutor
/// with live SSE token streaming and automatic model fallback.
class GeminiAiService {
  final Dio _dio;
  final String _apiKey;

  static const List<String> _fallbackModels = [
    'gemini-helium',
    'gemini-2.5-flash',
    'gemini-2.0-flash',
    'gemini-1.5-flash',
  ];

  GeminiAiService({Dio? dio, String? apiKey})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 45),
              headers: const {'Content-Type': 'application/json'},
            ),
          ),
      _apiKey = (apiKey ?? LocalSecrets.geminiApiKey).trim();

  bool get isConfigured => _apiKey.isNotEmpty;

  /// Streams incremental response text chunks from Gemini SSE, falling back to
  /// standard `generateContent` if streaming is unavailable.
  Stream<String> streamReply({
    required String systemInstruction,
    required List<GeminiTurn> history,
  }) async* {
    if (!isConfigured) {
      throw StateError('Gemini API key is not configured.');
    }

    final contents = history
        .map(
          (t) => {
            'role': t.role,
            'parts': [
              {'text': t.text},
            ],
          },
        )
        .toList();

    final payload = {
      'system_instruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.7,
        'maxOutputTokens': 800,
      },
    };

    Object? lastError;

    for (final model in _fallbackModels) {
      try {
        final streamUrl =
            'https://generativelanguage.googleapis.com/v1beta/models/$model:streamGenerateContent?alt=sse&key=$_apiKey';
        final response = await _dio.post<ResponseBody>(
          streamUrl,
          data: payload,
          options: Options(responseType: ResponseType.stream),
        );

        var yieldedAny = false;
        final stream = response.data?.stream;
        if (stream != null) {
          final lineBuffer = StringBuffer();
          await for (final chunk in stream) {
            lineBuffer.write(utf8.decode(chunk, allowMalformed: true));
            final text = lineBuffer.toString();
            final lines = text.split('\n');
            lineBuffer.clear();
            lineBuffer.write(lines.removeLast());

            for (final rawLine in lines) {
              final line = rawLine.trim();
              if (!line.startsWith('data:')) continue;
              final jsonStr = line.substring(5).trim();
              if (jsonStr.isEmpty || jsonStr == '[DONE]') continue;
              try {
                final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
                final delta = _extractText(decoded);
                if (delta != null && delta.isNotEmpty) {
                  yieldedAny = true;
                  yield delta;
                }
              } catch (_) {}
            }
          }
        }

        if (yieldedAny) return;
      } on DioException catch (e) {
        lastError = e;
        final status = e.response?.statusCode ?? 0;
        if (status == 401 || status == 403) {
          throw Exception('Learnova AI authentication error ($status).');
        }
        // Try next model on 404/400/429.
      } catch (e) {
        lastError = e;
      }
    }

    // Final non-streaming fallback
    final full = await generateReply(
      systemInstruction: systemInstruction,
      history: history,
    );
    if (full.isNotEmpty) {
      yield full;
      return;
    }

    throw Exception('Unable to reach Learnova AI: $lastError');
  }

  Future<String> generateReply({
    required String systemInstruction,
    required List<GeminiTurn> history,
  }) async {
    if (!isConfigured) {
      throw StateError('Gemini API key is not configured.');
    }

    final contents = history
        .map(
          (t) => {
            'role': t.role,
            'parts': [
              {'text': t.text},
            ],
          },
        )
        .toList();

    Object? lastError;

    for (final model in _fallbackModels) {
      try {
        final url =
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$_apiKey';
        final response = await _dio.post<Map<String, dynamic>>(
          url,
          data: {
            'system_instruction': {
              'parts': [
                {'text': systemInstruction},
              ],
            },
            'contents': contents,
            'generationConfig': {
              'temperature': 0.7,
              'maxOutputTokens': 800,
            },
          },
        );

        final text = _extractText(response.data);
        if (text != null && text.isNotEmpty) {
          return text;
        }
      } on DioException catch (e) {
        lastError = e;
        final status = e.response?.statusCode ?? 0;
        if (status == 401 || status == 403) {
          throw Exception('Learnova AI authentication error ($status).');
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception('Unable to reach Learnova AI: $lastError');
  }

  /// Multimodal Vision analysis for Snap-a-Slide AI Tutor.
  /// Sends a lecture slide, math equation, or whiteboard photo and returns
  /// structured JSON with topic, step-by-step explanation, takeaways, and flashcards.
  Future<Map<String, dynamic>> analyzeSlideImage({
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
    String? customQuestion,
  }) async {
    if (!isConfigured) {
      throw StateError('Learnova AI API key is not configured.');
    }

    final b64 = base64Encode(imageBytes);
    final userPrompt = (customQuestion != null && customQuestion.trim().isNotEmpty)
        ? 'Student question about this slide/image: "${customQuestion.trim()}".\n'
        : 'Analyze this lecture slide, math equation, code snippet, or whiteboard diagram.\n';

    final instruction =
        '$userPrompt'
        'Return ONLY valid raw JSON (no markdown fences) with this exact structure:\n'
        '{\n'
        '  "topic": "Short 3-6 word topic title",\n'
        '  "explanation": "Clear step-by-step tutor explanation (4-8 sentences)",\n'
        '  "key_takeaways": ["Takeaway 1", "Takeaway 2", "Takeaway 3"],\n'
        '  "flashcards": [\n'
        '    {"front": "High-yield exam question?", "back": "Concise accurate answer"}\n'
        '  ]\n'
        '}\n'
        'Generate 5 high-yield flashcards. Refer to yourself only as Learnova AI.';

    Object? lastError;

    for (final model in _fallbackModels) {
      try {
        final url =
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$_apiKey';
        final response = await _dio.post<Map<String, dynamic>>(
          url,
          data: {
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': instruction},
                  {
                    'inline_data': {
                      'mime_type': mimeType,
                      'data': b64,
                    },
                  },
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.4,
              'maxOutputTokens': 1200,
              'responseMimeType': 'application/json',
            },
          },
        );

        final rawText = _extractText(response.data);
        if (rawText != null && rawText.trim().isNotEmpty) {
          final cleaned = rawText
              .trim()
              .replaceAll(RegExp(r'^```json\s*'), '')
              .replaceAll(RegExp(r'^```\s*'), '')
              .replaceAll(RegExp(r'\s*```$'), '')
              .trim();
          final decoded = jsonDecode(cleaned);
          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
        }
      } on DioException catch (e) {
        lastError = e;
        final status = e.response?.statusCode ?? 0;
        if (status == 401 || status == 403) {
          throw Exception('Learnova AI authentication error ($status).');
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception('Unable to analyze slide image right now: $lastError');
  }

  /// Multimodal Vision OCR extractor for university class routines / timetables.
  /// Extracts day-wise schedule entries (day, course_code, course_title, time_slot, room, professor).
  Future<List<Map<String, dynamic>>> extractClassRoutineFromImage({
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
  }) async {
    if (!isConfigured) {
      throw StateError('Learnova AI API key is not configured.');
    }

    final b64 = base64Encode(imageBytes);
    const instruction =
        'Extract EVERY class from this university semester routine / timetable image.\n'
        'IMPORTANT: If a single Course Code / Course Title / Teacher Code spans MULTIPLE merged Day/Room/Time rows '
        '(for example, one course having both a Thu row and a Tue row), output a SEPARATE JSON object for EACH day row!\n'
        'Use Teacher Code or instructor name for "professor". Pad single-digit minutes (e.g. 10:0 AM -> 10:00 AM).\n'
        'Return ONLY raw JSON (no markdown fences) in this exact format:\n'
        '{\n'
        '  "classes": [\n'
        '    {\n'
        '      "day": "Thursday",\n'
        '      "course_code": "CSE 421",\n'
        '      "course_title": "Neural Networks",\n'
        '      "time_slot": "09:01 AM - 10:00 AM",\n'
        '      "room": "Room 509",\n'
        '      "professor": "Faculty AGCSE"\n'
        '    }\n'
        '  ]\n'
        '}\n'
        'Normalize day names to full English weekday names (Sunday, Monday, Tuesday, Wednesday, Thursday, Friday, Saturday).';

    Object? lastError;

    for (final model in _fallbackModels) {
      try {
        final url =
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$_apiKey';
        final response = await _dio.post<Map<String, dynamic>>(
          url,
          data: {
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': instruction},
                  {
                    'inline_data': {
                      'mime_type': mimeType,
                      'data': b64,
                    },
                  },
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.1,
              'maxOutputTokens': 2400,
            },
          },
        );

        final rawText = _extractText(response.data);
        if (rawText != null && rawText.trim().isNotEmpty) {
          final startIdx = rawText.indexOf('{');
          final endIdx = rawText.lastIndexOf('}');
          if (startIdx >= 0 && endIdx > startIdx) {
            final jsonSlice = rawText.substring(startIdx, endIdx + 1);
            final decoded = jsonDecode(jsonSlice);
            if (decoded is Map<String, dynamic> && decoded['classes'] is List) {
              return (decoded['classes'] as List)
                  .whereType<Map<String, dynamic>>()
                  .toList();
            }
          }
        }
      } on DioException catch (e) {
        lastError = e;
        final status = e.response?.statusCode ?? 0;
        if (status == 401 || status == 403) {
          throw Exception('Learnova AI authentication error ($status).');
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception('Unable to read routine image right now: $lastError');
  }

  String? _extractText(Map<String, dynamic>? data) {
    final candidates = data?['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) return null;
    final content =
        (candidates.first as Map<String, dynamic>)['content']
            as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) return null;
    return (parts.first as Map<String, dynamic>)['text']?.toString();
  }
}
