import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/learning_resource_model.dart';
import '../../student_profile/provider/student_profile_provider.dart';

class LearningResourcesState {
  final List<LearningResourceModel> tutorials;
  final String activeCategory;
  final String searchQuery;
  final Set<String> watchedVideoIds;
  final String syncedCareerTrack;

  const LearningResourcesState({
    required this.tutorials,
    this.activeCategory = 'All',
    this.searchQuery = '',
    this.watchedVideoIds = const {},
    this.syncedCareerTrack = '',
  });

  List<LearningResourceModel> tutorialsForCategory(String category) {
    if (category == 'All') return tutorials;
    return tutorials.where((t) => t.category == category).toList();
  }

  LearningResourcesState copyWith({
    List<LearningResourceModel>? tutorials,
    String? activeCategory,
    String? searchQuery,
    Set<String>? watchedVideoIds,
    String? syncedCareerTrack,
  }) {
    return LearningResourcesState(
      tutorials: tutorials ?? this.tutorials,
      activeCategory: activeCategory ?? this.activeCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      watchedVideoIds: watchedVideoIds ?? this.watchedVideoIds,
      syncedCareerTrack: syncedCareerTrack ?? this.syncedCareerTrack,
    );
  }
}

class LearningResourcesNotifier extends Notifier<LearningResourcesState> {
  static const List<String> stackCategories = [
    'All',
    'Flutter',
    'Backend',
    'Frontend',
    'Machine Learning',
    'Data Science',
    'Algorithms',
    'CP',
    'UI/UX',
  ];

  /// Maps any student career track title to its matching curated video stack.
  static String mapCareerTrackToStack(String careerTrack) {
    final lower = careerTrack.toLowerCase();
    if (lower.contains('flutter') || lower.contains('mobile')) {
      return 'Flutter';
    }
    if (lower.contains('backend') ||
        lower.contains('cloud') ||
        lower.contains('devops') ||
        lower.contains('api')) {
      return 'Backend';
    }
    if (lower.contains('frontend') ||
        lower.contains('web') ||
        lower.contains('full-stack') ||
        lower.contains('fullstack')) {
      return 'Frontend';
    }
    if (lower.contains('machine learning') ||
        lower.contains('artificial intelligence') ||
        lower.contains('ai')) {
      return 'Machine Learning';
    }
    if (lower.contains('data')) {
      return 'Data Science';
    }
    if (lower.contains('competitive') || lower.contains('cp')) {
      return 'CP';
    }
    if (lower.contains('algorithm')) {
      return 'Algorithms';
    }
    if (lower.contains('ui') ||
        lower.contains('ux') ||
        lower.contains('design')) {
      return 'UI/UX';
    }
    return 'All';
  }

  /// Returns the curated YouTube tutorials for a specific stack (or Flutter fallback).
  static List<LearningResourceModel> curatedTutorialsForStack(String stack) {
    final matches = _curatedTutorials
        .where((t) => t.category == stack)
        .toList();
    if (matches.isNotEmpty) return matches;
    return _curatedTutorials.where((t) => t.category == 'Flutter').toList();
  }

  /// Optional full playlist URL for stacks that have an official YouTube playlist.
  static String? playlistUrlForStack(String stack) {
    return switch (stack) {
      'Backend' =>
        'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      'Flutter' =>
        'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      'Machine Learning' =>
        'https://youtube.com/playlist?list=PLoROMvodv4rMiGQp3WXShtMGgzqpfVfbU&si=-GVzh2P4XkOANY-4',
      'Frontend' =>
        'https://www.youtube.com/playlist?list=PLpPqplz6dKxXNywfDPoRagnYJB0u3Uc6z',
      'Algorithms' =>
        'https://www.youtube.com/playlist?list=PLUl4u3cNGP6317WaSNfmCvGym2ucw3oGp',
      'CP' =>
        'https://www.youtube.com/playlist?list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      'UI/UX' =>
        'https://www.youtube.com/playlist?list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      _ => null,
    };
  }

  @override
  LearningResourcesState build() {
    final activeTrack = ref.watch(
      studentProfileProvider.select((s) => s.targetCareer),
    );
    final mappedStack = mapCareerTrackToStack(activeTrack);

    return LearningResourcesState(
      tutorials: _curatedTutorials,
      activeCategory: mappedStack,
      syncedCareerTrack: activeTrack,
    );
  }

  void setCategory(String category) {
    state = state.copyWith(activeCategory: category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleBookmark(String id) {
    final updated = state.tutorials.map((t) {
      if (t.id == id) {
        return t.copyWith(isBookmarked: !t.isBookmarked);
      }
      return t;
    }).toList();
    state = state.copyWith(tutorials: updated);
  }

  void markVideoWatched(String videoId) {
    if (state.watchedVideoIds.contains(videoId)) return;
    state = state.copyWith(
      watchedVideoIds: {...state.watchedVideoIds, videoId},
    );
  }

  static const List<LearningResourceModel> _curatedTutorials = [
    // =========================================================================
    // BACKEND PLAYLIST (7 videos)
    // =========================================================================
    LearningResourceModel(
      id: 'be_01',
      videoId: 'GHTA143_b-s',
      title: 'NestJs Course for Beginners - Create a REST API',
      channelName: 'freeCodeCamp.org',
      category: 'Backend',
      duration: 'Playlist #1',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=GHTA143_b-s&list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistId: 'PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistOrder: 1,
      views: 'Curated Backend Track',
      rating: 4.9,
      keyTopics: ['NestJS', 'REST API', 'TypeScript', 'PostgreSQL'],
      summary:
          'Build a complete production-style REST API from scratch using NestJS, Prisma, Docker, and end-to-end testing.',
    ),
    LearningResourceModel(
      id: 'be_02',
      videoId: 'sFnAHC9lLaw',
      title: 'Learn NestJS – Complete Course',
      channelName: 'freeCodeCamp.org',
      category: 'Backend',
      duration: 'Playlist #2',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=sFnAHC9lLaw&list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz&index=2',
      playlistId: 'PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistOrder: 2,
      views: 'Curated Backend Track',
      rating: 4.8,
      keyTopics: ['NestJS', 'Modules', 'Guards', 'Dependency Injection'],
      summary:
          'Deep dive into NestJS architecture, controllers, providers, middleware, pipes, and authentication guards.',
    ),
    LearningResourceModel(
      id: 'be_03',
      videoId: 'TYB-Lz8YGFk',
      title:
          'Build a CRUD Rest API with Node.js, Express, PostgreSQL & Docker',
      channelName: 'Dipesh Malvia',
      category: 'Backend',
      duration: 'Playlist #3',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=TYB-Lz8YGFk&list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz&index=4',
      playlistId: 'PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistOrder: 3,
      views: 'Curated Backend Track',
      rating: 4.8,
      keyTopics: ['Node.js', 'Express', 'PostgreSQL', 'Docker'],
      summary:
          'Hands-on walkthrough creating a containerized CRUD REST service backed by PostgreSQL and Docker Compose.',
    ),
    LearningResourceModel(
      id: 'be_04',
      videoId: '5rc7gkc2Chs',
      title:
          'Getting Started With Node JS | Node JS Command Line | Tutorial #1',
      channelName: 'Dipesh Malvia',
      category: 'Backend',
      duration: 'Playlist #4',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=5rc7gkc2Chs&list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz&index=5',
      playlistId: 'PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistOrder: 4,
      views: 'Curated Backend Track',
      rating: 4.7,
      keyTopics: ['Node.js', 'CLI', 'Runtime', 'JavaScript'],
      summary:
          'Essential Node.js runtime fundamentals, environment setup, and CLI workflow for backend engineers.',
    ),
    LearningResourceModel(
      id: 'be_05',
      videoId: 'nH9E25nkk3I',
      title: 'Express JS Full Course',
      channelName: 'Anson',
      category: 'Backend',
      duration: 'Playlist #5',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=nH9E25nkk3I&list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz&index=6',
      playlistId: 'PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistOrder: 5,
      views: 'Curated Backend Track',
      rating: 4.9,
      keyTopics: ['Express.js', 'Routing', 'Middleware', 'Sessions'],
      summary:
          'Comprehensive Express.js course covering routing, validation, cookies, sessions, OAuth, and database integration.',
    ),
    LearningResourceModel(
      id: 'be_06',
      videoId: 'rOpEN1JDaD0',
      title:
          'Complete Backend Course | Build and Deploy Your First Production-Ready API',
      channelName: 'JS Mastery',
      category: 'Backend',
      duration: 'Playlist #6',
      difficulty: 'Advanced',
      youtubeUrl:
          'https://www.youtube.com/watch?v=rOpEN1JDaD0&list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz&index=7',
      playlistId: 'PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistOrder: 6,
      views: 'Curated Backend Track',
      rating: 4.9,
      keyTopics: ['Production API', 'Security', 'Rate Limiting', 'Deployment'],
      summary:
          'Architect, secure, and deploy a real-world production API with JWT auth, rate limiting, and automated workflows.',
    ),
    LearningResourceModel(
      id: 'be_07',
      videoId: 'jFfo23yIWac',
      title: 'Learn Go Programming by Building 11 Projects – Full Course',
      channelName: 'freeCodeCamp.org',
      category: 'Backend',
      duration: 'Playlist #7',
      difficulty: 'Advanced',
      youtubeUrl:
          'https://www.youtube.com/watch?v=jFfo23yIWac&list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz&index=11',
      playlistId: 'PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiqUeDXMu9RXLag5f3p17YHz',
      playlistOrder: 7,
      views: 'Curated Backend Track',
      rating: 4.9,
      keyTopics: ['Golang', 'Microservices', 'APIs', 'Concurrency'],
      summary:
          'Master Go backend engineering by building 11 practical web servers, APIs, and cloud-native services.',
    ),

    // =========================================================================
    // FLUTTER PLAYLIST (6 videos)
    // =========================================================================
    LearningResourceModel(
      id: 'fl_01',
      videoId: '5xlVP04905w',
      title: 'Dart Programming in 4 hours | Full beginners tutorial',
      channelName: 'Giraffe Academy',
      category: 'Flutter',
      duration: 'Playlist #1',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=5xlVP04905w&list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P&index=38',
      playlistId: 'PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistOrder: 1,
      views: 'Curated Flutter Track',
      rating: 4.9,
      keyTopics: ['Dart', 'OOP', 'Null Safety', 'Functions'],
      summary:
          'Master core Dart language syntax, object-oriented design, and collections before building Flutter apps.',
    ),
    LearningResourceModel(
      id: 'fl_02',
      videoId: 'pTJJsmejUOQ',
      title:
          'Flutter Course - Full Tutorial for Beginners (Build iOS and Android Apps)',
      channelName: 'freeCodeCamp.org',
      category: 'Flutter',
      duration: 'Playlist #2',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=pTJJsmejUOQ&list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P&index=44',
      playlistId: 'PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistOrder: 2,
      views: 'Curated Flutter Track',
      rating: 4.9,
      keyTopics: ['Flutter Basics', 'Widgets', 'Navigation', 'Cross-Platform'],
      summary:
          'End-to-end Flutter foundations covering widget trees, layouts, navigation, and building for iOS & Android.',
    ),
    LearningResourceModel(
      id: 'fl_03',
      videoId: 'ELFORM9fmss',
      title:
          'Flutter Clean Architecture Full Course - Bloc, Supabase, Hive, GetIt',
      channelName: 'Rivaan Ranawat',
      category: 'Flutter',
      duration: 'Playlist #3',
      difficulty: 'Advanced',
      youtubeUrl:
          'https://www.youtube.com/watch?v=ELFORM9fmss&list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistId: 'PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistOrder: 3,
      views: 'Curated Flutter Track',
      rating: 4.9,
      keyTopics: ['Clean Architecture', 'Supabase', 'SOLID', 'Local Storage'],
      summary:
          'Build a scalable production Flutter app with Clean Architecture, Supabase backend, offline caching, and DI.',
    ),
    LearningResourceModel(
      id: 'fl_04',
      videoId: 'njLEDvoDjtk',
      title:
          'Flutter App Development Course – Build a Twitter Clone with Appwrite and Riverpod',
      channelName: 'freeCodeCamp.org',
      category: 'Flutter',
      duration: 'Playlist #4',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=njLEDvoDjtk&list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P&index=3',
      playlistId: 'PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistOrder: 4,
      views: 'Curated Flutter Track',
      rating: 4.9,
      keyTopics: ['Riverpod', 'Realtime', 'Auth', 'Full-Stack Flutter'],
      summary:
          'Full-stack Flutter engineering using Riverpod state management, real-time feeds, and media uploads.',
    ),
    LearningResourceModel(
      id: 'fl_05',
      videoId: 'A2Bbhr3DGd0',
      title: 'Flutter Neumorphism Button | The Best Way',
      channelName: 'HeyFlutter.com',
      category: 'Flutter',
      duration: 'Playlist #5',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=A2Bbhr3DGd0&list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P&index=25',
      playlistId: 'PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistOrder: 5,
      views: 'Curated Flutter Track',
      rating: 4.7,
      keyTopics: ['Custom UI', 'Animations', 'Shadows', 'Micro-Interactions'],
      summary:
          'Craft tactile custom UI components and smooth press animations for modern mobile design systems.',
    ),
    LearningResourceModel(
      id: 'fl_06',
      videoId: 'uskWlQQ3eNo',
      title: 'RevenueCat App Store Connect Setup for Beginners',
      channelName: 'NoCode ProCode - Despia CEO',
      category: 'Flutter',
      duration: 'Playlist #6',
      difficulty: 'Professional',
      youtubeUrl:
          'https://www.youtube.com/watch?v=uskWlQQ3eNo&list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P&index=62',
      playlistId: 'PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLAI1zTZ1lPiopEgjmevCrrk9otQVcCf2P',
      playlistOrder: 6,
      views: 'Curated Flutter Track',
      rating: 4.8,
      keyTopics: ['App Store', 'Monetization', 'RevenueCat', 'Deployment'],
      summary:
          'Configure in-app subscriptions and App Store Connect release pipelines for production mobile apps.',
    ),

    // =========================================================================
    // DATA SCIENCE PLAYLIST (1 video)
    // =========================================================================
    LearningResourceModel(
      id: 'ds_01',
      videoId: 'mAj2RQvGjtA',
      title:
          'Learn Data Analytics Full Course 2026 | Data Analytics Complete Course',
      channelName: 'Intellipaat',
      category: 'Data Science',
      duration: 'Full Course',
      difficulty: 'Beginner',
      youtubeUrl: 'https://www.youtube.com/watch?v=mAj2RQvGjtA&list=WL',
      playlistOrder: 1,
      views: 'Curated Data Science Track',
      rating: 4.8,
      keyTopics: ['Data Analytics', 'Python', 'SQL', 'Visualization'],
      summary:
          'Complete Data Analytics & Data Science foundations covering Python, SQL, statistical analysis, and dashboards.',
    ),

    // =========================================================================
    // MACHINE LEARNING PLAYLIST (Stanford CS229)
    // =========================================================================
    LearningResourceModel(
      id: 'ml_01',
      videoId: 'jGwO_UgTS7I',
      title: 'Stanford CS229: Machine Learning Full Course – Lecture 1',
      channelName: 'Stanford Online (Andrew Ng)',
      category: 'Machine Learning',
      duration: 'Full Playlist',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=jGwO_UgTS7I&list=PLoROMvodv4rMiGQp3WXShtMGgzqpfVfbU',
      playlistId: 'PLoROMvodv4rMiGQp3WXShtMGgzqpfVfbU',
      playlistUrl:
          'https://youtube.com/playlist?list=PLoROMvodv4rMiGQp3WXShtMGgzqpfVfbU&si=-GVzh2P4XkOANY-4',
      playlistOrder: 1,
      views: 'Stanford CS229 Series',
      rating: 5.0,
      keyTopics: ['Machine Learning', 'Supervised Learning', 'Stanford CS229'],
      summary:
          'The gold-standard Stanford CS229 Machine Learning lecture series taught by Prof. Andrew Ng, with full playlist access.',
    ),

    // =========================================================================
    // FRONTEND PLAYLIST (3 videos)
    // =========================================================================
    LearningResourceModel(
      id: 'fe_01',
      videoId: 'Tef1e9FiSR0',
      title: 'The Complete Frontend Developer Roadmap',
      channelName: 'Programming with Mosh',
      category: 'Frontend',
      duration: 'Playlist #1',
      difficulty: 'Beginner',
      youtubeUrl: 'https://www.youtube.com/watch?v=Tef1e9FiSR0',
      playlistOrder: 1,
      views: 'Curated Frontend Track',
      rating: 4.9,
      keyTopics: ['HTML/CSS', 'JavaScript', 'React', 'Roadmap'],
      summary:
          'Clear step-by-step roadmap of the exact skills, frameworks, and tools needed to become a modern Frontend Engineer.',
    ),
    LearningResourceModel(
      id: 'fe_02',
      videoId: 'PJBHfF-BWlQ',
      title:
          'Supabase Complete Crash Course in Bangla | React, RLS, Realtime & Self-Hosting',
      channelName: 'Learn with Sumit - LWS',
      category: 'Frontend',
      duration: 'Playlist #2',
      difficulty: 'Intermediate',
      youtubeUrl: 'https://www.youtube.com/watch?v=PJBHfF-BWlQ',
      playlistOrder: 2,
      views: 'Curated Frontend Track',
      rating: 4.9,
      keyTopics: ['React', 'Supabase', 'RLS', 'Realtime'],
      summary:
          'Connect modern React frontends to Supabase Auth, PostgreSQL Row Level Security, and Realtime subscriptions.',
    ),
    LearningResourceModel(
      id: 'fe_03',
      videoId: 'gh2L-nNXDsY',
      title:
          'Build and Deploy A Production Ready Events Manager Website | NextJS, React, TailwindCSS',
      channelName: 'PedroTech',
      category: 'Frontend',
      duration: 'Playlist #3',
      difficulty: 'Advanced',
      youtubeUrl:
          'https://www.youtube.com/watch?v=gh2L-nNXDsY&list=PLpPqplz6dKxXNywfDPoRagnYJB0u3Uc6z',
      playlistId: 'PLpPqplz6dKxXNywfDPoRagnYJB0u3Uc6z',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLpPqplz6dKxXNywfDPoRagnYJB0u3Uc6z',
      playlistOrder: 3,
      views: 'Curated Frontend Track',
      rating: 4.8,
      keyTopics: ['Next.js', 'TailwindCSS', 'PostgreSQL', 'Full-Stack'],
      summary:
          'Build and ship a complete full-stack web app using Next.js App Router, TailwindCSS, and PostgreSQL.',
    ),

    // =========================================================================
    // ALGORITHMS PLAYLIST (2 videos)
    // =========================================================================
    LearningResourceModel(
      id: 'alg_01',
      videoId: '2P-yW7LQr08',
      title: '1. Course Overview, Interval Scheduling (MIT 6.046J)',
      channelName: 'MIT OpenCourseWare',
      category: 'Algorithms',
      duration: 'Playlist #1',
      difficulty: 'Advanced',
      youtubeUrl:
          'https://www.youtube.com/watch?v=2P-yW7LQr08&list=PLUl4u3cNGP6317WaSNfmCvGym2ucw3oGp',
      playlistId: 'PLUl4u3cNGP6317WaSNfmCvGym2ucw3oGp',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLUl4u3cNGP6317WaSNfmCvGym2ucw3oGp',
      playlistOrder: 1,
      views: 'MIT OpenCourseWare',
      rating: 5.0,
      keyTopics: ['MIT 6.046J', 'Greedy', 'Divide & Conquer', 'Complexity'],
      summary:
          'MIT Design and Analysis of Algorithms covering interval scheduling, proofs of correctness, and asymptotic bounds.',
    ),
    LearningResourceModel(
      id: 'alg_02',
      videoId: '0IAPZzGSbME',
      title: '1. Introduction to Algorithms',
      channelName: 'Abdul Bari',
      category: 'Algorithms',
      duration: 'Playlist #2',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=0IAPZzGSbME&list=PLDN4rrl48XKpZkf03iYFl-O29szjTrs_O',
      playlistId: 'PLDN4rrl48XKpZkf03iYFl-O29szjTrs_O',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLDN4rrl48XKpZkf03iYFl-O29szjTrs_O',
      playlistOrder: 2,
      views: 'Abdul Bari Series',
      rating: 5.0,
      keyTopics: ['Algorithms', 'Time Complexity', 'Recurrence', 'DSA'],
      summary:
          'Crystal-clear visual introduction to algorithm design, Big-O analysis, and core CSE problem-solving techniques.',
    ),

    // =========================================================================
    // COMPETITIVE PROGRAMMING (CP) PLAYLIST (5 videos)
    // =========================================================================
    LearningResourceModel(
      id: 'cp_01',
      videoId: '3OamzN90kPg',
      title: 'Contains Duplicate - Leetcode 217 - Python',
      channelName: 'NeetCode',
      category: 'CP',
      duration: 'Playlist #1',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=3OamzN90kPg&list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistId: 'PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistOrder: 1,
      views: 'Curated CP Track',
      rating: 4.9,
      keyTopics: ['HashSet', 'Arrays', 'LeetCode 217', 'O(n) Time'],
      summary:
          'Learn optimal HashSet lookup tradeoffs to solve duplicate detection in linear time.',
    ),
    LearningResourceModel(
      id: 'cp_02',
      videoId: '9UtInBqnCgA',
      title: 'Valid Anagram - Leetcode 242 - Python',
      channelName: 'NeetCode',
      category: 'CP',
      duration: 'Playlist #2',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=9UtInBqnCgA&list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr&index=2',
      playlistId: 'PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistOrder: 2,
      views: 'Curated CP Track',
      rating: 4.9,
      keyTopics: ['HashMap', 'Strings', 'Frequency Count', 'LeetCode 242'],
      summary:
          'Compare sorting vs character-frequency hash map approaches for string anagram verification.',
    ),
    LearningResourceModel(
      id: 'cp_03',
      videoId: 'vzdNOK2oB2E',
      title: 'Group Anagrams - Categorize Strings by Count - Leetcode 49',
      channelName: 'NeetCode',
      category: 'CP',
      duration: 'Playlist #3',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=vzdNOK2oB2E&list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr&index=4',
      playlistId: 'PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistOrder: 3,
      views: 'Curated CP Track',
      rating: 4.9,
      keyTopics: ['Hashing', 'Grouping', 'O(m·n)', 'LeetCode 49'],
      summary:
          'Eliminate O(n log n) sorting overhead using 26-character count tuples as canonical HashMap keys.',
    ),
    LearningResourceModel(
      id: 'cp_04',
      videoId: 'YPTqKIgVk-k',
      title: 'Top K Frequent Elements - Bucket Sort - Leetcode 347 - Python',
      channelName: 'NeetCode',
      category: 'CP',
      duration: 'Playlist #4',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=YPTqKIgVk-k&list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr&index=5',
      playlistId: 'PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistOrder: 4,
      views: 'Curated CP Track',
      rating: 4.9,
      keyTopics: ['Bucket Sort', 'Heaps', 'Frequency', 'LeetCode 347'],
      summary:
          'Achieve true O(n) selection of top-K elements with bucket sort frequency arrays.',
    ),
    LearningResourceModel(
      id: 'cp_05',
      videoId: 'TjFXEUCMqI8',
      title: 'Valid Sudoku - Amazon Interview Question - Leetcode 36 - Python',
      channelName: 'NeetCode',
      category: 'CP',
      duration: 'Playlist #5',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=TjFXEUCMqI8&list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr&index=7',
      playlistId: 'PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLPe9IkX86X3y5m_MvtNu2ughxsvkqUNKr',
      playlistOrder: 5,
      views: 'Curated CP Track',
      rating: 4.9,
      keyTopics: ['2D Matrix', 'HashSets', 'Sub-grids', 'LeetCode 36'],
      summary:
          'Validate rows, columns, and 3x3 sub-boxes in a single clean matrix pass using integer-divided grid keys.',
    ),

    // =========================================================================
    // UI/UX DESIGN PLAYLIST (5 videos)
    // =========================================================================
    LearningResourceModel(
      id: 'ux_01',
      videoId: 'O5IXf8qB9U4',
      title: 'Complete UI/UX Design Course with Projects | Master UI/UX Design',
      channelName: 'Ali Hassan',
      category: 'UI/UX',
      duration: 'Playlist #1',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=O5IXf8qB9U4&list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistId: 'PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistOrder: 1,
      views: 'Curated UI/UX Track',
      rating: 4.9,
      keyTopics: ['UI/UX', 'Design Process', 'Wireframing', 'Projects'],
      summary:
          'Complete hands-on UI/UX design foundation covering user flows, hierarchy, visual craft, and portfolio projects.',
    ),
    LearningResourceModel(
      id: 'ux_02',
      videoId: 'FlwYtS4mIQw',
      title: 'Master Figma Basics in One Video | Figma Tutorial For Beginners',
      channelName: 'Ali Hassan',
      category: 'UI/UX',
      duration: 'Playlist #2',
      difficulty: 'Beginner',
      youtubeUrl:
          'https://www.youtube.com/watch?v=FlwYtS4mIQw&list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_&index=2',
      playlistId: 'PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistOrder: 2,
      views: 'Curated UI/UX Track',
      rating: 4.9,
      keyTopics: ['Figma', 'Auto Layout', 'Components', 'Prototyping'],
      summary:
          'Learn frames, Auto Layout, reusable components, and interactive prototyping in Figma.',
    ),
    LearningResourceModel(
      id: 'ux_03',
      videoId: 'SKvsPh0qdQU',
      title: 'Responsive Grid Systems In Web & UI Design',
      channelName: 'Ali Hassan',
      category: 'UI/UX',
      duration: 'Playlist #3',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=SKvsPh0qdQU&list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_&index=3',
      playlistId: 'PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistOrder: 3,
      views: 'Curated UI/UX Track',
      rating: 4.8,
      keyTopics: ['Grid Systems', 'Responsive UI', 'Spacing', 'Layout'],
      summary:
          'Structure clean 4pt/8pt spacing scales and 12-column responsive layouts across mobile, tablet, and desktop.',
    ),
    LearningResourceModel(
      id: 'ux_04',
      videoId: 'h9r_UpOzajA',
      title: 'Color Theory in UI Design',
      channelName: 'Ali Hassan',
      category: 'UI/UX',
      duration: 'Playlist #4',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=h9r_UpOzajA&list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_&index=4',
      playlistId: 'PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistOrder: 4,
      views: 'Curated UI/UX Track',
      rating: 4.8,
      keyTopics: ['Color Theory', 'Contrast', 'Accessibility', 'Palettes'],
      summary:
          'Build accessible, high-contrast color systems using the 60-30-10 rule and semantic surface tokens.',
    ),
    LearningResourceModel(
      id: 'ux_05',
      videoId: 'yhqEqcWMoqs',
      title: 'Glassmorphism UI Design Tutorial for Beginners',
      channelName: 'Ali Hassan',
      category: 'UI/UX',
      duration: 'Playlist #5',
      difficulty: 'Intermediate',
      youtubeUrl:
          'https://www.youtube.com/watch?v=yhqEqcWMoqs&list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_&index=5',
      playlistId: 'PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistUrl:
          'https://www.youtube.com/playlist?list=PLdvOfoe7PXT0ouChAnR1nHlT8BJIo5hP_',
      playlistOrder: 5,
      views: 'Curated UI/UX Track',
      rating: 4.8,
      keyTopics: ['Glassmorphism', 'Visual Effects', 'Modern UI', 'Figma'],
      summary:
          'Design frosted-glass cards, translucent borders, and depth layers without sacrificing text readability.',
    ),
  ];
}

final learningResourcesProvider =
    NotifierProvider<LearningResourcesNotifier, LearningResourcesState>(
      LearningResourcesNotifier.new,
    );
