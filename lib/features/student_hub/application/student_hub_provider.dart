import 'package:flutter_riverpod/flutter_riverpod.dart';

enum GigStatus {
  open('Open for Bids'),
  inProgress('Assigned • In Progress'),
  completed('Completed & Paid');

  final String label;
  const GigStatus(this.label);
}

class TaskMilestone {
  final String title;
  final bool isDone;

  const TaskMilestone({required this.title, this.isDone = false});

  TaskMilestone copyWith({bool? isDone}) =>
      TaskMilestone(title: title, isDone: isDone ?? this.isDone);
}

class GigBid {
  final String id;
  final String bidderName;
  final String bidderUniversity;
  final double amountBdt;
  final String deliveryTime;
  final String proposal;
  final DateTime createdAt;

  const GigBid({
    required this.id,
    required this.bidderName,
    required this.bidderUniversity,
    required this.amountBdt,
    required this.deliveryTime,
    required this.proposal,
    required this.createdAt,
  });
}

class StudentGig {
  final String id;
  final String title;
  final String category; // Tuition, Assignment Help, Debugging, UI / Slides, Notes
  final String description;
  final double budgetBdt;
  final String deadline;
  final String posterName;
  final String posterUniversity;
  final bool isMine;
  final String? imageUrl; // Network URL for seeded posts
  final String? localImagePath; // Local picked photo path for user posts
  final int upvotes;
  final int downvotes;
  final int userVote; // 1 = upvoted, -1 = downvoted, 0 = none
  final GigStatus status;
  final List<GigBid> bids;
  final String? acceptedBidId;
  final List<TaskMilestone> milestones;
  final DateTime createdAt;

  const StudentGig({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.budgetBdt,
    required this.deadline,
    required this.posterName,
    required this.posterUniversity,
    this.isMine = false,
    this.imageUrl,
    this.localImagePath,
    this.upvotes = 0,
    this.downvotes = 0,
    this.userVote = 0,
    this.status = GigStatus.open,
    this.bids = const [],
    this.acceptedBidId,
    this.milestones = const [],
    required this.createdAt,
  });

  int get netVotes => upvotes - downvotes;

  GigBid? get acceptedBid {
    if (acceptedBidId == null) return null;
    for (final b in bids) {
      if (b.id == acceptedBidId) return b;
    }
    return null;
  }

  double get progressRatio {
    if (status == GigStatus.completed) return 1.0;
    if (milestones.isEmpty) return status == GigStatus.inProgress ? 0.25 : 0.0;
    final done = milestones.where((m) => m.isDone).length;
    return done / milestones.length;
  }

  int get progressPercent => (progressRatio * 100).round();

  StudentGig copyWith({
    GigStatus? status,
    List<GigBid>? bids,
    String? acceptedBidId,
    int? upvotes,
    int? downvotes,
    int? userVote,
    List<TaskMilestone>? milestones,
  }) {
    return StudentGig(
      id: id,
      title: title,
      category: category,
      description: description,
      budgetBdt: budgetBdt,
      deadline: deadline,
      posterName: posterName,
      posterUniversity: posterUniversity,
      isMine: isMine,
      imageUrl: imageUrl,
      localImagePath: localImagePath,
      upvotes: upvotes ?? this.upvotes,
      downvotes: downvotes ?? this.downvotes,
      userVote: userVote ?? this.userVote,
      status: status ?? this.status,
      bids: bids ?? this.bids,
      acceptedBidId: acceptedBidId ?? this.acceptedBidId,
      milestones: milestones ?? this.milestones,
      createdAt: createdAt,
    );
  }
}

class WalletTransaction {
  final String id;
  final String title;
  final String subtitle;
  final double amountBdt;
  final bool isCredit;
  final DateTime timestamp;

  const WalletTransaction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amountBdt,
    required this.isCredit,
    required this.timestamp,
  });
}

class StudentHubState {
  final List<StudentGig> gigs;
  final double availableBalanceBdt;
  final double escrowBalanceBdt;
  final double totalEarnedBdt;
  final List<WalletTransaction> transactions;

  const StudentHubState({
    required this.gigs,
    required this.availableBalanceBdt,
    required this.escrowBalanceBdt,
    required this.totalEarnedBdt,
    required this.transactions,
  });

  StudentHubState copyWith({
    List<StudentGig>? gigs,
    double? availableBalanceBdt,
    double? escrowBalanceBdt,
    double? totalEarnedBdt,
    List<WalletTransaction>? transactions,
  }) {
    return StudentHubState(
      gigs: gigs ?? this.gigs,
      availableBalanceBdt: availableBalanceBdt ?? this.availableBalanceBdt,
      escrowBalanceBdt: escrowBalanceBdt ?? this.escrowBalanceBdt,
      totalEarnedBdt: totalEarnedBdt ?? this.totalEarnedBdt,
      transactions: transactions ?? this.transactions,
    );
  }
}

class StudentHubNotifier extends Notifier<StudentHubState> {
  static const List<String> gigCategories = [
    'All',
    'My Posts',
    'Tuition',
    'Assignment Help',
    'Code Debugging',
    'UI / Slides',
    'Notes & Prep',
  ];

  @override
  StudentHubState build() {
    return StudentHubState(
      gigs: _seedGigs,
      availableBalanceBdt: 3450,
      escrowBalanceBdt: 1200,
      totalEarnedBdt: 8650,
      transactions: _seedTransactions,
    );
  }

  void postGig({
    required String title,
    required String category,
    required String description,
    required double budgetBdt,
    required String deadline,
    required String posterName,
    required String posterUniversity,
    String? localImagePath,
  }) {
    final gig = StudentGig(
      id: 'gig_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      category: category,
      description: description.trim(),
      budgetBdt: budgetBdt,
      deadline: deadline.trim().isEmpty ? '3 days' : deadline.trim(),
      posterName: posterName,
      posterUniversity: posterUniversity,
      isMine: true,
      localImagePath: localImagePath,
      imageUrl: localImagePath == null
          ? 'https://images.unsplash.com/photo-1517694712202-14dd9538aa97?auto=format&fit=crop&w=900&q=70'
          : null,
      upvotes: 1,
      userVote: 1,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(gigs: [gig, ...state.gigs]);
  }

  void voteGig({required String gigId, required int direction}) {
    // direction: 1 for upvote, -1 for downvote
    final updated = state.gigs.map((g) {
      if (g.id != gigId) return g;
      var up = g.upvotes;
      var down = g.downvotes;
      final prev = g.userVote;

      if (prev == direction) {
        // Undo vote
        if (direction == 1) up = (up - 1).clamp(0, 999999);
        if (direction == -1) down = (down - 1).clamp(0, 999999);
        return g.copyWith(upvotes: up, downvotes: down, userVote: 0);
      } else {
        if (prev == 1) up = (up - 1).clamp(0, 999999);
        if (prev == -1) down = (down - 1).clamp(0, 999999);
        if (direction == 1) up += 1;
        if (direction == -1) down += 1;
        return g.copyWith(upvotes: up, downvotes: down, userVote: direction);
      }
    }).toList();

    state = state.copyWith(gigs: updated);
  }

  void placeBid({
    required String gigId,
    required String bidderName,
    required String bidderUniversity,
    required double amountBdt,
    required String deliveryTime,
    required String proposal,
  }) {
    final bid = GigBid(
      id: 'bid_${DateTime.now().millisecondsSinceEpoch}',
      bidderName: bidderName,
      bidderUniversity: bidderUniversity,
      amountBdt: amountBdt,
      deliveryTime: deliveryTime.trim().isEmpty ? '2 days' : deliveryTime.trim(),
      proposal: proposal.trim(),
      createdAt: DateTime.now(),
    );

    final updated = state.gigs.map((g) {
      if (g.id == gigId) {
        return g.copyWith(bids: [bid, ...g.bids]);
      }
      return g;
    }).toList();

    state = state.copyWith(gigs: updated);
  }

  /// Assigns a chosen bidder to the task, holds escrow, and initializes live task milestones.
  String? acceptBid({required String gigId, required String bidId}) {
    final gigIndex = state.gigs.indexWhere((g) => g.id == gigId);
    if (gigIndex < 0) return 'Gig not found.';
    final gig = state.gigs[gigIndex];
    final bid = gig.bids.where((b) => b.id == bidId).firstOrNull;
    if (bid == null) return 'Bid not found.';

    if (state.availableBalanceBdt < bid.amountBdt) {
      return 'Insufficient wallet balance (need ৳${bid.amountBdt.toStringAsFixed(0)}). Top up your wallet first.';
    }

    final updatedGigs = [...state.gigs];
    updatedGigs[gigIndex] = gig.copyWith(
      status: GigStatus.inProgress,
      acceptedBidId: bid.id,
      milestones: const [
        TaskMilestone(title: 'Task Assigned & Requirements Confirmed', isDone: true),
        TaskMilestone(title: 'First Draft / Session Completed'),
        TaskMilestone(title: 'Feedback & Revisions Verified'),
        TaskMilestone(title: 'Final Delivery Submitted'),
      ],
    );

    final tx = WalletTransaction(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Escrow Hold: ${gig.title}',
      subtitle: 'Assigned to ${bid.bidderName}',
      amountBdt: bid.amountBdt,
      isCredit: false,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      gigs: updatedGigs,
      availableBalanceBdt: state.availableBalanceBdt - bid.amountBdt,
      escrowBalanceBdt: state.escrowBalanceBdt + bid.amountBdt,
      transactions: [tx, ...state.transactions],
    );
    return null;
  }

  void toggleTaskMilestone({
    required String gigId,
    required int milestoneIndex,
  }) {
    final updated = state.gigs.map((g) {
      if (g.id != gigId || g.status != GigStatus.inProgress) return g;
      if (milestoneIndex < 0 || milestoneIndex >= g.milestones.length) return g;
      final nextMilestones = [...g.milestones];
      nextMilestones[milestoneIndex] = nextMilestones[milestoneIndex].copyWith(
        isDone: !nextMilestones[milestoneIndex].isDone,
      );
      return g.copyWith(milestones: nextMilestones);
    }).toList();
    state = state.copyWith(gigs: updated);
  }

  /// Marks an in-progress gig complete and releases escrow payout to wallet.
  void completeGigAndRelease({required String gigId}) {
    final gigIndex = state.gigs.indexWhere((g) => g.id == gigId);
    if (gigIndex < 0) return;
    final gig = state.gigs[gigIndex];
    final bid = gig.acceptedBid;
    final payout = bid?.amountBdt ?? gig.budgetBdt;

    final updatedGigs = [...state.gigs];
    updatedGigs[gigIndex] = gig.copyWith(
      status: GigStatus.completed,
      milestones: gig.milestones.map((m) => m.copyWith(isDone: true)).toList(),
    );

    final tx = WalletTransaction(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Gig Payout: ${gig.title}',
      subtitle: 'Released from Escrow (${bid?.bidderName ?? 'Student'})',
      amountBdt: payout,
      isCredit: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      gigs: updatedGigs,
      escrowBalanceBdt: (state.escrowBalanceBdt - payout).clamp(
        0,
        double.infinity,
      ),
      availableBalanceBdt: state.availableBalanceBdt + payout,
      totalEarnedBdt: state.totalEarnedBdt + payout,
      transactions: [tx, ...state.transactions],
    );
  }

  void topUpWallet({required double amountBdt, required String method}) {
    if (amountBdt <= 0) return;
    final tx = WalletTransaction(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Wallet Top-Up ($method)',
      subtitle: 'Instant deposit verified',
      amountBdt: amountBdt,
      isCredit: true,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      availableBalanceBdt: state.availableBalanceBdt + amountBdt,
      transactions: [tx, ...state.transactions],
    );
  }

  String? withdrawFromWallet({
    required double amountBdt,
    required String method,
    required String accountNumber,
  }) {
    if (amountBdt <= 0) return 'Enter a valid amount.';
    if (amountBdt > state.availableBalanceBdt) {
      return 'Insufficient available balance.';
    }
    final tx = WalletTransaction(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Withdraw to $method',
      subtitle: 'Account: $accountNumber',
      amountBdt: amountBdt,
      isCredit: false,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      availableBalanceBdt: state.availableBalanceBdt - amountBdt,
      transactions: [tx, ...state.transactions],
    );
    return null;
  }

  static final List<StudentGig> _seedGigs = [
    StudentGig(
      id: 'gig_01',
      title: 'DSA & Recursion 1-on-1 Exam Tuition (3 Sessions)',
      category: 'Tuition',
      description:
          'Need a senior CSE student to walk me through Trees, Graphs, and Dynamic Programming before my midterm next week.',
      budgetBdt: 1500,
      deadline: '4 days',
      posterName: 'Rafiul Hasan',
      posterUniversity: 'NSU • 4th Semester',
      isMine: true,
      imageUrl:
          'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?auto=format&fit=crop&w=900&q=70',
      upvotes: 18,
      downvotes: 1,
      createdAt: DateTime(2026, 12, 26),
      bids: [
        GigBid(
          id: 'bid_01',
          bidderName: 'Nafisa Rahman',
          bidderUniversity: 'BUET • CSE (CGPA 3.84)',
          amountBdt: 1400,
          deliveryTime: '3 sessions (1.5h each)',
          proposal:
              'Scored A+ in DSA & Algorithms. I will share visual whiteboard notes and 15 practice problems.',
          createdAt: DateTime(2026, 12, 26),
        ),
        GigBid(
          id: 'bid_01b',
          bidderName: 'Samiul Islam',
          bidderUniversity: 'IUT • SWE (CGPA 3.68)',
          amountBdt: 1250,
          deliveryTime: '3 evening sessions',
          proposal:
              'ICPC regionalist — can help you master DP tables and graph dry-runs fast.',
          createdAt: DateTime(2026, 12, 27),
        ),
      ],
    ),
    StudentGig(
      id: 'gig_02',
      title: 'Fix Supabase RLS & Auth Redirect Bug in Flutter Project',
      category: 'Code Debugging',
      description:
          'My semester project Flutter app keeps redirecting to login after hot restart. Need someone to debug GoRouter + Supabase session.',
      budgetBdt: 1200,
      deadline: '2 days',
      posterName: 'Tasnim Jahan',
      posterUniversity: 'BRACU • 6th Semester',
      imageUrl:
          'https://images.unsplash.com/photo-1555066931-4365d14bab8c?auto=format&fit=crop&w=900&q=70',
      upvotes: 24,
      downvotes: 0,
      status: GigStatus.inProgress,
      acceptedBidId: 'bid_02',
      milestones: const [
        TaskMilestone(title: 'Task Assigned & Requirements Confirmed', isDone: true),
        TaskMilestone(title: 'Reproduced GoRouter Auth Redirect Bug', isDone: true),
        TaskMilestone(title: 'Applied Riverpod + Supabase Session Fix'),
        TaskMilestone(title: 'Final PR & Verification Submitted'),
      ],
      createdAt: DateTime(2026, 12, 26),
      bids: [
        GigBid(
          id: 'bid_02',
          bidderName: 'Tanvir Ahmed',
          bidderUniversity: 'BRACU • 7th Semester',
          amountBdt: 1000,
          deliveryTime: 'Same day (4 hrs)',
          proposal:
              'Experienced with Flutter Riverpod + Supabase Auth. Can pair-program on Meet and fix cleanly.',
          createdAt: DateTime(2026, 12, 27),
        ),
      ],
    ),
    StudentGig(
      id: 'gig_03',
      title: 'Database Normalization & ER Diagram Assignment Review',
      category: 'Assignment Help',
      description:
          'Looking for help verifying 3NF/BCNF normalization and PostgreSQL schema queries for CSE311 lab assignment.',
      budgetBdt: 800,
      deadline: '2 days',
      posterName: 'Mahmudul Karim',
      posterUniversity: 'AIUB • 5th Semester',
      imageUrl:
          'https://images.unsplash.com/photo-1544383835-bda2bc66a55d?auto=format&fit=crop&w=900&q=70',
      upvotes: 11,
      downvotes: 2,
      createdAt: DateTime(2026, 12, 25),
    ),
    StudentGig(
      id: 'gig_04',
      title: 'Thesis Defense Pitch Deck & Figma Wireframes (15 Slides)',
      category: 'UI / Slides',
      description:
          'Need clean, modern academic presentation slides and 4 mobile app mockups for our final-year CSE thesis defense.',
      budgetBdt: 2000,
      deadline: '5 days',
      posterName: 'Sadia Afrin',
      posterUniversity: 'IUT • 8th Semester',
      imageUrl:
          'https://images.unsplash.com/photo-1586717791821-3f44a563fa4c?auto=format&fit=crop&w=900&q=70',
      upvotes: 31,
      downvotes: 1,
      createdAt: DateTime(2026, 12, 24),
    ),
  ];

  static final List<WalletTransaction> _seedTransactions = [
    WalletTransaction(
      id: 'tx_1',
      title: 'Tuition Payout: Calculus II Prep',
      subtitle: 'Completed for 2nd Sem student',
      amountBdt: 1800,
      isCredit: true,
      timestamp: DateTime(2026, 12, 25),
    ),
    WalletTransaction(
      id: 'tx_2',
      title: 'Escrow Hold: Flutter UI Polish',
      subtitle: 'Pending client approval',
      amountBdt: 1200,
      isCredit: false,
      timestamp: DateTime(2026, 12, 24),
    ),
    WalletTransaction(
      id: 'tx_3',
      title: 'Wallet Top-Up (bKash)',
      subtitle: 'Instant deposit verified',
      amountBdt: 2000,
      isCredit: true,
      timestamp: DateTime(2026, 12, 22),
    ),
  ];
}

final studentHubProvider =
    NotifierProvider<StudentHubNotifier, StudentHubState>(
      StudentHubNotifier.new,
    );
