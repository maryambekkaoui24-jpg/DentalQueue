enum TicketCancellationResult {
  cancelled,
  notSignedIn,
  notCancellable,
  permissionDenied,
  failed,
}

abstract class TicketCancellation {
  Future<TicketCancellationResult> cancel(String ticketId);
}

class TicketCancellationPolicy {
  const TicketCancellationPolicy._();

  static bool canCancel({
    required String patientId,
    required String ownerId,
    required String status,
  }) {
    return patientId.isNotEmpty &&
        patientId == ownerId &&
        status == 'en_attente';
  }
}
