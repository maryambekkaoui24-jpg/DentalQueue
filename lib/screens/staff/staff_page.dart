import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  String selectedStatus = 'en_attente';

  Future<void> updateTicketStatus(String ticketId, String status) async {
    try {
      await firestore.collection('tickets').doc(ticketId).update({
        'statut': status,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'en_consultation'
                ? 'Patient appelé'
                : 'Consultation terminée',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> callNextPatient() async {
    try {
      final snapshot = await firestore
          .collection('tickets')
          .where('statut', isEqualTo: 'en_attente')
          .get();

      if (snapshot.docs.isEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun patient en attente')),
        );

        return;
      }

      final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
        snapshot.docs,
      );

      docs.sort((a, b) {
        final aNumber = (a.data()['ticketNumber'] ?? 0) as int;
        final bNumber = (b.data()['ticketNumber'] ?? 0) as int;

        return aNumber.compareTo(bNumber);
      });

      final nextPatient = docs.first;

      await updateTicketStatus(nextPatient.id, 'en_consultation');
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l’appel : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  int getTicketNumber(Map<String, dynamic> data) {
    final value = data['ticketNumber'];

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return 0;
  }

  String getEmail(Map<String, dynamic> data) {
    return data['email']?.toString() ?? 'Patient';
  }

  String getStatusLabel(String status) {
    switch (status) {
      case 'en_attente':
        return 'En attente';
      case 'en_consultation':
        return 'En consultation';
      case 'termine':
        return 'Terminé';
      default:
        return status;
    }
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'en_attente':
        return Colors.orange;
      case 'en_consultation':
        return Colors.blue;
      case 'termine':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData getStatusIcon(String status) {
    switch (status) {
      case 'en_attente':
        return Icons.access_time;
      case 'en_consultation':
        return Icons.medical_services;
      case 'termine':
        return Icons.check_circle;
      default:
        return Icons.info;
    }
  }

  Widget buildStatCard(String title, int number, IconData icon, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 30, color: color),
            const SizedBox(height: 8),
            Text(
              '$number',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTicketCard(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();

    final ticketNumber = getTicketNumber(data);
    final email = getEmail(data);
    final status = data['statut']?.toString() ?? 'en_attente';

    Timestamp? timestamp;

    if (data['date'] is Timestamp) {
      timestamp = data['date'] as Timestamp;
    }

    String dateText = '';

    if (timestamp != null) {
      final date = timestamp.toDate();

      dateText =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year} à '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    final statusColor = getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F5FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    ticketNumber.toString().padLeft(3, '0'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF168AAD),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Ticket N° ${ticketNumber.toString().padLeft(3, '0')}',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    if (dateText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        dateText,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(getStatusIcon(status), color: statusColor, size: 20),
                const SizedBox(width: 10),
                Text(
                  'Statut : ${getStatusLabel(status)}',
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (status == 'en_attente')
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  updateTicketStatus(document.id, 'en_consultation');
                },
                icon: const Icon(Icons.phone),
                label: const Text(
                  'Appeler ce patient',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF168AAD),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else if (status == 'en_consultation')
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  updateTicketStatus(document.id, 'termine');
                },
                icon: const Icon(Icons.check),
                label: const Text(
                  'Terminer la consultation',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    'Consultation terminée',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTicketsStream() {
    return firestore
        .collection('tickets')
        .where('statut', isEqualTo: selectedStatus)
        .snapshots();
  }

  Widget buildTicketsList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: getTicketsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF168AAD)),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 15),
                  const Text(
                    'Erreur lors du chargement des tickets',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        docs.sort((a, b) {
          final aNumber = getTicketNumber(a.data());
          final bNumber = getTicketNumber(b.data());

          return aNumber.compareTo(bNumber);
        });

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selectedStatus == 'en_attente'
                      ? Icons.people_outline
                      : selectedStatus == 'en_consultation'
                      ? Icons.medical_services_outlined
                      : Icons.check_circle_outline,
                  size: 70,
                  color: Colors.grey,
                ),
                const SizedBox(height: 15),
                Text(
                  selectedStatus == 'en_attente'
                      ? 'Aucun patient en attente'
                      : selectedStatus == 'en_consultation'
                      ? 'Aucun patient en consultation'
                      : 'Aucune consultation terminée',
                  style: const TextStyle(
                    fontSize: 17,
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            return buildTicketCard(docs[index]);
          },
        );
      },
    );
  }

  Widget buildStatusButton(String status, String label, IconData icon) {
    final selected = selectedStatus == status;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: ElevatedButton.icon(
          onPressed: () {
            setState(() {
              selectedStatus = status;
            });
          },
          icon: Icon(icon, size: 19),
          label: Text(label, textAlign: TextAlign.center),
          style: ElevatedButton.styleFrom(
            backgroundColor: selected ? const Color(0xFF168AAD) : Colors.white,
            foregroundColor: selected ? Colors.white : const Color(0xFF168AAD),
            elevation: selected ? 3 : 0,
            side: const BorderSide(color: Color(0xFF168AAD)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FB),
      appBar: AppBar(
        title: const Text(
          'Espace Staff',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF168AAD),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(15, 20, 15, 20),
            decoration: const BoxDecoration(
              color: Color(0xFF168AAD),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: firestore
                      .collection('tickets')
                      .where('statut', isEqualTo: 'en_attente')
                      .snapshots(),
                  builder: (context, waitingSnapshot) {
                    final waitingCount = waitingSnapshot.data?.docs.length ?? 0;

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: firestore
                          .collection('tickets')
                          .where('statut', isEqualTo: 'en_consultation')
                          .snapshots(),
                      builder: (context, consultationSnapshot) {
                        final consultationCount =
                            consultationSnapshot.data?.docs.length ?? 0;

                        return StreamBuilder<
                          QuerySnapshot<Map<String, dynamic>>
                        >(
                          stream: firestore
                              .collection('tickets')
                              .where('statut', isEqualTo: 'termine')
                              .snapshots(),
                          builder: (context, finishedSnapshot) {
                            final finishedCount =
                                finishedSnapshot.data?.docs.length ?? 0;

                            return Row(
                              children: [
                                buildStatCard(
                                  'En attente',
                                  waitingCount,
                                  Icons.access_time,
                                  Colors.orange,
                                ),
                                buildStatCard(
                                  'Consultation',
                                  consultationCount,
                                  Icons.medical_services,
                                  Colors.blue,
                                ),
                                buildStatCard(
                                  'Terminés',
                                  finishedCount,
                                  Icons.check_circle,
                                  Colors.green,
                                ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: callNextPatient,
                    icon: const Icon(Icons.volume_up),
                    label: const Text(
                      'Appeler le patient suivant',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF168AAD),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                buildStatusButton(
                  'en_attente',
                  'En attente',
                  Icons.access_time,
                ),
                buildStatusButton(
                  'en_consultation',
                  'En consultation',
                  Icons.medical_services,
                ),
                buildStatusButton('termine', 'Terminés', Icons.check_circle),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(child: buildTicketsList()),
        ],
      ),
    );
  }
}
