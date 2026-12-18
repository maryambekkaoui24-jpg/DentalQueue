enum StaffTicketAction {
  callPatient('en_attente', 'en_consultation'),
  finishConsultation('en_consultation', 'termine');

  const StaffTicketAction(this.expectedStatus, this.nextStatus);

  final String expectedStatus;
  final String nextStatus;

  bool canApply(Object? currentStatus) => currentStatus == expectedStatus;
}

int queueTicketNumber(Object? value) => value is num ? value.toInt() : 0;

abstract class StaffTicketQueue {
  Future<String?> nextWaitingTicketId(String dateKey);

  Future<void> changeStatus({
    required String ticketId,
    required String fallbackDateKey,
    required StaffTicketAction action,
  });
}
