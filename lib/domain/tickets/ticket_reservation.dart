class TicketReservationRequest {
  TicketReservationRequest({
    required DateTime date,
    required String name,
    required String phone,
  }) : date = DateTime(date.year, date.month, date.day),
       name = name.trim(),
       phone = phone.trim();

  final DateTime date;
  final String name;
  final String phone;

  bool get hasContact => name.isNotEmpty && phone.isNotEmpty;

  String get dateKey =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class TicketReservationReceipt {
  const TicketReservationReceipt({
    required this.ticketId,
    required this.number,
  });

  final String ticketId;
  final int number;

  String get ticketLabel => 'DQ-${number.toString().padLeft(3, '0')}';
}

abstract class TicketReservation {
  /// Returns null when there is no authenticated patient.
  Future<TicketReservationReceipt?> reserve(TicketReservationRequest request);
}
