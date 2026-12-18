import 'package:dental_queue/domain/tickets/ticket_reservation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('La réservation utilise la date locale, sans l’heure', () {
    final request = TicketReservationRequest(
      date: DateTime(2026, 3, 7, 18, 30),
      name: 'Patient fictif',
      phone: '0600000000',
    );

    expect(request.date, DateTime(2026, 3, 7));
    expect(request.dateKey, '2026-03-07');
  });

  test('Le nom et le téléphone sont obligatoires après nettoyage', () {
    final missingPhone = TicketReservationRequest(
      date: DateTime(2026, 3, 7),
      name: ' Patient fictif ',
      phone: '   ',
    );
    final valid = TicketReservationRequest(
      date: DateTime(2026, 3, 7),
      name: ' Patient fictif ',
      phone: ' 0600000000 ',
    );

    expect(missingPhone.hasContact, isFalse);
    expect(valid.hasContact, isTrue);
    expect(valid.name, 'Patient fictif');
    expect(valid.phone, '0600000000');
  });

  test('Le numéro affiché reste au format DQ-003', () {
    const receipt = TicketReservationReceipt(ticketId: 'fictif', number: 3);
    expect(receipt.ticketLabel, 'DQ-003');
  });
}
