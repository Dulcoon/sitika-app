import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart'; // Tambahkan ini
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'firebase_options.dart';
import 'core/services/notification_service.dart';
import 'core/services/auth_service.dart';
import 'core/services/rapat_service.dart';
import 'core/services/alat_service.dart';
import 'core/services/peminjaman_service.dart';
import 'core/services/feedback_service.dart';
import 'core/services/event_service.dart';
import 'screens/login_page.dart';
import 'screens/admin_dashboard.dart';
import 'screens/user_dashboard.dart';

// Background message handler (harus di top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  print('Background message received: ${message.messageId}');

  // 🎯 Handle background reminder processing
  if (message.data['type'] == 'rapat_reminder') {
    // Process reminder in background if needed
    print('📅 Background rapat reminder received');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 🔥 Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase initialized');

    // 🔔 Setup background message handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 🕐 Initialize timezone data
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    print('✅ Timezone initialized');

    // 📅 Initialize date formatting
    await initializeDateFormatting('id', null);
    print('✅ Date formatting initialized');

    // 🎯 Initialize FCM dan Notification Service
    await NotificationService.initializeFCM();
    print('✅ FCM initialized');

    // 📱 Initialize reminder system (client-side)
    await NotificationService.initializeReminderSystem();
    print('✅ Reminder system initialized');

    print('🚀 All services initialized successfully');
  } catch (e) {
    print('❌ Error during initialization: $e');
    // App masih bisa berjalan meski ada error di notification
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        Provider(create: (_) => AlatService()),
        Provider(create: (_) => PeminjamanService()),
        Provider(create: (_) => RapatService()),
        Provider(create: (_) => FeedbackService()),
        Provider(create: (_) => EventService()),
        // NotificationService adalah static class, tidak perlu Provider
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // 🎯 Setup lifecycle listener untuk reminder system
    _setupAppLifecycleListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // 🧹 Cleanup notification service saat app ditutup
    NotificationService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // 🔄 Cek reminder setiap kali app dibuka/resume
    if (state == AppLifecycleState.resumed) {
      print('📱 App resumed - checking reminders');
      _checkRemindersOnAppResume();
    }
  }

  /// 🎯 Setup app lifecycle listeners
  void _setupAppLifecycleListeners() {
    // Check reminders saat app pertama kali dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkRemindersOnAppResume();
    });
  }

  /// 🔍 Cek reminder saat app dibuka/resume
  void _checkRemindersOnAppResume() {
    Future.delayed(const Duration(seconds: 2), () {
      // Delay sebentar untuk memastikan Firebase sudah ready
      NotificationService.checkAndProcessReminders().catchError((e) {
        print('❌ Error checking reminders on app resume: $e');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SiTika',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        // 🎨 Tambahan tema untuk notification
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ),
      ),
      home: Consumer<AuthService>(
        builder: (context, authService, child) {
          if (authService.isLoading) {
            return const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Memuat SiTika...'),
                  ],
                ),
              ),
            );
          }

          final user = authService.currentUser;
          if (user == null) {
            return const LoginPage();
          }

          // 🎯 Setup reminder system setelah user login
          _setupUserSpecificReminders();

          return user.role == 'admin'
              ? const AdminDashboard()
              : const UserDashboard();
        },
      ),
      routes: {
        '/admin': (context) => const AdminDashboard(),
        '/user': (context) => const UserDashboard(),
      },
    );
  }

  /// 🎯 Setup reminder system khusus untuk user yang login
  void _setupUserSpecificReminders() {
    Future.delayed(const Duration(seconds: 1), () {
      // Setup additional reminder features setelah user login
      NotificationService.checkAndProcessReminders().catchError((e) {
        print('❌ Error setting up user-specific reminders: $e');
      });
    });
  }
}
