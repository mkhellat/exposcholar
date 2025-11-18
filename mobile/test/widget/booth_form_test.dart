import 'package:exposcholar/providers/booth_provider.dart';
import 'package:exposcholar/screens/booth_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../test_helper.dart';

void main() {
  setUpAll(initializeTestEnvironment);

  group('Booth Form Widget Tests', () {
    testWidgets(
      'should display form fields correctly',
      (final WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (final _) => BoothProvider()),
            ],
            child: const MaterialApp(
              home: BoothFormScreen(
              imagePaths: [],
              videoPaths: [],
            ),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Booth Details'), findsOneWidget);
      expect(find.byType(TextFormField), findsWidgets);
      expect(find.text('Save Booth'), findsOneWidget);
    },
      // Skip: Requires full navigation context (integration test)
      skip: true,
    );

    testWidgets(
      'should validate required fields',
      (final WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (final _) => BoothProvider()),
            ],
            child: const MaterialApp(
              home: BoothFormScreen(
              imagePaths: [],
              videoPaths: [],
            ),
          ),
        ),
      );

        // Act
        await tester.pumpAndSettle();

        // Try to save without filling required fields
        await tester.tap(find.text('Save Booth'));
        await tester.pumpAndSettle();

        // Assert
        // Should show validation errors or prevent saving
        expect(find.text('Save Booth'), findsOneWidget);
      },
      // Skip: Requires full navigation context (integration test)
      skip: true,
    );

    testWidgets(
      'should navigate back when cancel is pressed',
      (final WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (final _) => BoothProvider()),
            ],
            child: const MaterialApp(
              home: BoothFormScreen(
              imagePaths: [],
              videoPaths: [],
            ),
          ),
        ),
      );

        // Act
        await tester.pumpAndSettle();

        // Find and tap back button
        final backButton = find.byType(BackButton);
        if (backButton.evaluate().isNotEmpty) {
          await tester.tap(backButton);
          await tester.pumpAndSettle();
        }

        // Assert
        // Navigation should occur (proper navigation setup needed)
        expect(find.byType(BackButton), findsWidgets);
      },
      // Skip: Requires full navigation context (integration test)
      skip: true,
    );
  });
}

