import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_service.dart';

class QueuePushService {
  static bool _started = false;
  static bool _disconnecting = false;
  static String? _fid;

  static bool get _onAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> start() async {
    if (!_onAndroid || _started) return;
    _started = true;
    final messaging = FirebaseMessaging.instance;
    messaging.onRegistered.listen((fid) async {
      if (_disconnecting || FirebaseAuth.instance.currentUser == null) return;
      _fid = fid;
      try {
        await FirebaseFunctions.instance.httpsCallable('registerQueueDevice').call({
          'fid': fid,
        });
      } catch (_) {
        debugPrint('DentalQueue : appareil non enregistré pour les alertes.');
      }
    }, onError: (Object error) {
      debugPrint('DentalQueue : FCM non disponible.');
    });
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      _disconnecting = false;
      if (user == null) return;
      try {
        await NotificationService.init();
        await messaging.register();
      } catch (_) {
        debugPrint('DentalQueue : les notifications ne sont pas disponibles.');
      }
    });
    FirebaseMessaging.onMessage.listen((message) {
      if (FirebaseAuth.instance.currentUser == null || _disconnecting) return;
      final notification = message.notification;
      if (notification == null) return;
      NotificationService.show(
        id: (message.messageId ?? notification.title ?? '').hashCode & 0x7fffffff,
        title: notification.title ?? 'DentalQueue',
        body: notification.body ?? '',
      );
    });
  }

  static Future<void> disconnect() async {
    if (!_onAndroid) return;
    _disconnecting = true;
    final fid = _fid;
    _fid = null;
    if (fid != null && FirebaseAuth.instance.currentUser != null) {
      try {
        await FirebaseFunctions.instance.httpsCallable('unregisterQueueDevice')
            .call({'fid': fid}).timeout(const Duration(seconds: 4));
      } catch (_) {
        debugPrint('DentalQueue : retrait serveur non confirmé.');
      }
    }
    try {
      await FirebaseMessaging.instance.unregister().timeout(const Duration(seconds: 4));
    } catch (_) {
      debugPrint('DentalQueue : désinscription FCM non confirmée.');
    }
  }
}
