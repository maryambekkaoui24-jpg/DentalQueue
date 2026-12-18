import 'package:dental_queue/domain/tickets/staff_ticket_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Le personnel appelle seulement un ticket en attente', () {
    const action = StaffTicketAction.callPatient;
    expect(action.canApply('en_attente'), isTrue);
    expect(action.canApply('en_consultation'), isFalse);
    expect(action.canApply('annule'), isFalse);
    expect(action.nextStatus, 'en_consultation');
  });

  test('Le personnel termine seulement une consultation en cours', () {
    const action = StaffTicketAction.finishConsultation;
    expect(action.canApply('en_consultation'), isTrue);
    expect(action.canApply('en_attente'), isFalse);
    expect(action.canApply('termine'), isFalse);
    expect(action.canApply('annule'), isFalse);
    expect(action.nextStatus, 'termine');
  });
}
