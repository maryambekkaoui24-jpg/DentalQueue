import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TicketPage extends StatefulWidget {
  const TicketPage({super.key});

  @override
  State<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends State<TicketPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  bool isLoading = false;

  int? ticketNumber;
  int? position;
  DateTime? ticketDate;

  @override
  void initState() {
    super.initState();
    nameController.text = FirebaseAuth.instance.currentUser?.displayName ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  String get dayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> createTicket() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Veuillez vous connecter')));
      return;
    }

    final name = nameController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez saisir votre nom et téléphone')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final firestore = FirebaseFirestore.instance;
      final ticketRef = firestore.collection('tickets').doc();
      final counterRef = firestore.collection('counters').doc('tickets');

      final now = DateTime.now();

      final number = await firestore.runTransaction<int>((transaction) async {
        final snapshot = await transaction.get(counterRef);

        final currentNumber = (snapshot.data()?['value'] as num?)?.toInt() ?? 0;

        final nextNumber = currentNumber + 1;

        transaction.set(counterRef, {
          'value': nextNumber,
        }, SetOptions(merge: true));

        transaction.set(ticketRef, {
          'ticketNumber': nextNumber,
          'nom': name,
          'telephone': phone,
          'email': user.email ?? '',
          'userId': user.uid,
          'statut': 'en_attente',
          'date': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'dateKey': dayKey,
        });

        return nextNumber;
      });

      final waitingTickets = await firestore
          .collection('tickets')
          .where('userId',isEqualTo: user.uid)
          .where('statut', isEqualTo: 'en_attente')
          .get();

      int currentPosition = 1;

      for (final doc in waitingTickets.docs) {
        if (doc.id == ticketRef.id) continue;

        final data = doc.data();

        if (data['dateKey'] != dayKey) continue;

        final createdAt = data['createdAt'];

        if (createdAt is Timestamp && createdAt.toDate().isBefore(now)) {
          currentPosition++;
        }
      }

      if (!mounted) return;

      setState(() {
        ticketNumber = number;
        position = currentPosition;
        ticketDate = now;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la création : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String getPositionText(int position) {
    if (position == 1) return '1er';
    return '${position}ème';
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FB),
      appBar: AppBar(
        title: const Text('Prendre un ticket'),
        backgroundColor: const Color(0xFF168AAD),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: ticketNumber == null
              ? Column(
                  children: [
                    const Icon(
                      Icons.confirmation_number,
                      size: 85,
                      color: Color(0xFF168AAD),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'File d’attente dentaire',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Veuillez confirmer vos informations avant de prendre votre ticket.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                    const SizedBox(height: 30),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Nom complet',
                        prefixIcon: const Icon(Icons.person),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Numéro de téléphone',
                        prefixIcon: const Icon(Icons.phone),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton.icon(
                        onPressed: isLoading ? null : createTicket,
                        icon: isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.confirmation_number),
                        label: Text(
                          isLoading
                              ? 'Création en cours...'
                              : 'Prendre mon ticket',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF168AAD),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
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
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 25),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F5FA),
                        borderRadius: BorderRadius.circular(18),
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
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF168AAD),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'N° ${ticketNumber!.toString().padLeft(3, '0')}',
                            style: const TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF168AAD),
                            ),
                          ),
                          const Divider(height: 30),
                          infoRow(Icons.person, 'Nom', nameController.text),
                          infoRow(
                            Icons.phone,
                            'Téléphone',
                            phoneController.text,
                          ),
                          infoRow(
                            Icons.calendar_today,
                            'Date',
                            formatDate(ticketDate!),
                          ),
                          const Divider(height: 30),
                          const Text(
                            'VOTRE POSITION',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            getPositionText(position!),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF168AAD),
                            ),
                          ),
                          Text(
                            position == 1
                                ? 'Vous êtes le premier patient'
                                : 'patients avant vous',
                            style: const TextStyle(color: Colors.grey),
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    const Text(
                      'Veuillez patienter, votre tour arrivera bientôt.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget infoRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF168AAD)),
          const SizedBox(width: 12),
          Text(
            '$title : ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
