import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../src/features/screens/student_profile/provider/student_profile_provider.dart';

class SkillRoadmapNode {
  final String id;
  final int stepNumber;
  final String skillName;
  final String levelLabel;
  final String description;
  final String tutorialTitle;
  final String tutorialChannel;
  final String tutorialDuration;
  final String tutorialUrl;
  final bool isTopPriority;

  const SkillRoadmapNode({
    required this.id,
    required this.stepNumber,
    required this.skillName,
    required this.levelLabel,
    required this.description,
    required this.tutorialTitle,
    required this.tutorialChannel,
    required this.tutorialDuration,
    required this.tutorialUrl,
    this.isTopPriority = false,
  });
}

class SkillRoadmapLockState {
  final List<SkillRoadmapNode> nodes;
  final Set<String> completedNodeIds;
  final int celebrationCounter;
  final int shakeTriggerCounter;
  final String? lastShakenNodeId;
  final String? lastUnlockedSkillName;

  const SkillRoadmapLockState({
    required this.nodes,
    required this.completedNodeIds,
    this.celebrationCounter = 0,
    this.shakeTriggerCounter = 0,
    this.lastShakenNodeId,
    this.lastUnlockedSkillName,
  });

  /// Strictly enforces sequential unlocking:
  /// Node 0 is unlocked; every subsequent node stays LOCKED until the
  /// immediately preceding tutorial is completed.
  bool isNodeUnlocked(int index) {
    if (index <= 0) return true;
    if (index >= nodes.length) return false;
    final previousNode = nodes[index - 1];
    return completedNodeIds.contains(previousNode.id);
  }

  bool isNodeCompleted(String nodeId) => completedNodeIds.contains(nodeId);

  int get completedCount =>
      nodes.where((n) => completedNodeIds.contains(n.id)).length;

  double get completionRatio =>
      nodes.isEmpty ? 0.0 : (completedCount / nodes.length).clamp(0.0, 1.0);

  /// Top 3 skills the student needs to learn right now (prioritizing uncompleted nodes).
  List<SkillRoadmapNode> get topThreeSkillsToLearn {
    final uncompleted = nodes
        .where((n) => !completedNodeIds.contains(n.id))
        .toList();
    final source = uncompleted.length >= 3 ? uncompleted : nodes;
    return source.take(3).toList();
  }

  SkillRoadmapLockState copyWith({
    List<SkillRoadmapNode>? nodes,
    Set<String>? completedNodeIds,
    int? celebrationCounter,
    int? shakeTriggerCounter,
    String? lastShakenNodeId,
    String? lastUnlockedSkillName,
  }) {
    return SkillRoadmapLockState(
      nodes: nodes ?? this.nodes,
      completedNodeIds: completedNodeIds ?? this.completedNodeIds,
      celebrationCounter: celebrationCounter ?? this.celebrationCounter,
      shakeTriggerCounter: shakeTriggerCounter ?? this.shakeTriggerCounter,
      lastShakenNodeId: lastShakenNodeId ?? this.lastShakenNodeId,
      lastUnlockedSkillName:
          lastUnlockedSkillName ?? this.lastUnlockedSkillName,
    );
  }
}

class SkillRoadmapLockNotifier extends Notifier<SkillRoadmapLockState> {
  static const String _prefsKeyPrefix = 'learnova_completed_tutorials_';

  @override
  SkillRoadmapLockState build() {
    final targetCareer = ref.watch(
      studentProfileProvider.select((s) => s.targetCareer),
    );
    final nodes = _buildNodesForTrack(targetCareer);
    Future.microtask(() => _loadCompleted(targetCareer));
    return SkillRoadmapLockState(
      nodes: nodes,
      completedNodeIds: const {},
    );
  }

  String _storageKey(String track) {
    final slug = track.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return '$_prefsKeyPrefix$slug';
  }

  Future<void> _loadCompleted(String track) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_storageKey(track));
      if (saved != null && saved.isNotEmpty) {
        state = state.copyWith(completedNodeIds: saved.toSet());
      }
    } catch (_) {}
  }

  Future<void> completeNodeTutorial(String nodeId) async {
    final idx = state.nodes.indexWhere((n) => n.id == nodeId);
    if (idx < 0 || !state.isNodeUnlocked(idx)) return;
    if (state.completedNodeIds.contains(nodeId)) return;

    final updated = {...state.completedNodeIds, nodeId};
    final unlockedName = idx + 1 < state.nodes.length
        ? state.nodes[idx + 1].skillName
        : 'All Track Skills Mastered!';

    state = state.copyWith(
      completedNodeIds: updated,
      celebrationCounter: state.celebrationCounter + 1,
      lastUnlockedSkillName: unlockedName,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final targetCareer = ref.read(studentProfileProvider).targetCareer;
      await prefs.setStringList(_storageKey(targetCareer), updated.toList());
    } catch (_) {}
  }

  void triggerLockedShake(String nodeId) {
    state = state.copyWith(
      shakeTriggerCounter: state.shakeTriggerCounter + 1,
      lastShakenNodeId: nodeId,
    );
  }

  Future<void> resetProgress() async {
    state = state.copyWith(completedNodeIds: const {});
    try {
      final prefs = await SharedPreferences.getInstance();
      final targetCareer = ref.read(studentProfileProvider).targetCareer;
      await prefs.remove(_storageKey(targetCareer));
    } catch (_) {}
  }

  static List<SkillRoadmapNode> _buildNodesForTrack(String trackTitle) {
    final lower = trackTitle.toLowerCase();

    if (lower.contains('ai') ||
        lower.contains('machine learning') ||
        lower.contains('data')) {
      return const [
        SkillRoadmapNode(
          id: 'ai_1',
          stepNumber: 1,
          skillName: 'Python & NumPy Data Foundations',
          levelLabel: 'Beginner',
          description:
              'Vectorized math, matrix operations, and clean data pipelines.',
          tutorialTitle: 'Python for Data Science & NumPy Full Course',
          tutorialChannel: 'freeCodeCamp',
          tutorialDuration: '4h 12m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=python+numpy+full+course',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'ai_2',
          stepNumber: 2,
          skillName: 'Pandas & Exploratory Analytics',
          levelLabel: 'Elementary',
          description:
              'Cleaning noisy academic & real-world datasets for model training.',
          tutorialTitle: 'Pandas Complete Data Analysis Tutorial',
          tutorialChannel: 'Keith Galli',
          tutorialDuration: '1h 55m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=pandas+data+analysis+tutorial',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'ai_3',
          stepNumber: 3,
          skillName: 'Scikit-learn & XGBoost Modeling',
          levelLabel: 'Intermediate',
          description:
              'Feature engineering, cross-validation, and ensemble classifiers.',
          tutorialTitle: 'Scikit-learn & XGBoost Crash Course',
          tutorialChannel: 'StatQuest / freeCodeCamp',
          tutorialDuration: '3h 10m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=scikit+learn+xgboost+tutorial',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'ai_4',
          stepNumber: 4,
          skillName: 'PyTorch & Neural Networks',
          levelLabel: 'Advanced',
          description:
              'Train deep networks, embeddings, and attention architectures.',
          tutorialTitle: 'PyTorch for Deep Learning Bootcamp',
          tutorialChannel: 'Daniel Bourke',
          tutorialDuration: '6h 30m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=pytorch+deep+learning+course',
        ),
        SkillRoadmapNode(
          id: 'ai_5',
          stepNumber: 5,
          skillName: 'FastAPI ML Serving & Deployment',
          levelLabel: 'Professional',
          description:
              'Expose production ML inference endpoints with Docker & monitoring.',
          tutorialTitle: 'Deploy ML Models with FastAPI & Docker',
          tutorialChannel: 'Patrick Loeber',
          tutorialDuration: '2h 15m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=fastapi+docker+ml+deployment',
        ),
      ];
    }

    if (lower.contains('backend') ||
        lower.contains('cloud') ||
        lower.contains('devops')) {
      return const [
        SkillRoadmapNode(
          id: 'be_1',
          stepNumber: 1,
          skillName: 'PostgreSQL & Schema Design',
          levelLabel: 'Beginner',
          description:
              'Normalized relational modeling, indexing, and Row Level Security.',
          tutorialTitle: 'PostgreSQL Full Database Course',
          tutorialChannel: 'Amigoscode',
          tutorialDuration: '3h 40m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=postgresql+full+course',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'be_2',
          stepNumber: 2,
          skillName: 'REST APIs & Authentication',
          levelLabel: 'Elementary',
          description:
              'Build secure JWT-authenticated APIs with FastAPI or Node.js.',
          tutorialTitle: 'REST API Design & Auth Masterclass',
          tutorialChannel: 'Traversy Media',
          tutorialDuration: '2h 20m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=rest+api+jwt+authentication+tutorial',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'be_3',
          stepNumber: 3,
          skillName: 'Docker & Containerization',
          levelLabel: 'Intermediate',
          description:
              'Package reproducible microservices with multi-stage builds.',
          tutorialTitle: 'Docker Complete Tutorial for Developers',
          tutorialChannel: 'TechWorld with Nana',
          tutorialDuration: '2h 46m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=docker+tutorial+for+beginners',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'be_4',
          stepNumber: 4,
          skillName: 'CI/CD Pipelines & Cloud Infra',
          levelLabel: 'Advanced',
          description:
              'Automate testing, deployments, and cloud observability.',
          tutorialTitle: 'GitHub Actions & Cloud Deployment Guide',
          tutorialChannel: 'Fireship / Nana',
          tutorialDuration: '1h 50m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=github+actions+ci+cd+tutorial',
        ),
      ];
    }

    if (lower.contains('cyber') || lower.contains('security')) {
      return const [
        SkillRoadmapNode(
          id: 'sec_1',
          stepNumber: 1,
          skillName: 'Linux & Networking Fundamentals',
          levelLabel: 'Beginner',
          description:
              'Master TCP/IP, DNS, firewalls, and command-line administration.',
          tutorialTitle: 'Networking & Linux Essentials for Security',
          tutorialChannel: 'NetworkChuck',
          tutorialDuration: '3h 15m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=linux+networking+cybersecurity+course',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'sec_2',
          stepNumber: 2,
          skillName: 'OWASP Top 10 Web Defense',
          levelLabel: 'Intermediate',
          description:
              'Identify and remediate injection, auth bypass, and XSS risks.',
          tutorialTitle: 'OWASP Top 10 Practical Walkthrough',
          tutorialChannel: 'The Cyber Mentor',
          tutorialDuration: '2h 30m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=owasp+top+10+tutorial',
          isTopPriority: true,
        ),
        SkillRoadmapNode(
          id: 'sec_3',
          stepNumber: 3,
          skillName: 'Cryptography & Access Control',
          levelLabel: 'Advanced',
          description:
              'TLS, hashing, OAuth2/JWT verification, and zero-trust IAM.',
          tutorialTitle: 'Applied Cryptography & Zero-Trust Auth',
          tutorialChannel: 'Computerphile / freeCodeCamp',
          tutorialDuration: '2h 10m',
          tutorialUrl: 'https://www.youtube.com/results?search_query=applied+cryptography+course',
          isTopPriority: true,
        ),
      ];
    }

    // Default: Mobile Application Development (Flutter & Dart)
    return const [
      SkillRoadmapNode(
        id: 'mob_1',
        stepNumber: 1,
        skillName: 'Clean Architecture & Riverpod',
        levelLabel: 'Beginner',
        description:
            'Separate presentation, domain, and data layers with reactive state.',
        tutorialTitle: 'Flutter Clean Architecture with Riverpod',
        tutorialChannel: 'Andrea Bizzotto',
        tutorialDuration: '2h 45m',
        tutorialUrl:
            'https://www.youtube.com/results?search_query=flutter+clean+architecture+riverpod',
        isTopPriority: true,
      ),
      SkillRoadmapNode(
        id: 'mob_2',
        stepNumber: 2,
        skillName: 'REST APIs & Supabase Auth',
        levelLabel: 'Elementary',
        description:
            'Build authenticated Dio + Supabase cloud integrations securely.',
        tutorialTitle: 'Flutter & Supabase Full Stack Tutorial',
        tutorialChannel: 'Supabase Official',
        tutorialDuration: '3h 10m',
        tutorialUrl:
            'https://www.youtube.com/results?search_query=flutter+supabase+full+course',
        isTopPriority: true,
      ),
      SkillRoadmapNode(
        id: 'mob_3',
        stepNumber: 3,
        skillName: 'Automated Testing & Quality',
        levelLabel: 'Intermediate',
        description:
            'Write unit, provider, and widget tests for reliable releases.',
        tutorialTitle: 'Flutter Testing Guide: Unit & Widget Tests',
        tutorialChannel: 'Reso Coder',
        tutorialDuration: '1h 55m',
        tutorialUrl:
            'https://www.youtube.com/results?search_query=flutter+unit+widget+testing+tutorial',
        isTopPriority: true,
      ),
      SkillRoadmapNode(
        id: 'mob_4',
        stepNumber: 4,
        skillName: 'Advanced Animations & Slivers',
        levelLabel: 'Advanced',
        description:
            'Deliver 60 FPS custom painters, hero transitions, and micro-motion.',
        tutorialTitle: 'Flutter Animation Deep Dive',
        tutorialChannel: 'Flutter Official',
        tutorialDuration: '1h 40m',
        tutorialUrl:
            'https://www.youtube.com/results?search_query=flutter+custom+animations+tutorial',
      ),
      SkillRoadmapNode(
        id: 'mob_5',
        stepNumber: 5,
        skillName: 'CI/CD & Store Deployment',
        levelLabel: 'Professional',
        description:
            'Automate Play Store & App Store builds with GitHub Actions & Fastlane.',
        tutorialTitle: 'Flutter CI/CD Pipeline Complete Guide',
        tutorialChannel: 'Code with Andrea',
        tutorialDuration: '1h 25m',
        tutorialUrl:
            'https://www.youtube.com/results?search_query=flutter+ci+cd+github+actions',
      ),
    ];
  }
}

final skillRoadmapLockProvider =
    NotifierProvider<SkillRoadmapLockNotifier, SkillRoadmapLockState>(
      SkillRoadmapLockNotifier.new,
    );
