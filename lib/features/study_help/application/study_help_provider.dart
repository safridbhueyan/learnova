import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../src/features/screens/marksheet/provider/marksheet_provider.dart';

class RetakeCourseSuggestion {
  final String semester;
  final String courseCode;
  final String courseTitle;
  final int creditHours;
  final String currentGrade;
  final double currentGp;
  final double projectedCgpaIfA;
  final double cgpaGain;
  final String priority; // High, Medium
  final String advice;

  const RetakeCourseSuggestion({
    required this.semester,
    required this.courseCode,
    required this.courseTitle,
    required this.creditHours,
    required this.currentGrade,
    required this.currentGp,
    required this.projectedCgpaIfA,
    required this.cgpaGain,
    required this.priority,
    required this.advice,
  });
}

class CourseStudyGuide {
  final String courseCode;
  final String courseTitle;
  final String creditLabel;
  final List<String> weeklyOutline;
  final List<String> studyMaterials;
  final List<String> examRoadmap;

  const CourseStudyGuide({
    required this.courseCode,
    required this.courseTitle,
    required this.creditLabel,
    required this.weeklyOutline,
    required this.studyMaterials,
    required this.examRoadmap,
  });
}

class DailyStudyNote {
  final String id;
  final String courseTag;
  final String title;
  final String content;
  final DateTime updatedAt;
  final bool isPinned;

  const DailyStudyNote({
    required this.id,
    required this.courseTag,
    required this.title,
    required this.content,
    required this.updatedAt,
    this.isPinned = false,
  });

  DailyStudyNote copyWith({
    String? courseTag,
    String? title,
    String? content,
    DateTime? updatedAt,
    bool? isPinned,
  }) {
    return DailyStudyNote(
      id: id,
      courseTag: courseTag ?? this.courseTag,
      title: title ?? this.title,
      content: content ?? this.content,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'courseTag': courseTag,
    'title': title,
    'content': content,
    'updatedAt': updatedAt.toIso8601String(),
    'isPinned': isPinned,
  };

  factory DailyStudyNote.fromJson(Map<String, dynamic> map) {
    return DailyStudyNote(
      id: map['id'] as String? ?? '',
      courseTag: map['courseTag'] as String? ?? 'General',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      isPinned: map['isPinned'] == true,
    );
  }
}

class CourseHelpQuestion {
  final String id;
  final String courseTag;
  final String authorName;
  final String question;
  final List<String> answers;
  final int upvotes;

  const CourseHelpQuestion({
    required this.id,
    required this.courseTag,
    required this.authorName,
    required this.question,
    this.answers = const [],
    this.upvotes = 1,
  });

  CourseHelpQuestion copyWith({List<String>? answers, int? upvotes}) {
    return CourseHelpQuestion(
      id: id,
      courseTag: courseTag,
      authorName: authorName,
      question: question,
      answers: answers ?? this.answers,
      upvotes: upvotes ?? this.upvotes,
    );
  }
}

class StudyHelpState {
  final List<DailyStudyNote> notes;
  final List<CourseHelpQuestion> questions;
  final List<CourseStudyGuide> guides;

  const StudyHelpState({
    required this.notes,
    required this.questions,
    required this.guides,
  });

  StudyHelpState copyWith({
    List<DailyStudyNote>? notes,
    List<CourseHelpQuestion>? questions,
    List<CourseStudyGuide>? guides,
  }) {
    return StudyHelpState(
      notes: notes ?? this.notes,
      questions: questions ?? this.questions,
      guides: guides ?? this.guides,
    );
  }
}

class StudyHelpNotifier extends Notifier<StudyHelpState> {
  static const _notesPrefsKey = 'learnova_daily_study_notes_v1';

  @override
  StudyHelpState build() {
    Future.microtask(_loadSavedNotes);
    return StudyHelpState(
      notes: _defaultNotes,
      questions: _seedQuestions,
      guides: _defaultGuides,
    );
  }

  Future<void> _loadSavedNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_notesPrefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = (jsonDecode(raw) as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(DailyStudyNote.fromJson)
          .toList();
      if (decoded.isNotEmpty) {
        state = state.copyWith(notes: decoded);
      }
    } catch (_) {}
  }

  Future<void> _persistNotes(List<DailyStudyNote> notes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _notesPrefsKey,
        jsonEncode(notes.map((n) => n.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> addNote({
    required String courseTag,
    required String title,
    required String content,
  }) async {
    final note = DailyStudyNote(
      id: 'note_${DateTime.now().millisecondsSinceEpoch}',
      courseTag: courseTag.trim().isEmpty ? 'General' : courseTag.trim(),
      title: title.trim(),
      content: content.trim(),
      updatedAt: DateTime.now(),
    );
    final updated = [note, ...state.notes];
    state = state.copyWith(notes: updated);
    await _persistNotes(updated);
  }

  Future<void> togglePinNote(String id) async {
    final updated = state.notes
        .map((n) => n.id == id ? n.copyWith(isPinned: !n.isPinned) : n)
        .toList();
    updated.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    state = state.copyWith(notes: updated);
    await _persistNotes(updated);
  }

  Future<void> deleteNote(String id) async {
    final updated = state.notes.where((n) => n.id != id).toList();
    state = state.copyWith(notes: updated);
    await _persistNotes(updated);
  }

  void askCourseQuestion({
    required String courseTag,
    required String authorName,
    required String question,
  }) {
    final q = CourseHelpQuestion(
      id: 'q_${DateTime.now().millisecondsSinceEpoch}',
      courseTag: courseTag,
      authorName: authorName,
      question: question.trim(),
    );
    state = state.copyWith(questions: [q, ...state.questions]);
  }

  void addAnswer({
    required String questionId,
    required String authorName,
    required String answer,
  }) {
    final updated = state.questions.map((q) {
      if (q.id == questionId) {
        return q.copyWith(answers: [...q.answers, '$authorName: ${answer.trim()}']);
      }
      return q;
    }).toList();
    state = state.copyWith(questions: updated);
  }

  void upvoteQuestion(String questionId) {
    final updated = state.questions
        .map((q) => q.id == questionId ? q.copyWith(upvotes: q.upvotes + 1) : q)
        .toList();
    state = state.copyWith(questions: updated);
  }

  static final List<DailyStudyNote> _defaultNotes = [
    DailyStudyNote(
      id: 'n_1',
      courseTag: 'CSE220 • Data Structures',
      title: 'Trees & BFS vs DFS Cheat Note',
      content:
          'Use BFS (Queue) for shortest path in unweighted graphs; DFS (Stack/Recursion) for cycle detection & topological sort.',
      updatedAt: DateTime(2026, 12, 26),
      isPinned: true,
    ),
    DailyStudyNote(
      id: 'n_2',
      courseTag: 'CSE311 • Database Systems',
      title: 'Normalization Quick Rule (1NF → BCNF)',
      content:
          '1NF: atomic cells. 2NF: no partial dependency on composite key. 3NF: no transitive dependency. BCNF: every determinant is a superkey.',
      updatedAt: DateTime(2026, 12, 25),
    ),
  ];

  static const List<CourseHelpQuestion> _seedQuestions = [
    CourseHelpQuestion(
      id: 'q_1',
      courseTag: 'CSE221 • Algorithms',
      authorName: 'Farhan K.',
      question:
          'When should I choose Dijkstra over Bellman-Ford for shortest path exam problems?',
      answers: [
        'Nafisa R.: Use Dijkstra (O((V+E) log V)) when all edge weights are non-negative. Use Bellman-Ford (O(VE)) when negative weights or negative cycle detection is required.',
      ],
      upvotes: 14,
    ),
    CourseHelpQuestion(
      id: 'q_2',
      courseTag: 'CSE311 • Databases',
      authorName: 'Sadia A.',
      question: 'Difference between Clustered and Non-Clustered B-Tree index?',
      answers: [
        'Tanvir A.: Clustered index sorts the actual table rows on disk (only 1 per table). Non-clustered stores pointers to rows so you can create multiple.',
      ],
      upvotes: 9,
    ),
  ];

  static const List<CourseStudyGuide> _defaultGuides = [
    CourseStudyGuide(
      courseCode: 'CSE220',
      courseTitle: 'Data Structures',
      creditLabel: '3 Credits • Core Foundation',
      weeklyOutline: [
        'Weeks 1–2: Complexity Analysis, Arrays, Linked Lists',
        'Weeks 3–4: Stacks, Queues, Recursion & Backtracking',
        'Weeks 5–7: Binary Trees, BST, AVL Rotations & Heaps',
        'Weeks 8–10: Hash Tables, Collision Resolution & Graphs',
        'Weeks 11–12: BFS/DFS Traversals & Midterm/Final Revision',
      ],
      studyMaterials: [
        'Big-O Time & Space Complexity Master Sheet',
        'Visual Pointer & Linked List Tracing Workbook',
        'Top 25 Exam Recursion & Tree Dry-Run Problems',
      ],
      examRoadmap: [
        'Step 1: Hand-trace pointers for Reverse Linked List & Stack Eval',
        'Step 2: Practice BST insert/delete & Heapify arrays on paper',
        'Step 3: Solve 5 past-paper graph traversal questions under 45 mins',
      ],
    ),
    CourseStudyGuide(
      courseCode: 'CSE221',
      courseTitle: 'Algorithms',
      creditLabel: '3 Credits • Core CSE',
      weeklyOutline: [
        'Weeks 1–2: Recurrence Relations & Master Theorem',
        'Weeks 3–4: Divide & Conquer (MergeSort, QuickSort)',
        'Weeks 5–6: Greedy Algorithms (Huffman, Kruskal, Prim)',
        'Weeks 7–9: Dynamic Programming (Knapsack, LCS, LIS)',
        'Weeks 10–12: Shortest Paths (Dijkstra, Floyd-Warshall) & NP-Completeness',
      ],
      studyMaterials: [
        'CLRS Chapter Summary + Abdul Bari Lecture Notes',
        'DP State Transition Table Template (Bottom-Up & Memoization)',
        'Master Theorem 3-Case Quick Reference Card',
      ],
      examRoadmap: [
        'Step 1: Master Master Theorem & Recursion Trees',
        'Step 2: Memorize DP table filling for 0/1 Knapsack & LCS',
        'Step 3: Trace Dijkstra & Bellman-Ford step-by-step',
      ],
    ),
    CourseStudyGuide(
      courseCode: 'CSE311',
      courseTitle: 'Database Management Systems',
      creditLabel: '3 Credits • Backend Core',
      weeklyOutline: [
        'Weeks 1–3: ER Modeling, Relational Algebra & Schema Mapping',
        'Weeks 4–6: SQL Joins, Subqueries, Views & Aggregations',
        'Weeks 7–8: Functional Dependencies & 1NF/2NF/3NF/BCNF',
        'Weeks 9–10: Indexing (B+ Trees), Query Optimization',
        'Weeks 11–12: ACID Transactions, Concurrency Control & Recovery',
      ],
      studyMaterials: [
        'SQL Join & Window Function Practice Pack',
        'Normalization Step-by-Step Worked Examples',
        'ACID & 2-Phase Locking Exam Cheat Sheet',
      ],
      examRoadmap: [
        'Step 1: Convert 3 real ER diagrams into relational schemas',
        'Step 2: Practice finding candidate keys & decomposing to BCNF',
        'Step 3: Verify serializability precedence graphs for transactions',
      ],
    ),
    CourseStudyGuide(
      courseCode: 'MAT120',
      courseTitle: 'Calculus & Linear Algebra',
      creditLabel: '3 Credits • Math / AI Core',
      weeklyOutline: [
        'Weeks 1–3: Limits, Continuity & Derivatives',
        'Weeks 4–6: Integration Techniques & Applications',
        'Weeks 7–9: Vector Spaces, Matrices & Gaussian Elimination',
        'Weeks 10–12: Eigenvalues, Eigenvectors & Multivariable Gradients',
      ],
      studyMaterials: [
        'Integration Substitution & By-Parts Formula Sheet',
        'Eigenvalues & Matrix Diagonalization Solved Pack',
        'Gradient & Partial Derivatives for Machine Learning Primer',
      ],
      examRoadmap: [
        'Step 1: Drill standard derivative & integral identities daily',
        'Step 2: Solve 10 Row-Echelon & Eigenvalue matrix problems',
        'Step 3: Take 2 timed 60-minute mock math papers',
      ],
    ),
  ];
}

final studyHelpProvider = NotifierProvider<StudyHelpNotifier, StudyHelpState>(
  StudyHelpNotifier.new,
);

/// Live OCR-driven Retake Advisor analyzing all scanned/saved semester courses
/// in [marksheetProvider] and computing exact projected CGPA gain if retaken.
final ocrRetakeRecommendationsProvider = Provider<List<RetakeCourseSuggestion>>(
  (ref) {
    final marksheet = ref.watch(marksheetProvider);
    final totalCredits = marksheet.totalCompletedCredits;
    final currentCgpa = marksheet.cumulativeCGPA;

    final suggestions = <RetakeCourseSuggestion>[];

    for (final entry in marksheet.semesterCourses.entries) {
      final semester = entry.key;
      for (final course in entry.value) {
        if (course.gradePoint < 3.0) {
          final targetGp = 4.0;
          final deltaPoints =
              (targetGp - course.gradePoint) * course.creditHours;
          final projected = totalCredits > 0
              ? ((currentCgpa * totalCredits) + deltaPoints) / totalCredits
              : targetGp;
          final gain = (projected - currentCgpa).clamp(0.0, 4.0);
          final isHigh = course.gradePoint < 2.5;

          suggestions.add(
            RetakeCourseSuggestion(
              semester: semester,
              courseCode: course.courseCode,
              courseTitle: course.courseTitle,
              creditHours: course.creditHours,
              currentGrade: course.letterGrade,
              currentGp: course.gradePoint,
              projectedCgpaIfA: projected.clamp(0.0, 4.0),
              cgpaGain: gain,
              priority: isHigh ? 'High Priority Retake' : 'Recommended Retake',
              advice: isHigh
                  ? 'Scoring an A on retake replaces ${course.letterGrade} (${course.gradePoint.toStringAsFixed(2)}) and boosts your CGPA by +${gain.toStringAsFixed(2)}.'
                  : 'Retaking this ${course.creditHours}-credit course can lift your CGPA to ${projected.toStringAsFixed(2)} (+${gain.toStringAsFixed(2)}).',
            ),
          );
        }
      }
    }

    suggestions.sort((a, b) => a.currentGp.compareTo(b.currentGp));
    return suggestions;
  },
);
