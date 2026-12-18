import 'package:flutter/material.dart';

import '../../domain/tickets/ticket_cancellation.dart';

Future<bool?> showTicketCancellationDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Annuler le rendez-vous ?'),
      content: const Text('Le ticket restera dans votre historique.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Garder le ticket'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Annuler le ticket'),
        ),
      ],
    ),
  );
}

String ticketCancellationMessage(TicketCancellationResult result) {
  return switch (result) {
    TicketCancellationResult.cancelled => 'Rendez-vous annulé.',
    TicketCancellationResult.notSignedIn => 'Reconnectez-vous pour annuler.',
    TicketCancellationResult.notCancellable =>
      'Ce ticket ne peut plus être annulé.',
    TicketCancellationResult.permissionDenied => 'Annulation non autorisée.',
    TicketCancellationResult.failed =>
      'Impossible d’annuler le ticket. Réessayez.',
  };
}
