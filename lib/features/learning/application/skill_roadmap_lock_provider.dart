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

  /// Builds strictly locked sequential roadmap nodes exclusively from the
  /// student's selected stack's curated YouTube playlist.
  static List<SkillRoadmapNode> _buildNodesForTrack(String trackTitle) {
    final mappedStack = LearningResourcesNotifier.mapCareerTrackToStack(
      trackTitle,
    );
    final stackKey = mappedStack == 'All' ? 'Flutter' : mappedStack;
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
