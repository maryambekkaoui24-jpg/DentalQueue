import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/tickets/ticket_cancellation.dart';

class FirestoreTicketCancellation implements TicketCancellation {
  const FirestoreTicketCancellation();

  @override
  Future<TicketCancellationResult> cancel(String ticketId) async {
    final patientId = FirebaseAuth.instance.currentUser?.uid;
    if (patientId == null) return TicketCancellationResult.notSignedIn;

    try {
      final firestore = FirebaseFirestore.instance;
      final ref = firestore.collection('tickets').doc(ticketId);
      return await firestore.runTransaction<TicketCancellationResult>((
        tx,
      ) async {
        final snapshot = await tx.get(ref);
        final data = snapshot.data();
        final ownerId = data?['userId'];
        final status = data?['statut'];

        // Check the same version of the ticket that the transaction updates.
        if (ownerId is! String ||
            status is! String ||
            !TicketCancellationPolicy.canCancel(
              patientId: patientId,
              ownerId: ownerId,
              status: status,
            )) {
          return TicketCancellationResult.notCancellable;
        }

        tx.update(ref, {
          'statut': 'annule',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
        return TicketCancellationResult.cancelled;
      });
    } on FirebaseException catch (error) {
      return error.code == 'permission-denied'
          ? TicketCancellationResult.permissionDenied
          : TicketCancellationResult.failed;
    }
  }
}
