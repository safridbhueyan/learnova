import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../src/features/screens/learning_resources/provider/learning_resources_provider.dart';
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
  final String videoId;
  final String? playlistUrl;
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
    required this.videoId,
    this.playlistUrl,
    this.isTopPriority = false,
  });

  String get thumbnailUrl => 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
}

class StackProgressSummary {
  final String stackName;
  final int completed;
  final int total;

  const StackProgressSummary({
    required this.stackName,
    required this.completed,
    required this.total,
  });

  bool get isMastered => total > 0 && completed >= total;
  double get ratio => total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
}

/// Persistent store preserving tutorial completion progress across EVERY career
/// stack simultaneously, keyed by canonical stack name (`Flutter`, `Backend`, etc.).
class AllStacksProgressNotifier extends Notifier<Map<String, Set<String>>> {
  static const String _prefsKey = 'learnova_all_stacks_tutorial_progress_v2';

  @override
  Map<String, Set<String>> build() {
    Future.microtask(_loadAll);
    return const {};
  }

  Future<void> _loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final mapped = <String, Set<String>>{};
      for (final entry in decoded.entries) {
        final list = (entry.value as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toSet();
        if (list.isNotEmpty) {
          mapped[entry.key] = list;
        }
      }
      if (mapped.isNotEmpty) {
        state = mapped;
      }
    } catch (_) {}
  }

  Future<void> _persist(Map<String, Set<String>> next) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serializable = next.map(
        (key, value) => MapEntry(key, value.toList()),
      );
      await prefs.setString(_prefsKey, jsonEncode(serializable));
    } catch (_) {}
  }

  Future<void> markCompleted(String stackKey, String nodeId) async {
    final current = state[stackKey] ?? const <String>{};
    if (current.contains(nodeId)) return;
    final next = {
      ...state,
      stackKey: {...current, nodeId},
    };
    state = next;
    await _persist(next);
  }

  Future<void> resetStack(String stackKey) async {
    if (!state.containsKey(stackKey)) return;
    final next = {...state}..remove(stackKey);
    state = next;
    await _persist(next);
  }
}

final allStacksProgressProvider =
    NotifierProvider<AllStacksProgressNotifier, Map<String, Set<String>>>(
      AllStacksProgressNotifier.new,
    );

class SkillRoadmapLockState {
  final String activeStackKey;
  final List<SkillRoadmapNode> nodes;
  final Set<String> completedNodeIds;
  final List<StackProgressSummary> allStacksProgress;
  final int celebrationCounter;
  final int shakeTriggerCounter;
  final String? lastShakenNodeId;
  final String? lastUnlockedSkillName;

  const SkillRoadmapLockState({
    required this.activeStackKey,
    required this.nodes,
    required this.completedNodeIds,
    this.allStacksProgress = const [],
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

  bool get isCurrentStackMastered =>
      nodes.isNotEmpty && completedCount >= nodes.length;

  double get completionRatio =>
      nodes.isEmpty ? 0.0 : (completedCount / nodes.length).clamp(0.0, 1.0);

  int get totalCompletedAcrossAllStacks =>
      allStacksProgress.fold<int>(0, (sum, s) => sum + s.completed);

  /// Top 3 skills the student needs to learn right now (prioritizing uncompleted nodes).
  List<SkillRoadmapNode> get topThreeSkillsToLearn {
    final uncompleted = nodes
        .where((n) => !completedNodeIds.contains(n.id))
        .toList();
    final source = uncompleted.length >= 3 ? uncompleted : nodes;
    return source.take(3).toList();
  }

  SkillRoadmapLockState copyWith({
    String? activeStackKey,
    List<SkillRoadmapNode>? nodes,
    Set<String>? completedNodeIds,
    List<StackProgressSummary>? allStacksProgress,
    int? celebrationCounter,
    int? shakeTriggerCounter,
    String? lastShakenNodeId,
    String? lastUnlockedSkillName,
  }) {
    return SkillRoadmapLockState(
      activeStackKey: activeStackKey ?? this.activeStackKey,
      nodes: nodes ?? this.nodes,
      completedNodeIds: completedNodeIds ?? this.completedNodeIds,
      allStacksProgress: allStacksProgress ?? this.allStacksProgress,
      celebrationCounter: celebrationCounter ?? this.celebrationCounter,
      shakeTriggerCounter: shakeTriggerCounter ?? this.shakeTriggerCounter,
      lastShakenNodeId: lastShakenNodeId ?? this.lastShakenNodeId,
      lastUnlockedSkillName:
          lastUnlockedSkillName ?? this.lastUnlockedSkillName,
    );
  }
}

class SkillRoadmapLockNotifier extends Notifier<SkillRoadmapLockState> {
  static String canonicalStackKey(String trackTitle) {
    final mapped = LearningResourcesNotifier.mapCareerTrackToStack(trackTitle);
    return mapped == 'All' ? 'Flutter' : mapped;
  }

  @override
  SkillRoadmapLockState build() {
    final targetCareer = ref.watch(
      studentProfileProvider.select((s) => s.targetCareer),
    );
    final allProgressMap = ref.watch(allStacksProgressProvider);
    final stackKey = canonicalStackKey(targetCareer);
    final nodes = _buildNodesForStack(stackKey);
    final completedForActive = allProgressMap[stackKey] ?? const <String>{};

    final summaries = <StackProgressSummary>[];
    for (final entry in allProgressMap.entries) {
      if (entry.value.isEmpty) continue;
      final total = LearningResourcesNotifier.curatedTutorialsForStack(
        entry.key,
      ).length;
      summaries.add(
        StackProgressSummary(
          stackName: entry.key,
          completed: entry.value.length.clamp(0, total),
          total: total,
        ),
      );
    }

    return SkillRoadmapLockState(
      activeStackKey: stackKey,
      nodes: nodes,
      completedNodeIds: completedForActive,
      allStacksProgress: summaries,
    );
  }

  Future<void> completeNodeTutorial(String nodeId) async {
    final idx = state.nodes.indexWhere((n) => n.id == nodeId);
    if (idx < 0 || !state.isNodeUnlocked(idx)) return;
    if (state.completedNodeIds.contains(nodeId)) return;

    final unlockedName = idx + 1 < state.nodes.length
        ? state.nodes[idx + 1].skillName
        : '${state.activeStackKey} Stack Mastered!';

    await ref
        .read(allStacksProgressProvider.notifier)
        .markCompleted(state.activeStackKey, nodeId);

    state = state.copyWith(
      celebrationCounter: state.celebrationCounter + 1,
      lastUnlockedSkillName: unlockedName,
    );
  }

  void triggerLockedShake(String nodeId) {
    state = state.copyWith(
      shakeTriggerCounter: state.shakeTriggerCounter + 1,
      lastShakenNodeId: nodeId,
    );
  }

  Future<void> resetProgress() async {
    await ref
        .read(allStacksProgressProvider.notifier)
        .resetStack(state.activeStackKey);
  }

  static List<SkillRoadmapNode> _buildNodesForStack(String stackKey) {
    final tutorials = LearningResourcesNotifier.curatedTutorialsForStack(
      stackKey,
    );

    return List.generate(tutorials.length, (index) {
      final video = tutorials[index];
      return SkillRoadmapNode(
        id: video.id,
        stepNumber: index + 1,
        skillName: video.title,
        levelLabel: video.difficulty,
        description: video.summary,
        tutorialTitle: video.title,
        tutorialChannel: video.channelName,
        tutorialDuration: video.duration,
        tutorialUrl: video.youtubeUrl,
        videoId: video.videoId,
        playlistUrl: video.playlistUrl,
        isTopPriority: index < 3,
      );
    });
  }
}

final skillRoadmapLockProvider =
    NotifierProvider<SkillRoadmapLockNotifier, SkillRoadmapLockState>(
      SkillRoadmapLockNotifier.new,
    );
