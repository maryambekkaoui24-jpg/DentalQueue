import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dental_queue/screens/auth/login_page.dart';
import 'package:dental_queue/screens/auth/register_page.dart';
import 'package:dental_queue/screens/staff/staff_login_page.dart';
void main() {
  testWidgets('LoginPage refuse les champs vides', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    await tester.tap(find.widgetWithText(ElevatedButton, 'Se connecter'));
    await tester.pump();

    expect(find.text('Remplissez tous les champs'), findsOneWidget);
  });

  testWidgets('StaffLoginPage refuse les champs vides', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StaffLoginPage()));

    await tester.tap(find.widgetWithText(ElevatedButton, 'Se connecter'));
    await tester.pump();

    expect(find.text('Remplissez tous les champs'), findsOneWidget);
  });

  testWidgets('RegisterPage valide les champs obligatoires', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    final button = find.widgetWithText(ElevatedButton, 'Créer un compte');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(find.text('Entrez votre nom'), findsOneWidget);
    expect(find.text('Email invalide'), findsOneWidget);
    expect(find.text('Entrez votre téléphone'), findsOneWidget);
    expect(find.text('Minimum 6 caractères'), findsOneWidget);
  });

  testWidgets('RegisterPage verifie la confirmation du mot de passe', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Salma Test');
    await tester.enterText(fields.at(1), 'salma.test@exemple.com');
    await tester.enterText(fields.at(2), '0600000000');
    await tester.enterText(fields.at(3), '123456');
    await tester.enterText(fields.at(4), '654321');

    final button = find.widgetWithText(ElevatedButton, 'Créer un compte');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(
      find.text('Les mots de passe ne correspondent pas'),
      findsOneWidget,
    );
  });
}