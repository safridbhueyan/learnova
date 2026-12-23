import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/main.dart';

void main() {
  testWidgets('Learnova boots via GoRouter into WelcomeScreen when unauthenticated', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: LearnovaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Start Your Journey'), findsOneWidget);
    expect(find.text('I Already Have an Account'), findsOneWidget);
  });
}
