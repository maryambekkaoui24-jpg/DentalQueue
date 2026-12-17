import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'services/queue_push_service.dart';
import 'screens/auth/login_page.dart';
import 'screens/staff/staff_login_page.dart';
import 'screens/patient/patient_page.dart';
import 'screens/staff/staff_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const DentalQueueApp());
  unawaited(QueuePushService.start());
}

class DentalQueueApp extends StatelessWidget {
  const DentalQueueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DentalQueue',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF168AAD)),
        useMaterial3: true,
      ),
      home: const SessionStartPage(),
    );
  }
}

class SessionStartPage extends StatefulWidget {
  const SessionStartPage({super.key});

  @override
  State<SessionStartPage> createState() => _SessionStartPageState();
}

class _SessionStartPageState extends State<SessionStartPage> {
  late Future<Widget> _page = _resolvePage();

  Future<Widget> _resolvePage() async {
    final user = await FirebaseAuth.instance.authStateChanges().first;
    if (user == null) return const HomePage();

    final staff = await FirebaseFirestore.instance
        .collection('staff')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));

    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      return const HomePage();
    }
    return staff.exists ? const StaffPage() : const PatientPage();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _page,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de vérifier la session.'),
                  TextButton(
                    onPressed: () => setState(() => _page = _resolvePage()),
                    child: const Text('Réessayer'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await QueuePushService.disconnect();
                      await FirebaseAuth.instance.signOut();
                      if (mounted) setState(() => _page = _resolvePage());
                    },
                    child: const Text('Se déconnecter'),
                  ),
                ],
              ),
            ),
          );
        }

        return snapshot.data ?? const HomePage();
      },
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF168AAD),
        foregroundColor: Colors.white,
        title: const Text(
          'DentalQueue',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.medical_services,
              size: 85,
              color: Color(0xFF168AAD),
            ),
            const SizedBox(height: 20),
            const Text(
              'Bienvenue dans DentalQueue',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'La gestion intelligente de votre '
              'file d’attente au cabinet dentaire.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 45),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                  );
                },
                icon: const Icon(Icons.person),
                label: const Text('Espace Patient'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF168AAD),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const StaffLoginPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.medical_services),
                label: const Text('Espace Personnel'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF184E77),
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
