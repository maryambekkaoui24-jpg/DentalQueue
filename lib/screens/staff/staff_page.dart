import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/queue_push_service.dart';

class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  String selectedStatus = 'en_attente';
  DateTime selectedDay = DateTime.now();

  String get dayKey {
    final d = selectedDay;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String get dayLabel {
    final d = selectedDay;
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}';
  }

  Query<Map<String, dynamic>> ticketsQuery(String status) {
    return firestore
        .collection('tickets')
        .where('dateKey', isEqualTo: dayKey)
        .where('statut', isEqualTo: status);
  }

  bool exporting = false;

  String csvCell(Object? value) {
    var text = (value?.toString() ?? '').replaceAll(RegExp(r'[\r\n]+'), ' ');
    if (RegExp(r'^\s*[=+\-@]').hasMatch(text) || text.startsWith('\t')) {
      text = "'$text";
    }
    return '"${text.replaceAll('"', '""')}"';
  }

  String exportTimestamp(Object? value) =>
      value is Timestamp ? value.toDate().toUtc().toIso8601String() : '';

  Future<void> exportDay() async {
    if (exporting) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final date = dayKey;
    setState(() => exporting = true);
    try {
      final staff = await firestore.collection('staff').doc(uid)
          .get(const GetOptions(source: Source.server));
      if (!staff.exists) throw StateError('Accès personnel requis.');
      final snapshot = await firestore.collection('tickets')
          .where('dateKey', isEqualTo: date)
          .get(const GetOptions(source: Source.server));
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;
      if (snapshot.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun rendez-vous pour cette date.')),
        );
        return;
      }
      final docs = snapshot.docs.toList()
        ..sort((a, b) => getTicketNumber(a.data()).compareTo(getTicketNumber(b.data())));
      final rows = <List<Object?>>[
        ['Ticket', 'Patient', 'Téléphone', 'E-mail', 'Jour du rendez-vous',
         'Statut', 'Réservé le (UTC)', 'Consultation début (UTC)',
         'Consultation fin (UTC)', 'Annulé le (UTC)'],
        for (final doc in docs)
          [
            'DQ-${getTicketNumber(doc.data()).toString().padLeft(3, '0')}',
            doc.data()['nom'],
            doc.data()['telephone'],
            doc.data()['email'],
            date,
            getStatusLabel(doc.data()['statut']?.toString() ?? ''),
            exportTimestamp(doc.data()['createdAt']),
            exportTimestamp(doc.data()['consultationStartedAt']),
            exportTimestamp(doc.data()['consultationCompletedAt']),
            exportTimestamp(doc.data()['cancelledAt']),
          ],
      ];
      final csv = rows.map((row) => row.map(csvCell).join(';')).join('\r\n');
      final result = await FilePicker.saveFile(
        fileName: 'DentalQueue-$date.csv',
        bytes: Uint8List.fromList(utf8.encode('\uFEFF$csv\r\n')),
        mimeType: 'text/csv',
        dialogTitle: 'Enregistrer l’historique du cabinet',
      );
      if (!mounted || result == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Historique enregistré.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Export impossible. Vérifiez votre accès et votre connexion.')),
      );
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> pickDay() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDay,
      firstDate: DateTime(now.year - 1),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Choisir le jour à afficher',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );

    if (picked != null) {
      setState(() {
        selectedDay = picked;
      });
    }
  }

  Future<void> updateTicketStatus(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
    String status,
  ) async {
    try {
      final ref = document.reference;
      final calling = status == 'en_consultation';
      final expected = calling ? 'en_attente' : 'en_consultation';

      await firestore.runTransaction<void>((tx) async {
        final ticket = await tx.get(ref);
        final data = ticket.data();
        if (data == null || data['statut'] != expected) {
          throw StateError('Le ticket a changé de statut. Réessayez.');
        }

        if (calling) {
          final key = (data['dateKey'] as String?) ?? dayKey;
          final number = getTicketNumber(data);
          final counterRef = firestore.collection('counters').doc('serving_$key');
          final counter = await tx.get(counterRef);
          final current = (counter.data()?['value'] as num?)?.toInt() ?? 0;
          if (number > current) {
            tx.set(counterRef, {'value': number}, SetOptions(merge: true));
          }
        }

        tx.update(ref, {'statut': status});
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
      final snapshot = await ticketsQuery('en_attente').get();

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

      docs.sort(
        (a, b) =>
            getTicketNumber(a.data()).compareTo(getTicketNumber(b.data())),
      );

      await updateTicketStatus(docs.first, 'en_consultation');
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

    if (value is num) return value.toInt();

    return 0;
  }

  String getPatientName(Map<String, dynamic> data) {
    final name = data['nom']?.toString().trim() ?? '';

    if (name.isNotEmpty) return name;

    return 'Nom non renseigné';
  }

  String getPhone(Map<String, dynamic> data) {
    final phone = data['telephone']?.toString().trim() ?? '';

    if (phone.isNotEmpty) return phone;

    return 'Téléphone non renseigné';
  }

  String getEmail(Map<String, dynamic> data) {
    final email = data['email']?.toString().trim() ?? '';

    if (email.isNotEmpty) return email;

    return 'E-mail non renseigné';
  }

  String getStatusLabel(String status) {
    switch (status) {
      case 'en_attente':
        return 'En attente';
      case 'en_consultation':
        return 'En consultation';
      case 'termine':
        return 'Terminé';
      case 'annule':
        return 'Annulé';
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
    final name = getPatientName(data);
    final phone = getPhone(data);
    final email = getEmail(data);
    final status = data['statut']?.toString() ?? 'en_attente';

    String dateText = '';

    if (data['date'] is Timestamp) {
      final date = (data['date'] as Timestamp).toDate();

      dateText =
          'Rendez-vous le '
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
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
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5F5FA),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'DQ-${ticketNumber.toString().padLeft(3, '0')}',
                                  maxLines: 1,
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
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone,
                          size: 17,
                          color: Color(0xFF168AAD),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            phone,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.email, size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            email,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Ticket DQ-${ticketNumber.toString().padLeft(3, '0')}',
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
                  updateTicketStatus(document, 'en_consultation');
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
                  updateTicketStatus(document, 'termine');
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

  Widget buildTicketsList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ticketsQuery(selectedStatus).snapshots(),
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

        final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
          snapshot.data?.docs ?? [],
        );

        docs.sort(
          (a, b) =>
              getTicketNumber(a.data()).compareTo(getTicketNumber(b.data())),
        );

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
        child: ElevatedButton(
          onPressed: () {
            setState(() {
              selectedStatus = status;
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: selected ? const Color(0xFF168AAD) : Colors.white,
            foregroundColor: selected ? Colors.white : const Color(0xFF168AAD),
            elevation: selected ? 3 : 0,
            side: const BorderSide(color: Color(0xFF168AAD)),
            minimumSize: const Size(0, 58),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 17),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildCount(String status, String title, IconData icon, Color color) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ticketsQuery(status).snapshots(),
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;

        return buildStatCard(title, count, icon, color);
      },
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
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final navigator = Navigator.of(context);
              await QueuePushService.disconnect();
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
              navigator.popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 20),
            decoration: const BoxDecoration(
              color: Color(0xFF168AAD),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: pickDay,
                    icon: const Icon(
                      Icons.calendar_today,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: Text(
                      'Jour : $dayLabel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: exporting ? null : exportDay,
                    icon: const Icon(Icons.download),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    label: const Text('Exporter le jour'),
                  ),
                ),
                Row(
                  children: [
                    buildCount(
                      'en_attente',
                      'En attente',
                      Icons.access_time,
                      Colors.orange,
                    ),
                    buildCount(
                      'en_consultation',
                      'Consultation',
                      Icons.medical_services,
                      Colors.blue,
                    ),
                    buildCount(
                      'termine',
                      'Terminés',
                      Icons.check_circle,
                      Colors.green,
                    ),
                  ],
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
                buildStatusButton('annule', 'Annulés', Icons.cancel_outlined),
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
