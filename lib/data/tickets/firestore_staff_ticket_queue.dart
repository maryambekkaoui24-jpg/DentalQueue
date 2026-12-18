import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/tickets/staff_ticket_queue.dart';

class FirestoreStaffTicketQueue implements StaffTicketQueue {
  const FirestoreStaffTicketQueue();

  @override
  Future<String?> nextWaitingTicketId(String dateKey) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('tickets')
        .where('dateKey', isEqualTo: dateKey)
        .where(
          'statut',
          isEqualTo: StaffTicketAction.callPatient.expectedStatus,
        )
        .get();

    if (snapshot.docs.isEmpty) return null;

    final docs = snapshot.docs.toList()
      ..sort(
        (a, b) =>
            queueTicketNumber(a.data()['ticketNumber'])
                .compareTo(queueTicketNumber(b.data()['ticketNumber'])),
      );
    return docs.first.id;
  }

  @override
  Future<void> changeStatus({
    required String ticketId,
    required String fallbackDateKey,
    required StaffTicketAction action,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final ref = firestore.collection('tickets').doc(ticketId);

    await firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(ref);
      final data = snapshot.data();
      if (data == null || !action.canApply(data['statut'])) {
        throw StateError('Le ticket a changé de statut. Réessayez.');
      }

      if (action == StaffTicketAction.callPatient) {
        final key = (data['dateKey'] as String?) ?? fallbackDateKey;
        final number = queueTicketNumber(data['ticketNumber']);
        final counterRef = firestore.collection('counters').doc('serving_$key');
        final counter = await tx.get(counterRef);
        final current = (counter.data()?['value'] as num?)?.toInt() ?? 0;
        if (number > current) {
          tx.set(counterRef, {'value': number}, SetOptions(merge: true));
        }
      }

      tx.update(ref, {'statut': action.nextStatus});
    });
  }
}
