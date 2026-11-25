import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TicketPage extends StatefulWidget {
  const TicketPage({super.key});

  @override
  State<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends State<TicketPage> {
  bool isLoading = false;

  int? ticketNumber;
  DateTime? ticketDate;

  Future<void> createTicket() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez vous connecter'),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final ticketRef = firestore.collection('tickets').doc();

      final counterRef =
          firestore.collection('counters').doc('tickets');

      final now = DateTime.now();

      final number = await firestore.runTransaction<int>(
        (transaction) async {
          final snapshot = await transaction.get(counterRef);

          final currentNumber =
              (snapshot.data()?['value'] as int?) ?? 0;

          final nextNumber = currentNumber + 1;

          transaction.set(counterRef, {
            'value': nextNumber,
          });

          transaction.set(ticketRef, {
            'ticketNumber': nextNumber,
            'date': FieldValue.serverTimestamp(),
            'email': user.email ?? '',
            'statut': 'en_attente',
            'userId': user.uid,
          });

          return nextNumber;
        },
      );

      if (!mounted) return;

      setState(() {
        ticketNumber = number;
        ticketDate = now;
        isLoading = false;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la création: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prendre un ticket'),
        backgroundColor: const Color(0xFF168AAD),
        foregroundColor: Colors.white,
      ),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),

          child: ticketNumber == null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.confirmation_number,
                      size: 90,
                      color: Color(0xFF168AAD),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      'File d’attente dentaire',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Prenez votre ticket et attendez votre tour.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),

                    const SizedBox(height: 35),

                    SizedBox(
                      width: double.infinity,
                      height: 55,

                      child: ElevatedButton.icon(
                        onPressed:
                            isLoading ? null : createTicket,

                        icon: isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.confirmation_number,
                              ),

                        label: Text(
                          isLoading
                              ? 'Création en cours...'
                              : 'Prendre mon ticket',
                        ),

                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF168AAD),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                )

              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 85,
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Votre ticket a été créé avec succès !',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 30),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),

                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F5FA),
                        borderRadius:
                            BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFF168AAD),
                          width: 2,
                        ),
                      ),

                      child: Column(
                        children: [
                          const Text(
                            'VOTRE NUMÉRO DE TICKET',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF168AAD),
                            ),
                          ),

                          const SizedBox(height: 15),

                          Text(
                            'N° ${ticketNumber!.toString().padLeft(3, '0')}',
                            style: const TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF168AAD),
                            ),
                          ),

                          const SizedBox(height: 20),

                          const Text(
                            'Statut : EN ATTENTE',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),

                          const SizedBox(height: 15),

                          Text(
                            'Date : ${ticketDate!.day}/${ticketDate!.month}/${ticketDate!.year}',
                            style: const TextStyle(
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      'Veuillez patienter, votre tour arrivera bientôt.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}