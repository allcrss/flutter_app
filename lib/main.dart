import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'welcome_screen.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'auth_screen.dart';
import 'home_screen.dart';

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

/// Инициализация пушей: разрешение, подписка на топик news,
/// показ локального уведомления при сообщении на открытой странице.
Future<void> _initPush() async {
  try {
    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    await messaging.subscribeToTopic('news');
    FirebaseMessaging.onMessage.listen((message) {
      _localNotifications.show(
        0,
        message.notification?.title ?? 'Push',
        message.notification?.body ?? '',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'push',
            'Push',
            channelDescription: 'Push-уведомления',
          ),
        ),
      );
    });
  } catch (e) {
    debugPrint('Push init error: $e');
  }
}

/// Конфиг Firebase можно передать через --dart-define,
/// иначе возьмутся значения по умолчанию (вставь свои в консоль Firebase).
const firebaseApiKey = String.fromEnvironment(
  'FIREBASE_API_KEY',
  defaultValue: 'AIzaSyBqJARnQ2N_29kxWVn_ACVOQTvfW7I-Rlo',
);
const firebaseAppId = String.fromEnvironment(
  'FIREBASE_APP_ID',
  defaultValue: '1:1032072001416:web:2e00cc4d1be97f9eaf2c3d',
);
const firebaseProjectId = String.fromEnvironment(
  'FIREBASE_PROJECT_ID',
  defaultValue: 'clge-74387',
);
const firebaseAuthDomain = String.fromEnvironment(
  'FIREBASE_AUTH_DOMAIN',
  defaultValue: 'clge-74387.firebaseapp.com',
);
const firebaseStorageBucket = String.fromEnvironment(
  'FIREBASE_STORAGE_BUCKET',
  defaultValue: 'clge-74387.firebasestorage.app',
);
const firebaseSenderId = String.fromEnvironment(
  'FIREBASE_SENDER_ID',
  defaultValue: '1032072001416',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: firebaseApiKey,
      appId: firebaseAppId,
      messagingSenderId: firebaseSenderId,
      projectId: firebaseProjectId,
      authDomain: firebaseAuthDomain,
      storageBucket: firebaseStorageBucket,
    ),
  );
  await _initPush();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Учебное приложение',
      // зелёно-чёрная тема, как на сайте
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF000000),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0C110D),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

/// Показывает экран авторизации, пока нет пользователя Firebase Auth,
/// и главный экран после входа.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        return user == null ? const AuthScreen() : const WelcomeScreen();
      },
    );
  }
}
