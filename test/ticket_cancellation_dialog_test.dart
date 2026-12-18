import 'package:dental_queue/presentation/tickets/ticket_cancellation_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final confirm in [false, true]) {
    testWidgets(
      confirm
          ? 'Le patient confirme l’annulation'
          : 'Le patient garde son ticket',
      (tester) async {
        bool? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return TextButton(
                    onPressed: () async {
                      result = await showTicketCancellationDialog(context);
                    },
                    child: const Text('Ouvrir'),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Ouvrir'));
        await tester.pumpAndSettle();
        expect(
          find.text('Le ticket restera dans votre historique.'),
          findsOneWidget,
        );

        await tester.tap(
          find.text(confirm ? 'Annuler le ticket' : 'Garder le ticket'),
        );
        await tester.pumpAndSettle();
        expect(result, confirm);
      },
    );
  }
}
