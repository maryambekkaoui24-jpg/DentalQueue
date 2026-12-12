import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'ticket_page.dart';

class PatientPage extends StatelessWidget {
  const PatientPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Patient'),
        backgroundColor: const Color(0xFF168AAD),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              if (context.mounted) {
                Navigator.popUntil(context, (route) => route.isFirst);
              }
            },
          ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Veuillez vous connecter'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('tickets')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Erreur de chargement des tickets'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final myTickets = [...snapshot.data!.docs];

                myTickets.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;

                  final aNumber = aData['ticketNumber'] as int? ?? 0;
                  final bNumber = bData['ticketNumber'] as int? ?? 0;

                  return bNumber.compareTo(aNumber);
                });

                if (myTickets.isEmpty) {
                  return _emptyPage(context, user.email ?? 'Patient');
                }

                // Dernier ticket du patient
                final myTicket = myTickets.first;
                final myData = myTicket.data() as Map<String, dynamic>;

                final int myNumber =
                    (myData['ticketNumber'] as num?)?.toInt() ?? 0;
                final myStatus = myData['statut'] ?? 'en_attente';

                // Lecture du compteur public (autorisé par les règles Firestore)
                return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('counters')
                      .doc('serving_current')
                      .snapshots(),
                  builder: (context, queueSnapshot) {
                    if (queueSnapshot.hasError) {
                      return const Center(
                        child: Text('Erreur de chargement de la file'),
                      );
                    }

                    if (queueSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final servingData = queueSnapshot.data?.data();
                    final int servingNumber =
                        (servingData?['value'] as num?)?.toInt() ?? 0;
                    final int patientsBefore =
                        (myNumber - servingNumber - 1).clamp(0, 999);

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.person,
                            size: 75,
                            color: Color(0xFF168AAD),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Bienvenue dans votre espace Patient',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            user.email ?? 'Patient',
                            style: const TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 25),
                          Card(
                            elevation: 3,
                            child: Padding(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                children: [
                                  const Text(
                                    'Votre numéro de ticket',
                                    style: TextStyle(fontSize: 17),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    myNumber.toString().padLeft(3, '0'),
                                    style: const TextStyle(
                                      fontSize: 45,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF168AAD),
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                  _statusWidget(myStatus),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (myStatus == 'en_attente') ...[
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.people,
                                      size: 40,
                                      color: Colors.orange,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '$patientsBefore',
                                      style: const TextStyle(
                                        fontSize: 35,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange,
                                      ),
                                    ),
                                    const Text(
                                      'Patients avant vous',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 15),
                            const Text(
                              'Veuillez patienter. Votre tour approche !',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                          if (myStatus == 'en_consultation')
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.notifications_active,
                                      color: Colors.green,
                                      size: 45,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'C’est votre tour !',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (myStatus == 'termine')
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                      size: 45,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Votre consultation est terminée',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 17,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 25),
                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const TicketPage(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.confirmation_number),
                              label: const Text('Prendre un autre ticket'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _statusWidget(dynamic status) {
    Color color;
    String label;

    switch (status) {
      case 'en_consultation':
        color = Colors.blue;
        label = 'En consultation';
        break;
      case 'termine':
        color = Colors.green;
        label = 'Terminé';
        break;
      default:
        color = Colors.orange;
        label = 'En attente';
    }

    return Chip(
      label: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
      backgroundColor: color.withValues(alpha: 0.12),
    );
  }

  Widget _emptyPage(BuildContext context, String email) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.confirmation_number_outlined,
              size: 75,
              color: Color(0xFF168AAD),
            ),
            const SizedBox(height: 15),
            const Text(
              'Bienvenue dans votre espace Patient',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(email),
            const SizedBox(height: 25),
            const Text('Vous n’avez pas encore de ticket.'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TicketPage()),
                  );
                },
                icon: const Icon(Icons.confirmation_number),
                label: const Text('Prendre un ticket'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}