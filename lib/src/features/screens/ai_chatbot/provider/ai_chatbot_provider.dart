import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/services/gemini_ai_service.dart';
import '../../../../../features/learning/application/skill_roadmap_lock_provider.dart';
import '../../marksheet/provider/marksheet_provider.dart';
import '../../student_profile/provider/student_profile_provider.dart';

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class AIChatbotState {
  final List<ChatMessage> messages;
  final bool isTyping;
  final String? errorBanner;

  const AIChatbotState({
    required this.messages,
    required this.isTyping,
    this.errorBanner,
  });

  AIChatbotState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    String? errorBanner,
    bool clearError = false,
  }) {
    return AIChatbotState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
      errorBanner: clearError ? null : (errorBanner ?? this.errorBanner),
    );
  }
}

class AIChatbotNotifier extends Notifier<AIChatbotState> {
  final GeminiAiService _gemini = GeminiAiService();

  @override
  AIChatbotState build() {
    return AIChatbotState(
      isTyping: false,
      messages: [
        ChatMessage(
          id: 'msg_01',
          text:
              'Hello! 👋 I\'m Learnova AI, your personal career mentor & study assistant. Ask me anything about your career track, course retakes, coding doubts, roadmaps, or job interview prep!',
          isUser: false,
          timestamp: DateTime.now(),
        ),
      ],
    );
  }

  Future<void> sendMessage(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || state.isTyping) return;

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    final updated = [...state.messages, userMsg];
    state = state.copyWith(messages: updated, isTyping: true, clearError: true);

    final student = ref.read(studentProfileProvider);
    final marksheet = ref.read(marksheetProvider);
    final roadmap = ref.read(skillRoadmapLockProvider);

    final masteredSkills = student.skills
        .where((s) => s.status == 'Mastered')
        .map((s) => s.name)
        .join(', ');
    final missingSkills = student.skills
        .where((s) => s.status == 'Missing')
        .map((s) => s.name)
        .join(', ');

    final systemInstruction =
        'You are Learnova AI, an expert university career coach, technical mentor, and study tutor inside the Learnova app. Always refer to yourself only as Learnova AI.\n'
        'Current student context:\n'
        '- Name: ${student.name}\n'
        '- University & Dept: ${student.university}, ${student.department} (${student.semester})\n'
        '- Live CGPA: ${marksheet.cumulativeCGPA > 0 ? marksheet.cumulativeCGPA.toStringAsFixed(2) : student.cgpa}\n'
        '- Active Career Track: ${student.targetCareer}\n'
        '- Roadmap Progress: ${roadmap.completedCount}/${roadmap.nodes.length} tutorials completed\n'
        '- Mastered Skills: ${masteredSkills.isEmpty ? 'Growing' : masteredSkills}\n'
        '- Skill Gaps: ${missingSkills.isEmpty ? 'None flagged' : missingSkills}\n'
        'Be concise, practical, encouraging, and structured with clear bullet points when helpful.';

    // Send last 12 turns for fast multi-turn memory.
    final recentTurns = updated
        .skip(updated.length > 12 ? updated.length - 12 : 0)
        .map(
          (m) => GeminiTurn(
            role: m.isUser ? 'user' : 'model',
            text: m.text,
          ),
        )
        .toList();

    final aiMsgId = (DateTime.now().millisecondsSinceEpoch + 1).toString();
    final buffer = StringBuffer();

    try {
      await for (final chunk in _gemini.streamReply(
        systemInstruction: systemInstruction,
        history: recentTurns,
      )) {
        buffer.write(chunk);
        final currentText = buffer.toString();
        final existingIdx = state.messages.indexWhere((m) => m.id == aiMsgId);
        final streamingMsg = ChatMessage(
          id: aiMsgId,
          text: currentText,
          isUser: false,
          timestamp: DateTime.now(),
        );
        if (existingIdx >= 0) {
          final next = [...state.messages];
          next[existingIdx] = streamingMsg;
          state = state.copyWith(messages: next);
        } else {
          state = state.copyWith(messages: [...state.messages, streamingMsg]);
        }
      }

      state = state.copyWith(isTyping: false);
    } catch (e) {
      final fallbackMsg = ChatMessage(
        id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
        text:
            'I couldn\'t reach Learnova AI right now (please check your internet connection and try again).',
        isUser: false,
        timestamp: DateTime.now(),
      );
      state = state.copyWith(
        messages: [...state.messages, fallbackMsg],
        isTyping: false,
        errorBanner: 'Learnova AI connection issue',
      );
    }
  }

  void clearHistory() {
    state = AIChatbotState(
      isTyping: false,
      messages: [
        ChatMessage(
          id: 'msg_cleared_${DateTime.now().millisecondsSinceEpoch}',
          text: 'Chat history cleared. Ask Learnova AI anything about your career or courses! 💡',
          isUser: false,
          timestamp: DateTime.now(),
        ),
      ],
    );
  }
}

final aiChatbotProvider = NotifierProvider<AIChatbotNotifier, AIChatbotState>(
  AIChatbotNotifier.new,
);
