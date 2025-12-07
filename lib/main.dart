import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // ZA ZAKLJUČAVANJE ORIJENTACIJE
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

// NOVO: FCM + lokalne notifikacije
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_options.dart';
import 'screens/nav_wrapper.dart';
import 'screens/pocetni_ekran.dart';
import 'screens/chat_thread_ekran.dart';
import 'notification_service.dart'; // NOVO

// Background handler za FCM (mora biti top-level ili static)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ako treba, ovdje možeš inicijalizirati Firebase za background
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

// Globalni instance-i za lokalne notifikacije
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ZAKLJUČAJ ORIJENTACIJU NA PORTRET
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    // ako želiš dozvoliti i okrenuti portret, odkomentiraj:
    // DeviceOrientation.portraitDown,
  ]);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Registruj background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Inicijalizacija lokalnih notifikacija
  const AndroidInitializationSettings androidInitSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidInitSettings,
  );

  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) async {
      final payload = response.payload;
      if (payload == null || payload.isEmpty) return;

      // payload format: chatId|otherUserId|otherUserName
      final parts = payload.split('|');
      if (parts.length != 3) return;

      final chatId = parts[0];
      final otherUserId = parts[1];
      final otherUserName = parts[2];

      // Navigacija će se rješavati kroz navigatorKey unutar aplikacije,
      // ovdje je samo hook – pravi navigation radimo u MojTerminApp.
    },
  );

  // Postavke kanala za Android (zvuk, važnost)
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'chat_messages_channel', // id
    'Chat poruke', // ime kanala
    description: 'Notifikacije za nove chat poruke',
    importance: Importance.high,
    playSound: true,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(channel);

  runApp(const MojTerminApp());
}

// Globalni navigatorKey da možemo navigirati iz notifikacije
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MojTerminApp extends StatefulWidget {
  const MojTerminApp({super.key});

  @override
  State<MojTerminApp> createState() => _MojTerminAppState();
}

class _MojTerminAppState extends State<MojTerminApp> {
  @override
  void initState() {
    super.initState();
    _initFirebaseMessaging();
    // ako je user već logovan na startu, snimi/refreshaj FCM token
    NotificationService.initAndSaveToken();
  }

  Future<void> _initFirebaseMessaging() async {
    final messaging = FirebaseMessaging.instance;

    // Traži permission (posebno bitno na iOS)
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // Dobij FCM token i po želji snimi u Firestore (ovdje sada prepustimo servisu)
    final token = await messaging.getToken();
    // debugPrint('FCM token (main init): $token');

    // Foreground poruke – prikaži lokalnu notifikaciju
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      final android = message.notification?.android;

      if (notification != null && android != null) {
        final title = notification.title ?? 'Nova poruka';
        final body = notification.body ?? '';

        // Podaci za navigaciju (iz data payloada)
        final chatId = message.data['chatId'] ?? '';
        final otherUserId = message.data['otherUserId'] ?? '';
        final otherUserName = message.data['otherUserName'] ?? '';

        final payload = '$chatId|$otherUserId|$otherUserName';

        final androidDetails = const AndroidNotificationDetails(
          'chat_messages_channel',
          'Chat poruke',
          channelDescription: 'Notifikacije za nove chat poruke',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        );

        final notificationDetails = NotificationDetails(
          android: androidDetails,
        );

        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          title,
          body,
          notificationDetails,
          payload: payload,
        );
      }
    });

    // Kad user tapne notifikaciju dok je app u backgroundu
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationNavigation(message);
    });

    // Ako je app otvoren iz TOTALNO ugašenog stanja preko notifikacije
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationNavigation(initialMessage);
    }
  }

  void _handleNotificationNavigation(RemoteMessage message) {
    final chatId = message.data['chatId'];
    final otherUserId = message.data['otherUserId'];
    final otherUserName = message.data['otherUserName'];

    if (chatId == null || otherUserId == null || otherUserName == null) {
      return;
    }

    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => ChatThreadEkran(
          chatId: chatId,
          otherUserId: otherUserId,
          otherUserName: otherUserName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Connect BiH',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      // Slušaj authStateChanges umjesto jednokratnog currentUser
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // dok provjerava auth state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final user = snapshot.data;
          // ako nije logovan -> PocetniEkran
          if (user == null) {
            return const PocetniEkran();
          }
          // ako jeste -> direktno na NavWrapper (Nastavi tab)
          return const NavWrapper(initialIndex: 1);
        },
      ),
    );
  }
}
