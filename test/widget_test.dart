import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dental_queue/main.dart';

void main() {
  testWidgets('Affiche la page d accueil DentalQueue', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    expect(find.text('DentalQueue'), findsOneWidget);
    expect(find.text('Bienvenue dans DentalQueue'), findsOneWidget);
    expect(find.text('Espace Patient'), findsOneWidget);
    expect(find.text('Espace Personnel'), findsOneWidget);
  });

  testWidgets('Ouvre la connexion Patient au clic', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomePage()));

    final patientButton = find.text('Espace Patient');
    await tester.ensureVisible(patientButton);
    await tester.tap(patientButton);
    await tester.pumpAndSettle();

    expect(find.text('Connexion Patient'), findsOneWidget);
  });

  testWidgets('Ouvre la connexion Personnel au clic', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomePage()));

    final staffButton = find.text('Espace Personnel');
    await tester.ensureVisible(staffButton);
    await tester.tap(staffButton);
    await tester.pumpAndSettle();

    expect(find.text('Connexion Personnel'), findsOneWidget);
  });
}
