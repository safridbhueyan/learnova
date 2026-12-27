import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../features/academic_ocr/data/services/transcript_text_parser.dart';
import '../../../../core/models/subject_grade_model.dart';
import '../../../../core/services/database_helper.dart';

class ResultAnalyzerState {
  final List<SubjectGrade> subjects;
  final bool isPhotoScanning;
  final String? scannedPhotoName;
  final bool hasUploadedResults;
  final List<TechStackRecommendation> realRecommendations;
  final List<TechStackRecommendation> dummyRecommendations;

  const ResultAnalyzerState({
    required this.subjects,
    required this.isPhotoScanning,
    this.scannedPhotoName,
    required this.hasUploadedResults,
    required this.realRecommendations,
    required this.dummyRecommendations,
  });

  List<TechStackRecommendation> get activeRecommendations =>
      hasUploadedResults ? realRecommendations : dummyRecommendations;

  ResultAnalyzerState copyWith({
    List<SubjectGrade>? subjects,
    bool? isPhotoScanning,
    String? scannedPhotoName,
    bool? hasUploadedResults,
    List<TechStackRecommendation>? realRecommendations,
    List<TechStackRecommendation>? dummyRecommendations,
  }) {
    return ResultAnalyzerState(
      subjects: subjects ?? this.subjects,
      isPhotoScanning: isPhotoScanning ?? this.isPhotoScanning,
      scannedPhotoName: scannedPhotoName ?? this.scannedPhotoName,
      hasUploadedResults: hasUploadedResults ?? this.hasUploadedResults,
      realRecommendations: realRecommendations ?? this.realRecommendations,
      dummyRecommendations: dummyRecommendations ?? this.dummyRecommendations,
    );
  }
}

class _TrackArchetype {
  final String title;
  final List<String> domains;
  final List<String> primaryStack;
  final List<String> tools;

  const _TrackArchetype({
    required this.title,
    required this.domains,
    required this.primaryStack,
    required this.tools,
  });
}

const List<_TrackArchetype> _trackArchetypes = [
  _TrackArchetype(
    title: 'Mobile Application Development',
    domains: ['programming', 'software_engineering', 'design'],
    primaryStack: [
      'Dart & Flutter',
      'Riverpod Clean Architecture',
      'Supabase & REST APIs',
      'Responsive UI Systems',
    ],
    tools: ['Git & GitHub', 'Figma', 'CI/CD', 'Automated Testing'],
  ),
  _TrackArchetype(
    title: 'Backend & Cloud Engineering',
    domains: ['databases', 'computer_networks', 'cloud_devops', 'programming'],
    primaryStack: [
      'PostgreSQL & SQL',
      'FastAPI / Node.js',
      'Docker & Cloud Infrastructure',
      'Distributed Systems',
    ],
    tools: ['Linux', 'Git', 'API Security', 'Terraform'],
  ),
  _TrackArchetype(
    title: 'AI & Machine Learning Engineering',
    domains: ['ai_ml', 'mathematics', 'statistics', 'algorithms'],
    primaryStack: [
      'Python & NumPy/Pandas',
      'Scikit-learn & XGBoost',
      'PyTorch & Sentence-Transformers',
      'FastAPI Model Serving',
    ],
    tools: ['Jupyter', 'SQL', 'Docker', 'ML Evaluation'],
  ),
  _TrackArchetype(
    title: 'Full-Stack Software Engineering',
    domains: ['programming', 'databases', 'software_engineering'],
    primaryStack: [
      'TypeScript & React',
      'Node.js / Python APIs',
      'PostgreSQL & Supabase',
      'System Architecture',
    ],
    tools: ['Git', 'Docker', 'CI/CD', 'Playwright Testing'],
  ),
  _TrackArchetype(
    title: 'Algorithms & Competitive Systems',
    domains: ['data_structures', 'algorithms', 'mathematics'],
    primaryStack: [
      'C++ / Java / Python',
      'Advanced Data Structures',
      'Graph & Dynamic Programming',
      'Low-Latency Systems',
    ],
    tools: ['Git', 'Linux', 'Complexity Profiling'],
  ),
  _TrackArchetype(
    title: 'Data Science & Analytics',
    domains: ['statistics', 'mathematics', 'databases', 'ai_ml'],
    primaryStack: [
      'Python & Pandas',
      'SQL & Data Modeling',
      'Statistical Analytics',
      'BI Dashboards & Visualization',
    ],
    tools: ['Jupyter', 'PostgreSQL', 'NumPy', 'Tableau / Power BI'],
  ),
  _TrackArchetype(
    title: 'UI/UX Design',
    domains: ['design', 'software_engineering', 'programming'],
    primaryStack: [
      'Figma & Auto Layout',
      'Responsive Grid Systems',
      'Color Theory & Typography',
      'Prototyping & User Research',
    ],
    tools: ['Figma', 'Design Systems', 'Wireframing', 'Usability Testing'],
  ),
  _TrackArchetype(
    title: 'Cybersecurity Engineering',
    domains: ['security', 'computer_networks', 'cloud_devops'],
    primaryStack: [
      'Network & Cloud Security',
      'OWASP Application Defense',
      'Cryptography & IAM',
      'Security Auditing',
    ],
    tools: ['Linux', 'Wireshark', 'Python', 'SIEM'],
  ),
];

class ResultAnalyzerNotifier extends Notifier<ResultAnalyzerState> {
  @override
  ResultAnalyzerState build() {
    Future.microtask(_loadFromSQLite);

    const initialSubjects = [
      SubjectGrade(
        subjectName: 'Data Structures & Algorithms',
        grade: 'A+',
        gpa: 4.00,
        category: 'Algorithms',
      ),
      SubjectGrade(
        subjectName: 'Object-Oriented Programming',
        grade: 'A+',
        gpa: 4.00,
        category: 'Programming',
      ),
      SubjectGrade(
        subjectName: 'Mobile Application Development',
        grade: 'A',
        gpa: 3.75,
        category: 'Mobile Dev',
      ),
      SubjectGrade(
        subjectName: 'Database Management Systems',
        grade: 'A-',
        gpa: 3.50,
        category: 'Databases',
      ),
      SubjectGrade(
        subjectName: 'Artificial Intelligence',
        grade: 'B+',
        gpa: 3.25,
        category: 'AI & ML',
      ),
    ];

    return ResultAnalyzerState(
      isPhotoScanning: false,
      scannedPhotoName: null,
      hasUploadedResults: false,
      subjects: initialSubjects,
      dummyRecommendations: const [
        TechStackRecommendation(
          careerPathTitle: 'Preliminary Career Preview',
          suitabilityScore: 72,
          primaryTechStack: ['Scan Marksheet or PDF to Unlock'],
          complementaryTools: ['ML Kit OCR', 'Confidence Review'],
          aiReasoningText:
              'Scan a semester marksheet via Camera, Gallery, or PDF to compute data-driven career compatibility from your real course grades.',
          strongestSubjects: ['Awaiting Verified Transcript'],
        ),
      ],
      realRecommendations: _computeDynamicRecommendations(initialSubjects),
    );
  }

  Future<void> _loadFromSQLite() async {
    try {
      final dbSubjects = await DatabaseHelper.instance.getAcademicMarks();
      if (dbSubjects.isNotEmpty) {
        state = state.copyWith(
          subjects: dbSubjects,
          hasUploadedResults: true,
          realRecommendations: _computeDynamicRecommendations(dbSubjects),
        );
      }
    } catch (e) {
      debugPrint('SQLite load warning: $e');
    }
  }

  void markResultsUploaded() {
    state = state.copyWith(
      hasUploadedResults: true,
      realRecommendations: _computeDynamicRecommendations(state.subjects),
    );
  }

  Future<void> addScannedSubjectsFromOCR(
    List<SubjectGrade> newSubjects,
  ) async {
    if (newSubjects.isEmpty) return;

    final existingMap = <String, SubjectGrade>{
      for (final s in state.subjects) s.subjectName.toLowerCase(): s,
    };

    for (final sub in newSubjects) {
      existingMap[sub.subjectName.toLowerCase()] = sub;
      await DatabaseHelper.instance.deleteSubjectByName(sub.subjectName);
      await DatabaseHelper.instance.insertSubjectGrade(sub);
    }

    final merged = existingMap.values.toList();
    state = state.copyWith(
      subjects: merged,
      hasUploadedResults: true,
      isPhotoScanning: false,
      realRecommendations: _computeDynamicRecommendations(merged),
    );
  }

  Future<void> addManualSubjectGrade(SubjectGrade newSubject) async {
    await DatabaseHelper.instance.deleteSubjectByName(newSubject.subjectName);
    await DatabaseHelper.instance.insertSubjectGrade(newSubject);
    final filtered = state.subjects
        .where(
          (s) =>
              s.subjectName.toLowerCase() !=
              newSubject.subjectName.toLowerCase(),
        )
        .toList();
    final updated = [newSubject, ...filtered];
    state = state.copyWith(
      subjects: updated,
      hasUploadedResults: true,
      realRecommendations: _computeDynamicRecommendations(updated),
    );
  }

  Future<void> removeSubjectGrade(int index) async {
    if (index < 0 || index >= state.subjects.length) return;
    final target = state.subjects[index];
    await DatabaseHelper.instance.deleteSubjectByName(target.subjectName);

    final updated = List<SubjectGrade>.from(state.subjects)..removeAt(index);
    state = state.copyWith(
      subjects: updated,
      realRecommendations: _computeDynamicRecommendations(updated),
    );
  }

  /// Dynamically scores career tracks based on actual verified subject grades
  /// rather than returning a static hardcoded list (Section 6).
  static List<TechStackRecommendation> _computeDynamicRecommendations(
    List<SubjectGrade> subjects,
  ) {
    if (subjects.isEmpty) return const [];

    final maxScale = subjects.any((s) => s.gpa > 4.0) ? 10.0 : 4.0;
    final overallAvgNorm =
        subjects.fold<double>(
          0.0,
          (acc, s) => acc + (s.gpa / maxScale).clamp(0.0, 1.0),
        ) /
        subjects.length;

    final scored = <({
      _TrackArchetype archetype,
      int score,
      List<String> topSubjects,
    })>[];

    for (final arch in _trackArchetypes) {
      final matching = subjects.where((sub) {
        final domain = TranscriptTextParser.classifySubjectDomain(
          sub.category,
          sub.subjectName,
        );
        return arch.domains.contains(domain);
      }).toList();

      double domainNorm;
      if (matching.isNotEmpty) {
        final avgMatch =
            matching.fold<double>(
              0.0,
              (acc, s) => acc + (s.gpa / maxScale).clamp(0.0, 1.0),
            ) /
            matching.length;
        final coverageBonus = (matching.length * 0.03).clamp(0.0, 0.12);
        domainNorm = (avgMatch * 0.78 + overallAvgNorm * 0.22 + coverageBonus)
            .clamp(0.45, 0.98);
      } else {
        domainNorm = (overallAvgNorm * 0.72).clamp(0.40, 0.78);
      }

      final sortedMatches = (matching.isNotEmpty ? matching : subjects).toList()
        ..sort((a, b) => b.gpa.compareTo(a.gpa));

      final strongest = sortedMatches
          .take(3)
          .map((s) => '${s.subjectName} (${s.grade})')
          .toList();

      scored.add((
        archetype: arch,
        score: (domainNorm * 100).round(),
        topSubjects: strongest,
      ));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    return scored.take(3).map((item) {
      return TechStackRecommendation(
        careerPathTitle: item.archetype.title,
        suitabilityScore: item.score,
        primaryTechStack: item.archetype.primaryStack,
        complementaryTools: item.archetype.tools,
        aiReasoningText:
            'Calculated from ${subjects.length} verified academic course records. Strong performance in ${item.topSubjects.join(', ')} aligns directly with ${item.archetype.title}.',
        strongestSubjects: item.topSubjects,
      );
    }).toList();
  }
}

final resultAnalyzerProvider =
    NotifierProvider<ResultAnalyzerNotifier, ResultAnalyzerState>(
      ResultAnalyzerNotifier.new,
    );
