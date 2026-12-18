import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dental_queue/screens/patient/ticket_page.dart';

void main() {
  testWidgets('TicketPage affiche l ecran de prise de ticket', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TicketPage()));

    expect(find.text('Prendre un ticket'), findsOneWidget);
    expect(find.textContaining('attente dentaire'), findsOneWidget);
    expect(
      find.text('Prenez votre ticket et attendez votre tour.'),
      findsOneWidget,
    );
    expect(find.text('Prendre mon ticket'), findsOneWidget);
    expect(find.byIcon(Icons.confirmation_number), findsWidgets);
  });
}