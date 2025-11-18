// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:exposcholar/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helper.dart';

void main() {
  setUpAll(initializeTestEnvironment);

  testWidgets(
    'App loads correctly',
    (final WidgetTester tester) async {
      // Build our app and trigger a frame.
      await tester.pumpWidget(const ExpoScholarApp());

      // Verify that the app loads without errors
      expect(find.byType(ExpoScholarApp), findsOneWidget);
    },
    // Skip: Requires full app context with real providers (integration test)
    skip: true,
  );
}

