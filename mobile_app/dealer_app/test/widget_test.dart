import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquapure_dealer/main.dart';
import 'package:aquapure_dealer/providers/app_providers.dart';

void main() {
  testWidgets('AquaPureDealerApp renders without crashing',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const AquaPureDealerApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(AquaPureDealerApp), findsOneWidget);
    expect(find.text('Dealer Portal Sign In'), findsOneWidget);
  });
}
