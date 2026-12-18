import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/queue_push_service.dart';

import '../../services/notification_service.dart';

class PatientPage extends StatelessWidget {
  const PatientPage({super.key});

  static const Color primaryColor = Color(0xFF087E8B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'DentalQueue',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryColor,
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await QueuePushService.disconnect();
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bienvenue !',
              style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bienvenue dans votre cabinet dentaire.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 25),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 38,
                      backgroundColor: Color(0xFFE0F3F4),
                      child: Icon(
                        Icons.local_hospital,
                        size: 45,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Center(
                    child: Text(
                      'Cabinet Dentaire',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  infoItem(Icons.person, 'Dentiste', 'Dr. Saad El Zaryohi'),
                  infoItem(
                    Icons.location_on,
                    'Adresse',
                    'Cabinet Dentaire Sourire, Avenue Mohammed V, Oujda',
                  ),
                  infoItem(Icons.access_time, 'Horaires', '09:00 - 17:00'),
                  infoItem(Icons.phone, 'Téléphone', '06 55 13 28 50'),
                  infoItem(
                    Icons.medical_services,
                    'Services',
                    'Soins dentaires, détartrage, consultation...',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CalendarPage()),
                  );
                },
                icon: const Icon(Icons.calendar_month),
                label: const Text(
                  'Prendre un rendez-vous',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyTicketsPage()),
                  );
                },
                icon: const Icon(Icons.confirmation_number),
                label: const Text(
                  'Mes tickets',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: const BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),
            const Center(
              child: Text(
                'Votre santé dentaire est notre priorité.',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget infoItem(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime? selectedDate;
  bool isLoading = false;

  final TextEditingController nameController = TextEditingController();

  final TextEditingController phoneController = TextEditingController();

  static const String cabinetAddress =
      'Cabinet Dentaire Sourire, Avenue Mohammed V, Oujda';

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final today = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: today.add(const Duration(days: 90)),
      helpText: 'Choisir la date du rendez-vous',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF087E8B)),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<void> confirmAppointment() async {
    if (selectedDate == null || isLoading) return;

    final name = nameController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez saisir votre nom et votre téléphone.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Veuillez vous connecter.')));
      return;
    }

    setState(() => isLoading = true);

    try {
      final firestore = FirebaseFirestore.instance;
      final d = selectedDate!;

      final appointmentDate = DateTime(d.year, d.month, d.day);

      final dateKey =
          '${d.year}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';

      final counterRef = firestore
          .collection('counters')
          .doc('tickets_$dateKey');

      final ticketRef = firestore.collection('tickets').doc();

      final number = await firestore.runTransaction<int>((transaction) async {
        final counterSnapshot = await transaction.get(counterRef);

        final next =
            ((counterSnapshot.data()?['value'] as num?)?.toInt() ?? 0) + 1;

        transaction.set(counterRef, {'value': next}, SetOptions(merge: true));

        transaction.set(ticketRef, {
          'ticketNumber': next,
          'date': Timestamp.fromDate(appointmentDate),
          'dateKey': dateKey,
          'nom': name,
          'telephone': phone,
          'email': user.email ?? '',
          'statut': 'en_attente',
          'userId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        return next;
      });

      if (!mounted) return;

      setState(() => isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AppointmentTicketPage(
            ticketNumber: 'DQ-${number.toString().padLeft(3, '0')}',
            appointmentDate: appointmentDate,
            address: cabinetAddress,
            position: number,
            ticketId: ticketRef.id,
            dateKey: dateKey,
          ),
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur Firebase : ${e.code} - ${e.message ?? ''}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Calendrier des rendez-vous'),
        backgroundColor: const Color(0xFF087E8B),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.calendar_month,
              size: 75,
              color: Color(0xFF087E8B),
            ),
            const SizedBox(height: 20),
            const Text(
              'Choisissez votre date',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              'Sélectionnez une date pour votre consultation.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 25),
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nom complet',
                prefixIcon: const Icon(Icons.person),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Numéro de téléphone',
                prefixIcon: const Icon(Icons.phone),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : chooseDate,
                icon: const Icon(Icons.calendar_today),
                label: const Text('Ouvrir le calendrier'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF087E8B),
                  side: const BorderSide(color: Color(0xFF087E8B)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (selectedDate != null)
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.event_available,
                    color: Color(0xFF087E8B),
                  ),
                  title: const Text('Date sélectionnée'),
                  subtitle: Text(formatDate(selectedDate!)),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: isLoading
                        ? null
                        : () {
                            setState(() {
                              selectedDate = null;
                            });
                          },
                  ),
                ),
              ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: selectedDate == null || isLoading
                    ? null
                    : confirmAppointment,
                icon: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.confirmation_num),
                label: Text(
                  isLoading
                      ? 'Création en cours...'
                      : 'Confirmer et prendre mon ticket',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF087E8B),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MyTicketsPage extends StatelessWidget {
  const MyTicketsPage({super.key});

  static const Color primaryColor = Color(0xFF087E8B);

  static const String cabinetAddress =
      'Cabinet Dentaire Sourire, Avenue Mohammed V, Oujda';

  String formatTicketNumber(int number) {
    return 'DQ-${number.toString().padLeft(3, '0')}';
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String statusLabel(String status) {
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

  Color statusColor(String status) {
    switch (status) {
      case 'en_attente':
        return Colors.orange;
      case 'en_consultation':
        return Colors.blue;
      case 'termine':
        return Colors.green;
      case 'annule':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Veuillez vous connecter.')),
      );
    }

    final ticketsStream = FirebaseFirestore.instance
        .collection('tickets')
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Mes tickets'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ticketsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erreur : ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          final tickets = snapshot.data?.docs.toList() ?? [];

          tickets.sort((a, b) {
            final dateA = a.data()['createdAt'] as Timestamp?;
            final dateB = b.data()['createdAt'] as Timestamp?;

            return (dateB?.millisecondsSinceEpoch ?? 0).compareTo(
              dateA?.millisecondsSinceEpoch ?? 0,
            );
          });

          if (tickets.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 75,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'Vous n’avez aucun ticket pour le moment.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final doc = tickets[index];
              final data = doc.data();

              final number = (data['ticketNumber'] as num?)?.toInt() ?? 0;

              final status = data['statut']?.toString() ?? 'en_attente';

              final timestamp = data['date'] as Timestamp?;
              final date = timestamp?.toDate() ?? DateTime.now();

              final dateKey = data['dateKey']?.toString() ?? '';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundColor: primaryColor.withValues(alpha: 0.12),
                    child: const Icon(
                      Icons.confirmation_number,
                      color: primaryColor,
                    ),
                  ),
                  title: Text(
                    formatTicketNumber(number),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Date : ${formatDate(date)}'),
                        const SizedBox(height: 6),
                        Text(
                          statusLabel(status),
                          style: TextStyle(
                            color: statusColor(status),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppointmentTicketPage(
                          ticketNumber: formatTicketNumber(number),
                          appointmentDate: date,
                          address: cabinetAddress,
                          position: number,
                          ticketId: doc.id,
                          dateKey: dateKey,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AppointmentTicketPage extends StatefulWidget {
  final String ticketNumber;
  final DateTime appointmentDate;
  final String address;
  final int position;
  final String ticketId;
  final String dateKey;

  const AppointmentTicketPage({
    super.key,
    required this.ticketNumber,
    required this.appointmentDate,
    required this.address,
    required this.position,
    required this.ticketId,
    required this.dateKey,
  });

  @override
  State<AppointmentTicketPage> createState() => _AppointmentTicketPageState();
}

class _AppointmentTicketPageState extends State<AppointmentTicketPage>
    with WidgetsBindingObserver {
  static const Color primaryColor = Color(0xFF087E8B);

  static const int minutesPerPatient = 15;

  static const int notifyWhenAhead = 2;

  Map<String, dynamic>? ticket;
  bool loaded = false;
  String? error;

  int served = 0;
  bool _notifiedSoon = false;
  bool _notifiedNow = false;
  Future<void>? _notificationSetup;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? ticketSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? servingSub;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final firestore = FirebaseFirestore.instance;

    ticketSub = firestore
        .collection('tickets')
        .doc(widget.ticketId)
        .snapshots()
        .listen(
          (snap) {
            if (!mounted) return;
            setState(() {
              ticket = snap.data();
              loaded = true;
            });
            unawaited(_checkLocalNotifications());
          },
          onError: (e) {
            if (!mounted) return;
            setState(() {
              error = '$e';
              loaded = true;
            });
          },
        );

    if (widget.dateKey.isNotEmpty) {
      servingSub = firestore
          .collection('counters')
          .doc('serving_${widget.dateKey}')
          .snapshots()
          .listen((snap) {
            if (!mounted) return;
            final v = snap.data()?['value'];
            setState(() {
              served = v is num ? v.toInt() : 0;
            });
            unawaited(_checkLocalNotifications());

          }, onError: (_) {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_checkLocalNotifications());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticketSub?.cancel();
    servingSub?.cancel();
    super.dispose();
  }

  String get todayKey {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  bool get isToday => widget.dateKey.isNotEmpty && widget.dateKey == todayKey;

  int get number => (ticket?['ticketNumber'] as num?)?.toInt() ?? 0;

  String get status => ticket?['statut']?.toString() ?? 'en_attente';

  int get ahead {
    final recalculated = ticket?['patientsAvant'];
    if (recalculated is num) return recalculated.toInt();
    final a = number - served - 1;
    return a < 0 ? 0 : a;
  }

  int get estimatedMinutes =>
      (served == 0 ? ahead : ahead + 1) * minutesPerPatient;

  String get estimatedTimeText {
    final t = DateTime.now().add(Duration(minutes: estimatedMinutes));
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  String formatMinutes(int minutes) {
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')} min';
  }

  bool get _canNotify =>
      mounted &&
      ticket != null &&
      number > 0 &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  bool get _shouldNotifyNow =>
      status == 'en_consultation' && !_notifiedNow;

  bool get _shouldNotifySoon =>
      status == 'en_attente' &&
      isToday &&
      ahead <= notifyWhenAhead &&
      !_notifiedSoon;

  Future<void> _checkLocalNotifications() async {
    if (!_canNotify || !(_shouldNotifyNow || _shouldNotifySoon)) return;
    await (_notificationSetup ??= NotificationService.init());
    // The Android permission prompt can outlast the current ticket or screen.
    if (!_canNotify) return;

    if (_shouldNotifyNow) {
      _notifiedNow = true;
      await NotificationService.show(
        id: number * 10 + 2,
        title: 'C’est votre tour !',
        body: 'Ticket ${widget.ticketNumber} : présentez-vous à la salle de consultation.',
      );
    } else if (_shouldNotifySoon) {
      _notifiedSoon = true;
      await NotificationService.show(
        id: number * 10 + 1,
        title: 'Votre tour approche',
        body: ahead == 0
            ? 'Vous êtes le prochain patient.'
            : 'Il reste $ahead patient${ahead > 1 ? 's' : ''} avant vous.',
      );
    }
  }

  String get formattedDate {
    final d = widget.appointmentDate;
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}';
  }

  String getStatusLabel(String status) {
    switch (status) {
      case 'en_attente':
        return 'En attente';
      case 'en_consultation':
        return 'En consultation';
      case 'termine':
        return 'Consultation terminée';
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
      case 'annule':
        return Colors.grey;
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

  Widget buildQueueBox(Map<String, dynamic> data) {
    final currentTicketNumber = (data['ticketNumber'] as num?)?.toInt() ?? 0;
    final soon = isToday && ahead <= notifyWhenAhead;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: soon ? const Color(0xFFFFF3E0) : const Color(0xFFEAF5F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          if (soon) ...[
            const Text(
              'Votre tour approche, préparez-vous !',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.deepOrange,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
          ],
          const Text(
            'Votre numéro de passage',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'DQ-${currentTicketNumber.toString().padLeft(3, '0')}',
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          if (isToday) ...[
            Text(
              ahead == 0
                  ? 'Vous êtes le prochain patient'
                  : '$ahead patient${ahead > 1 ? 's' : ''} avant vous',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            if (estimatedMinutes > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Entrée dans environ ${formatMinutes(estimatedMinutes)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Heure estimée : $estimatedTimeText',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Gardez cet écran ouvert pour être averti quand votre tour approche.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ] else
            Text(
              'L’estimation de l’attente sera disponible le jour de votre rendez-vous ($formattedDate).',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
        ],
      ),
    );
  }

  bool cancellingTicket = false;

  Future<void> cancelAppointment() async {
    if (cancellingTicket) return;
    final confirmed = await showDialog<bool>(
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
    if (confirmed != true || !mounted || cancellingTicket) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reconnectez-vous pour annuler.')),
      );
      return;
    }

    setState(() => cancellingTicket = true);
    try {
      final firestore = FirebaseFirestore.instance;
      final ref = firestore.collection('tickets').doc(widget.ticketId);
      final cancelled = await firestore.runTransaction<bool>((transaction) async {
        final snapshot = await transaction.get(ref);
        final data = snapshot.data();
        if (data == null ||
            data['userId'] != uid ||
            data['statut'] != 'en_attente') {
          return false;
        }
        transaction.update(ref, {
          'statut': 'annule',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cancelled
                ? 'Rendez-vous annulé.'
                : 'Ce ticket ne peut plus être annulé.',
          ),
        ),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      final message = error.code == 'permission-denied'
          ? 'Annulation non autorisée.'
          : 'Impossible d’annuler le ticket. Réessayez.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => cancellingTicket = false);
    }
  }

  Widget buildTicketContent(BuildContext context, Map<String, dynamic> data) {
    final currentStatus = data['statut']?.toString() ?? 'en_attente';

    final statusColor = getStatusColor(currentStatus);

    final isCalled = currentStatus == 'en_consultation';
    final isFinished = currentStatus == 'termine';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Card(
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            children: [
              Icon(
                isFinished
                    ? Icons.check_circle
                    : isCalled
                    ? Icons.notifications_active
                    : Icons.confirmation_num,
                color: isFinished
                    ? Colors.green
                    : isCalled
                    ? Colors.blue
                    : primaryColor,
                size: 65,
              ),
              const SizedBox(height: 15),
              Text(
                isFinished
                    ? 'Consultation terminée !'
                    : isCalled
                    ? "C'est votre tour !"
                    : currentStatus == 'annule'
                    ? 'Rendez-vous annulé'
                    : 'Rendez-vous confirmé !',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'NUMÉRO DU TICKET',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.ticketNumber,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const Divider(height: 35),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    Icon(
                      getStatusIcon(currentStatus),
                      size: 35,
                      color: statusColor,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Statut : ${getStatusLabel(currentStatus)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (isCalled)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.campaign, color: Colors.blue, size: 35),
                      SizedBox(height: 8),
                      Text(
                        "Le dentiste vous appelle !",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Veuillez vous présenter à la salle de consultation.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

              if (isFinished)
                const Text(
                  'Merci pour votre visite. Nous vous souhaitons une bonne santé !',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),

              if (currentStatus == 'en_attente') ...[
                buildQueueBox(data),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: cancellingTicket ? null : cancelAppointment,
                  icon: const Icon(Icons.event_busy),
                  label: const Text('Annuler le ticket'),
                ),
              ],

              const SizedBox(height: 25),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Date du rendez-vous',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today, color: primaryColor),
                  const SizedBox(width: 10),
                  Text(formattedDate, style: const TextStyle(fontSize: 16)),
                ],
              ),
              const SizedBox(height: 25),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Position du cabinet',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on, color: primaryColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.address,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.popUntil(context, (route) => route.isFirst);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Retour à l’accueil'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Veuillez vous connecter.')),
      );
    }

    Widget body;

    if (error != null) {
      body = Center(child: Text('Erreur : $error', textAlign: TextAlign.center));
    } else if (!loaded) {
      body = const Center(child: CircularProgressIndicator(color: primaryColor));
    } else if (ticket == null) {
      body = const Center(child: Text('Ticket introuvable.'));
    } else if (ticket!['userId'] != user.uid) {
      body = const Center(child: Text('Accès non autorisé à ce ticket.'));
    } else {
      body = buildTicketContent(context, ticket!);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Mon ticket'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: body,
    );
  }
}
