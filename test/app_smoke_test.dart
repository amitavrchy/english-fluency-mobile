import 'package:english_fluency_mobile/main.dart';
import 'package:english_fluency_mobile/data/providers.dart';
import 'package:english_fluency_mobile/data/content_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('opens on Today and moves between tabs', (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [contentRepositoryProvider.overrideWithValue(AssetContentRepository())], child: const BoloApp()),
    );
    await _settle(tester);
    expect(find.text('Choose my moment'), findsOneWidget);

    await tester.tap(find.text('Say it'));
    await _settle(tester);
    expect(find.text('বলতে চাই  Say it'), findsOneWidget);

    await tester.tap(find.text('Words'));
    await _settle(tester);
    expect(find.textContaining('saved'), findsWidgets);
  });
}

/// Content decodes on a real isolate, so give it real time before settling the frame.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
  }
  await tester.pumpAndSettle();
}
