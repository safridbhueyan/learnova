class LearningResourceModel {
  final String id;
  final String videoId;
  final String title;
  final String channelName;
  final String category;
  final String duration;
  final String difficulty;
  final String youtubeUrl;
  final String? playlistId;
  final String? playlistUrl;
  final int? playlistOrder;
  final String views;
  final double rating;
  final bool isBookmarked;
  final List<String> keyTopics;
  final String summary;

  const LearningResourceModel({
    required this.id,
    required this.videoId,
    required this.title,
    required this.channelName,
    required this.category,
    required this.duration,
    required this.difficulty,
    required this.youtubeUrl,
    this.playlistId,
    this.playlistUrl,
    this.playlistOrder,
    required this.views,
    required this.rating,
    this.isBookmarked = false,
    required this.keyTopics,
    required this.summary,
  });

  String get thumbnailUrl => 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

  static String? extractYoutubeVideoId(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return null;
    final vParam = uri.queryParameters['v'];
    if (vParam != null && vParam.isNotEmpty) return vParam;
    if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }
    final embedIdx = uri.pathSegments.indexOf('embed');
    if (embedIdx != -1 && embedIdx + 1 < uri.pathSegments.length) {
      return uri.pathSegments[embedIdx + 1];
    }
    return null;
  }

  LearningResourceModel copyWith({
    String? id,
    String? videoId,
    String? title,
    String? channelName,
    String? category,
    String? duration,
    String? difficulty,
    String? youtubeUrl,
    String? playlistId,
    String? playlistUrl,
    int? playlistOrder,
    String? views,
    double? rating,
    bool? isBookmarked,
    List<String>? keyTopics,
    String? summary,
  }) {
    return LearningResourceModel(
      id: id ?? this.id,
      videoId: videoId ?? this.videoId,
      title: title ?? this.title,
      channelName: channelName ?? this.channelName,
      category: category ?? this.category,
      duration: duration ?? this.duration,
      difficulty: difficulty ?? this.difficulty,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      playlistId: playlistId ?? this.playlistId,
      playlistUrl: playlistUrl ?? this.playlistUrl,
      playlistOrder: playlistOrder ?? this.playlistOrder,
      views: views ?? this.views,
      rating: rating ?? this.rating,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      keyTopics: keyTopics ?? this.keyTopics,
      summary: summary ?? this.summary,
    );
  }
}
