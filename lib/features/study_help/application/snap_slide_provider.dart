import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/gemini_ai_service.dart';

class StudyFlashcard {
  final String front;
  final String back;
  final bool mastered;

  const StudyFlashcard({
    required this.front,
    required this.back,
    this.mastered = false,
  });

  StudyFlashcard copyWith({bool? mastered}) =>
      StudyFlashcard(front: front, back: back, mastered: mastered ?? this.mastered);

  Map<String, dynamic> toJson() => {
    'front': front,
    'back': back,
    'mastered': mastered,
  };

  factory StudyFlashcard.fromJson(Map<String, dynamic> map) => StudyFlashcard(
    front: map['front']?.toString() ?? '',
    back: map['back']?.toString() ?? '',
    mastered: map['mastered'] == true,
  );
}

class SlideStudyDeck {
  final String id;
  final String topic;
  final String explanation;
  final List<String> keyTakeaways;
  final List<StudyFlashcard> flashcards;
  final String? imagePath;
  final DateTime createdAt;

  const SlideStudyDeck({
    required this.id,
    required this.topic,
    required this.explanation,
    required this.keyTakeaways,
    required this.flashcards,
    this.imagePath,
    required this.createdAt,
  });

  SlideStudyDeck copyWith({List<StudyFlashcard>? flashcards}) => SlideStudyDeck(
    id: id,
    topic: topic,
    explanation: explanation,
    keyTakeaways: keyTakeaways,
    flashcards: flashcards ?? this.flashcards,
    imagePath: imagePath,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic': topic,
    'explanation': explanation,
    'keyTakeaways': keyTakeaways,
    'flashcards': flashcards.map((f) => f.toJson()).toList(),
    'imagePath': imagePath,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SlideStudyDeck.fromJson(Map<String, dynamic> map) => SlideStudyDeck(
    id: map['id']?.toString() ?? '',
    topic: map['topic']?.toString() ?? 'Lecture Slide',
    explanation: map['explanation']?.toString() ?? '',
    keyTakeaways: (map['keyTakeaways'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(),
    flashcards: (map['flashcards'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(StudyFlashcard.fromJson)
        .toList(),
    imagePath: map['imagePath']?.toString(),
    createdAt:
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class SnapSlideState {
  final List<SlideStudyDeck> decks;
  final SlideStudyDeck? activeDeck;
  final int cardIndex;
  final bool isFlipped;
  final bool isAnalyzing;
  final String? previewImagePath;
  final String? errorMessage;

  const SnapSlideState({
    required this.decks,
    this.activeDeck,
    this.cardIndex = 0,
    this.isFlipped = false,
    this.isAnalyzing = false,
    this.previewImagePath,
    this.errorMessage,
  });

  SnapSlideState copyWith({
    List<SlideStudyDeck>? decks,
    SlideStudyDeck? activeDeck,
    int? cardIndex,
    bool? isFlipped,
    bool? isAnalyzing,
    String? previewImagePath,
    String? errorMessage,
    bool clearError = false,
  }) => SnapSlideState(
    decks: decks ?? this.decks,
    activeDeck: activeDeck ?? this.activeDeck,
    cardIndex: cardIndex ?? this.cardIndex,
    isFlipped: isFlipped ?? this.isFlipped,
    isAnalyzing: isAnalyzing ?? this.isAnalyzing,
    previewImagePath: previewImagePath ?? this.previewImagePath,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
  );
}

class SnapSlideNotifier extends Notifier<SnapSlideState> {
  static const _prefsKey = 'learnova_snap_slide_decks_v1';
  final GeminiAiService _ai = GeminiAiService();

  @override
  SnapSlideState build() {
    Future.microtask(_loadDecks);
    return SnapSlideState(
      decks: [_starterDeck],
      activeDeck: _starterDeck,
    );
  }

  Future<void> _loadDecks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(SlideStudyDeck.fromJson)
          .toList();
      if (decoded.isNotEmpty) {
        state = state.copyWith(decks: decoded, activeDeck: decoded.first);
      }
    } catch (_) {}
  }

  Future<void> _persistDecks(List<SlideStudyDeck> decks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(decks.map((d) => d.toJson()).toList()),
      );
    } catch (_) {}
  }

  void selectDeck(SlideStudyDeck deck) {
    state = state.copyWith(
      activeDeck: deck,
      cardIndex: 0,
      isFlipped: false,
      clearError: true,
    );
  }

  void flipCard() => state = state.copyWith(isFlipped: !state.isFlipped);

  void nextCard() {
    final total = state.activeDeck?.flashcards.length ?? 0;
    if (total <= 1) return;
    state = state.copyWith(
      cardIndex: (state.cardIndex + 1) % total,
      isFlipped: false,
    );
  }

  void prevCard() {
    final total = state.activeDeck?.flashcards.length ?? 0;
    if (total <= 1) return;
    state = state.copyWith(
      cardIndex: (state.cardIndex - 1 + total) % total,
      isFlipped: false,
    );
  }

  Future<void> toggleMasteredCurrentCard() async {
    final deck = state.activeDeck;
    if (deck == null || deck.flashcards.isEmpty) return;
    final idx = state.cardIndex.clamp(0, deck.flashcards.length - 1);
    final updatedCards = [...deck.flashcards];
    updatedCards[idx] = updatedCards[idx].copyWith(
      mastered: !updatedCards[idx].mastered,
    );
    final updatedDeck = deck.copyWith(flashcards: updatedCards);
    final updatedDecks = state.decks
        .map((d) => d.id == deck.id ? updatedDeck : d)
        .toList();
    state = state.copyWith(decks: updatedDecks, activeDeck: updatedDeck);
    await _persistDecks(updatedDecks);
  }

  Future<void> analyzeCapturedSlide({
    required String imagePath,
    String? customQuestion,
  }) async {
    state = state.copyWith(
      isAnalyzing: true,
      previewImagePath: imagePath,
      clearError: true,
    );

    try {
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      final lower = imagePath.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');

      final json = await _ai.analyzeSlideImage(
        imageBytes: bytes,
        mimeType: mime,
        customQuestion: customQuestion,
      );

      final rawCards = (json['flashcards'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StudyFlashcard.fromJson)
          .where((c) => c.front.isNotEmpty && c.back.isNotEmpty)
          .toList();

      final newDeck = SlideStudyDeck(
        id: 'deck_${DateTime.now().millisecondsSinceEpoch}',
        topic: json['topic']?.toString().trim().isNotEmpty == true
            ? json['topic'].toString().trim()
            : 'Analyzed Lecture Slide',
        explanation:
            json['explanation']?.toString().trim() ??
            'Learnova AI analyzed your slide successfully.',
        keyTakeaways: (json['key_takeaways'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        flashcards: rawCards.isNotEmpty
            ? rawCards
            : const [
                StudyFlashcard(
                  front: 'What is the main concept of this slide?',
                  back: 'Review the step-by-step explanation generated above.',
                ),
              ],
        imagePath: imagePath,
        createdAt: DateTime.now(),
      );

      final updatedDecks = [newDeck, ...state.decks];
      state = state.copyWith(
        decks: updatedDecks,
        activeDeck: newDeck,
        cardIndex: 0,
        isFlipped: false,
        isAnalyzing: false,
      );
      await _persistDecks(updatedDecks);
    } catch (e) {
      state = state.copyWith(
        isAnalyzing: false,
        errorMessage:
            'Could not analyze image with Learnova AI Vision. Check your internet connection.\n$e',
      );
    }
  }

  static final SlideStudyDeck _starterDeck = SlideStudyDeck(
    id: 'deck_starter',
    topic: 'Dynamic Programming & Memoization',
    explanation:
        'Dynamic Programming solves complex problems by breaking them into overlapping subproblems and storing results so each subproblem is computed only once. Top-down uses recursion + memoization table; bottom-up fills a DP array iteratively.',
    keyTakeaways: const [
      'Requires Optimal Substructure & Overlapping Subproblems',
      'Reduces exponential O(2^n) recursion to polynomial O(n·W)',
      'Always define the DP state, recurrence relation, and base cases first',
    ],
    flashcards: const [
      StudyFlashcard(
        front: 'What two properties must a problem have to use Dynamic Programming?',
        back: '1) Optimal Substructure and 2) Overlapping Subproblems.',
      ),
      StudyFlashcard(
        front: 'How does Top-Down DP differ from Bottom-Up DP?',
        back:
            'Top-Down uses recursion with a cache (memoization); Bottom-Up iteratively fills a table from base cases up.',
      ),
      StudyFlashcard(
        front: 'Why do we iterate capacity backwards in 1D 0/1 Knapsack DP?',
        back:
            'To ensure each item is used at most once instead of reusing already-updated states from the same row.',
      ),
    ],
    createdAt: DateTime(2026, 12, 27),
  );
}

final snapSlideProvider =
    NotifierProvider<SnapSlideNotifier, SnapSlideState>(SnapSlideNotifier.new);
