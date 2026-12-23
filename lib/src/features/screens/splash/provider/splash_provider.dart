import 'package:flutter_riverpod/flutter_riverpod.dart';

class SplashState {
  final bool isInitialized;
  final String statusMessage;

  const SplashState({
    required this.isInitialized,
    required this.statusMessage,
  });
}

class SplashNotifier extends Notifier<SplashState> {
  @override
  SplashState build() {
    return const SplashState(
      isInitialized: false,
      statusMessage: 'Restoring Learnova Cloud Session...',
    );
  }
}

final splashProvider = NotifierProvider<SplashNotifier, SplashState>(
  SplashNotifier.new,
);
