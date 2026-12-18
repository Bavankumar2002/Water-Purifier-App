import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aquapure_mobile/main.dart';

void main() {
  testWidgets('AquaPureApp renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: AquaPureApp()));
    expect(find.byType(AquaPureApp), findsOneWidget);
  });
}
