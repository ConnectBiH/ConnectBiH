import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  static final _auth = FirebaseAuth.instance;
  static final _firestore = FirebaseFirestore.instance;
  static final _messaging = FirebaseMessaging.instance;

  /// Pozovi kad god se user uloguje ili je već ulogovan na startu.
  static Future<void> initAndSaveToken() async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Traži permisije (na Androidu će uglavnom proći odmah)
    await _messaging.requestPermission();

    final token = await _messaging.getToken();
    if (token == null) return;

    // Kreiramo / dopunjujemo dokument users/{uid}
    await _firestore.collection('users').doc(user.uid).set({
      'email': user.email,
      'fcmToken': token,
      'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
