import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dental_queue/screens/patient/patient_page.dart';

void main() {
  testWidgets('Le patient peut ouvrir le calendrier', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: PatientPage()));
    final bouton = find.text('Prendre un rendez-vous');
    await tester.ensureVisible(bouton);
    await tester.tap(bouton);
    await tester.pumpAndSettle();

    expect(find.text('Calendrier des rendez-vous'), findsOneWidget);
  });
}