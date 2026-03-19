import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foot_manager/main.dart';
import 'package:foot_manager/presentation/screens/home/home_screen.dart';

void main() {
  testWidgets('HomeScreen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // Note: Since MyApp uses Firebase and Streams, we might need to mock them for full tests.
    // This is a basic check for the presence of the dashboard title.
    await tester.pumpWidget(const MaterialApp(home: HomeScreen(teamPlayers: [])));

    // Verify that our dashboard title is present.
    expect(find.text('Foot Manager Dashboard'), findsOneWidget);
    
    // Verify that main menu cards are present.
    expect(find.text("Gestion d'Équipe"), findsOneWidget);
    expect(find.text("Tableau Tactique"), findsOneWidget);
  });
}
