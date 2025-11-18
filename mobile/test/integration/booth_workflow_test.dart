import 'dart:io';

import 'package:exposcholar/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database for desktop/CI environments
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  group('Booth Workflow Integration Tests', () {
    testWidgets(
      'complete booth creation workflow',
      (final WidgetTester tester) async {
      // Arrange
      app.main();
      await tester.pumpAndSettle();

      // Act & Assert - Navigate to capture screen
      expect(find.text('Capture'), findsOneWidget);
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();

      // Act & Assert - Tap capture new booth
      expect(find.text('Capture New Booth'), findsOneWidget);
      await tester.tap(find.text('Capture New Booth'));
      await tester.pumpAndSettle();

      // Act & Assert - Fill booth form
      expect(find.text('Booth Details'), findsOneWidget);

      // Fill in booth title
      final titleField = find.byType(TextFormField).first;
      await tester.enterText(titleField, 'Test Exhibition Booth');
      await tester.pumpAndSettle();

      // Fill in notes
      final notesField = find.byType(TextFormField).at(1);
      await tester.enterText(
        notesField,
        'This is a test booth for integration testing',
      );
      await tester.pumpAndSettle();

      // Act & Assert - Save booth
      await tester.tap(find.text('Save Booth'));
      await tester.pumpAndSettle();

      // Verify booth was created (navigate back to capture screen)
      expect(find.text('Capture'), findsOneWidget);
    });

    testWidgets(
      'booth list displays created booths',
      (final WidgetTester tester) async {
      // Arrange
      app.main();
      await tester.pumpAndSettle();

      // Act - Navigate to gallery
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

      // Assert - Should see booth list
      expect(find.byType(ListView), findsOneWidget);

      // If we have booths from previous test, they should be visible
      // This test would be more meaningful with actual data
    });
  });
}
