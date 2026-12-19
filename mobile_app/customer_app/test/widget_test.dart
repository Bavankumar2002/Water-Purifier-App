import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquapure_customer/main.dart';
import 'package:aquapure_customer/providers/app_providers.dart';

void main() {
  testWidgets('AquaPureCustomerApp renders without crashing',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const AquaPureCustomerApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(AquaPureCustomerApp), findsOneWidget);
    expect(find.text('Customer Sign In'), findsOneWidget);
  });
}
