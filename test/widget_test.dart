import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditrial/app.dart';

void main() {
  testWidgets('MediTrail app loads the login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MediTrailApp()));
    await tester.pumpAndSettle();

    expect(find.text('MediTrail'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
