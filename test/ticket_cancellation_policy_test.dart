import 'package:dental_queue/domain/tickets/ticket_cancellation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Le propriétaire peut annuler son ticket en attente', () {
    expect(
      TicketCancellationPolicy.canCancel(
        patientId: 'patient-a',
        ownerId: 'patient-a',
        status: 'en_attente',
      ),
      isTrue,
    );
  });

  test('Un patient ne peut pas annuler le ticket de quelqu’un d’autre', () {
    expect(
      TicketCancellationPolicy.canCancel(
        patientId: 'patient-b',
        ownerId: 'patient-a',
        status: 'en_attente',
      ),
      isFalse,
    );
  });

  test('Un ticket qui n’est plus en attente ne peut pas être annulé', () {
    for (final status in ['en_consultation', 'termine', 'annule']) {
      expect(
        TicketCancellationPolicy.canCancel(
          patientId: 'patient-a',
          ownerId: 'patient-a',
          status: status,
        ),
        isFalse,
        reason: status,
      );
    }
  });

  test('Sans identifiant patient, l’annulation est refusée', () {
    expect(
      TicketCancellationPolicy.canCancel(
        patientId: '',
        ownerId: '',
        status: 'en_attente',
      ),
      isFalse,
    );
  });
}
