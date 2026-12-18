import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/tickets/ticket_reservation.dart';

class FirestoreTicketReservation implements TicketReservation {
  const FirestoreTicketReservation();

  @override
  Future<TicketReservationReceipt?> reserve(
    TicketReservationRequest request,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    if (!request.hasContact) {
      throw ArgumentError('Le nom et le téléphone sont obligatoires.');
    }

    final firestore = FirebaseFirestore.instance;
    final dateKey = request.dateKey;
    final counterRef = firestore.collection('counters').doc('tickets_$dateKey');
    final ticketRef = firestore.collection('tickets').doc();

    final number = await firestore.runTransaction<int>((tx) async {
      final counter = await tx.get(counterRef);
      final next = ((counter.data()?['value'] as num?)?.toInt() ?? 0) + 1;

      tx.set(counterRef, {'value': next}, SetOptions(merge: true));
      tx.set(ticketRef, {
        'ticketNumber': next,
        'date': Timestamp.fromDate(request.date),
        'dateKey': dateKey,
        'nom': request.name,
        'telephone': request.phone,
        'email': user.email ?? '',
        'statut': 'en_attente',
        'userId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return next;
    });

    return TicketReservationReceipt(ticketId: ticketRef.id, number: number);
  }
}
