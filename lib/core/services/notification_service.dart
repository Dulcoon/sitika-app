import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'dart:io' show Platform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sitika_app/models/user_model.dart';
import 'package:sitika_app/models/peminjaman_model.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:intl/intl.dart';
import 'dart:convert';
import 'dart:async';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static String? _fcmToken;
  static Timer? _reminderTimer;

  // 🎯 INITIALIZE FCM & NOTIFICATION SYSTEM
  static Future<void> initializeFCM() async {
    try {
      // Request permission
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      print('FCM Permission Status: ${settings.authorizationStatus}');

      // Initialize local notifications
      await _initializeLocalNotifications();

      // Get FCM token
      _fcmToken = await _messaging.getToken();
      print('FCM Token: $_fcmToken');

      // Listen for token refresh
      _messaging.onTokenRefresh.listen((token) {
        print('FCM Token refreshed: $token');
        _fcmToken = token;
      });

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle notification tap when app is terminated
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // Handle notification tap when app is opened from terminated state
      RemoteMessage? initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      // Initialize reminder system
      await initializeReminderSystem();

      print('✅ FCM & Notification system initialized successfully');
    } catch (e) {
      print('❌ Error initializing FCM: $e');
    }
  }

  // Initialize local notifications
  static Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channels for Android
    await _createNotificationChannels();
  }

  // Create notification channels
  static Future<void> _createNotificationChannels() async {
    const AndroidNotificationChannel highImportanceChannel =
        AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'This channel is used for important notifications.',
      importance: Importance.high,
      playSound: true,
    );

    const AndroidNotificationChannel rapatReminderChannel =
        AndroidNotificationChannel(
      'rapat_reminder_channel',
      'Pengingat Rapat',
      description: 'Notifikasi pengingat untuk rapat yang akan datang',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      enableLights: true,
    );

    // 🆕 Channel untuk pengingat pengembalian alat
    const AndroidNotificationChannel pengembalianReminderChannel =
        AndroidNotificationChannel(
      'pengembalian_reminder_channel',
      'Pengingat Pengembalian',
      description: 'Notifikasi pengingat untuk pengembalian alat',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      enableLights: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(highImportanceChannel);

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(rapatReminderChannel);

    // 🆕 Create pengembalian channel
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(pengembalianReminderChannel);
  }

  // 🔔 MESSAGE HANDLERS
  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    print('Foreground message received: ${message.messageId}');
    await _showLocalNotification(message);
  }

  static Future<void> _handleNotificationTap(RemoteMessage message) async {
    print('Notification tapped: ${message.messageId}');
    if (message.data.containsKey('type')) {
      String type = message.data['type'];
      print('Notification type: $type');
      // TODO: Implement navigation logic based on type
    }
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    RemoteNotification? notification = message.notification;

    if (notification != null) {
      await _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            channelDescription:
                'This channel is used for important notifications.',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(
              notification.body ?? '',
              contentTitle: notification.title,
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data.toString(),
      );
    }
  }

  static void _onNotificationTapped(NotificationResponse notificationResponse) {
    print('Local notification tapped: ${notificationResponse.payload}');
    // TODO: Handle notification tap
  }

  // 📱 FCM TOKEN MANAGEMENT
  static String? get fcmToken => _fcmToken;

  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
      print('Subscribed to topic: $topic');
    } catch (e) {
      print('Error subscribing to topic $topic: $e');
    }
  }

  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
      print('Unsubscribed from topic: $topic');
    } catch (e) {
      print('Error unsubscribing from topic $topic: $e');
    }
  }

  static Future<AppUser?> updateUserFCMToken() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;

      final token = await _messaging.getToken();
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists) return null;

      final updatedUser = AppUser.fromMap({
        ...userDoc.data() as Map<String, dynamic>,
        'fcmToken': token ?? userDoc['fcmToken'] ?? '',
      });

      await userDoc.reference.update(updatedUser.toMap());
      return updatedUser;
    } catch (e) {
      print("Error memperbarui token FCM user: $e");
      return null;
    }
  }

  // 📅 RAPAT REMINDER SYSTEM (MAIN FUNCTIONS)

  /// 🎯 Jadwalkan pengingat rapat (Client-Side) - MAIN FUNCTION
  static Future<void> scheduleRapatReminderClientSide({
    required String rapatId,
    required String judulRapat,
    required DateTime tanggalRapat,
    required String lokasi,
    String? linkOnline,
  }) async {
    try {
      print('📅 Menjadwalkan pengingat rapat: $judulRapat');
      print('🆔 Rapat ID: $rapatId');

      // 🛡️ Validasi rapatId yang lebih robust
      if (rapatId == null ||
          rapatId.isEmpty ||
          rapatId == 'new' ||
          rapatId == 'temp') {
        throw Exception(
            'Invalid rapatId: $rapatId - Cannot be null, empty, "new", or "temp"');
      }

      // 1. Schedule local notification untuk user saat ini
      await _scheduleLocalReminderForCurrentUser(
        rapatId: rapatId,
        judulRapat: judulRapat,
        tanggalRapat: tanggalRapat,
        lokasi: lokasi,
        linkOnline: linkOnline,
      );

      // 2. Simpan data ke Firestore untuk sharing ke user lain
      await _saveRapatReminderToFirestore(
        rapatId: rapatId,
        judulRapat: judulRapat,
        tanggalRapat: tanggalRapat,
        lokasi: lokasi,
        linkOnline: linkOnline,
      );

      // 3. Trigger immediate check jika waktunya dekat
      final waktuPengingat = tanggalRapat.subtract(const Duration(hours: 2));
      final selisihMenit = waktuPengingat.difference(DateTime.now()).inMinutes;

      if (selisihMenit <= 10 && selisihMenit > 0) {
        await _sendImmediateReminderNotification(
            rapatId, judulRapat, tanggalRapat, lokasi, linkOnline);
      }

      print('✅ Pengingat rapat berhasil dijadwalkan');
    } catch (e) {
      print('❌ Error scheduling rapat reminder: $e');
      rethrow;
    }
  }

  /// 🔍 Cek dan proses pengingat - MAIN CHECKER FUNCTION
  static Future<void> checkAndProcessReminders() async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      if (currentUserId == null) {
        print('❌ User belum login, skip reminder check');
        return;
      }

      final now = DateTime.now();
      final windowStart = now.subtract(const Duration(minutes: 10));
      final windowEnd = now.add(const Duration(minutes: 10));

      print('🔍 Checking reminders...');
      print('👤 Current user: $currentUserId');
      print(
          '🕐 Time window: ${DateFormat('HH:mm').format(windowStart)} - ${DateFormat('HH:mm').format(windowEnd)}');

      // Query sederhana untuk menghindari composite index
      QuerySnapshot snapshot;
      try {
        snapshot = await FirebaseFirestore.instance
            .collection('rapat_reminders')
            .where('status', isEqualTo: 'scheduled')
            .get();
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          print('❌ Permission denied. Please update Firestore rules.');
          return;
        } else if (e.code == 'not-found') {
          print('📝 Collection rapat_reminders belum ada');
          return;
        }
        print('❌ Firebase error: ${e.code} - ${e.message}');
        return;
      }

      if (snapshot.docs.isEmpty) {
        print('📭 Tidak ada reminder di collection');
        return;
      }

      print('📋 Total documents in collection: ${snapshot.docs.length}');

      // Filter di client-side untuk menghindari composite index
      final validReminders = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;

        // Filter isActive
        if (data['isActive'] != true) return false;

        // Filter waktu
        final waktuPengingat = (data['waktuPengingat'] as Timestamp?)?.toDate();
        if (waktuPengingat == null) return false;

        return waktuPengingat.isAfter(windowStart) &&
            waktuPengingat.isBefore(windowEnd);
      }).toList();

      if (validReminders.isEmpty) {
        print('📭 Tidak ada reminder yang perlu diproses saat ini');
        return;
      }

      print('📊 Ditemukan ${validReminders.length} reminder untuk diproses');

      for (final doc in validReminders) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final judulRapat = data['judulRapat'] ?? 'Unknown';
          final notifiedUsers = List<String>.from(data['notifiedUsers'] ?? []);

          // Skip jika user ini sudah dapat notifikasi
          if (notifiedUsers.contains(currentUserId)) {
            print('✅ User sudah mendapat notifikasi untuk: $judulRapat');
            continue;
          }

          // Kirim notifikasi ke user ini
          await _showReminderNotification(data);
          print('📤 Notifikasi dikirim untuk: $judulRapat');

          // Update bahwa user ini sudah dinotifikasi
          notifiedUsers.add(currentUserId);

          try {
            await doc.reference.update({
              'notifiedUsers': notifiedUsers,
              'totalNotified': notifiedUsers.length,
              'lastUpdated': Timestamp.now(),
            });
            print('✅ Status notifikasi berhasil diupdate');
          } catch (updateError) {
            print(
                '⚠️ Gagal update status, tapi notifikasi sudah terkirim: $updateError');
          }
        } catch (e) {
          print('❌ Error memproses reminder individual: $e');
          continue;
        }
      }

      print('✅ Selesai memproses ${validReminders.length} reminder');
    } catch (e) {
      print('❌ Error dalam checkAndProcessReminders: $e');
    }
  }

  /// ❌ Batalkan pengingat rapat - CANCEL FUNCTION
  static Future<void> cancelRapatReminder(String rapatId) async {
    try {
      // Cancel local notification
      await _localNotifications.cancel(rapatId.hashCode);

      // Update status di Firestore
      await FirebaseFirestore.instance
          .collection('rapat_reminders')
          .doc(rapatId)
          .update({'status': 'cancelled', 'isActive': false});

      print('❌ Pengingat rapat dibatalkan untuk ID: $rapatId');
    } catch (e) {
      print('❌ Error canceling reminder: $e');
    }
  }

  // 🔧 PENGEMBALIAN ALAT REMINDER SYSTEM (NEW FUNCTIONS)

  /// 🎯 Jadwalkan pengingat pengembalian alat - MAIN FUNCTION
  static Future<void> schedulePengingatPengembalianAlat({
    required String peminjamanId,
    required String userId,
    required String userName,
    required String alatName,
    required DateTime tanggalKembali,
    required int jumlah,
  }) async {
    try {
      print('🔔 Menjadwalkan pengingat pengembalian: $alatName');
      print('🆔 Peminjaman ID: $peminjamanId');
      print(
          '📅 Tanggal kembali: ${DateFormat('dd/MM/yyyy').format(tanggalKembali)}');

      // Validasi parameter
      if (peminjamanId.isEmpty) {
        throw Exception('Invalid peminjamanId: $peminjamanId');
      }

      if (tanggalKembali.isBefore(DateTime.now())) {
        print('⚠️ Tanggal kembali sudah terlewat untuk: $alatName');
        return;
      }

      // 1. Schedule local notification untuk hari pengembalian (pagi hari jam 08:00)
      final tanggalPengingat = DateTime(
        tanggalKembali.year,
        tanggalKembali.month,
        tanggalKembali.day,
        8, // Jam 8 pagi
        0, // Menit 0
      );

      await _scheduleLocalPengembalianReminder(
        peminjamanId: peminjamanId,
        alatName: alatName,
        tanggalKembali: tanggalKembali,
        tanggalPengingat: tanggalPengingat,
        jumlah: jumlah,
      );

      // 2. Simpan data ke Firestore untuk tracking
      await _savePengembalianReminderToFirestore(
        peminjamanId: peminjamanId,
        userId: userId,
        userName: userName,
        alatName: alatName,
        tanggalKembali: tanggalKembali,
        tanggalPengingat: tanggalPengingat,
        jumlah: jumlah,
      );

      // 3. Jika tanggal kembali adalah hari ini, kirim notifikasi langsung
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final returnDay = DateTime(
          tanggalKembali.year, tanggalKembali.month, tanggalKembali.day);

      if (returnDay.isAtSameMomentAs(today) || returnDay.isBefore(today)) {
        await _sendImmediatePengembalianNotification(
          peminjamanId: peminjamanId,
          alatName: alatName,
          tanggalKembali: tanggalKembali,
          jumlah: jumlah,
        );
      }

      print('✅ Pengingat pengembalian berhasil dijadwalkan');
    } catch (e) {
      print('❌ Error scheduling pengembalian reminder: $e');
      rethrow;
    }
  }

  /// 🔍 Cek dan proses pengingat pengembalian - CHECKER FUNCTION
  static Future<void> checkAndProcessPengembalianReminders() async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      if (currentUserId == null) {
        print('❌ User belum login, skip pengembalian reminder check');
        return;
      }

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final tomorrow = today.add(const Duration(days: 1));

      print('🔍 Checking pengembalian reminders...');
      print('👤 Current user: $currentUserId');
      print('📅 Today: ${DateFormat('dd/MM/yyyy').format(today)}');

      QuerySnapshot snapshot;
      try {
        snapshot = await FirebaseFirestore.instance
            .collection('pengembalian_reminders')
            .where('userId', isEqualTo: currentUserId)
            .where('status', isEqualTo: 'scheduled')
            .get();
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          print('❌ Permission denied for pengembalian_reminders.');
          return;
        } else if (e.code == 'not-found') {
          print('📝 Collection pengembalian_reminders belum ada');
          return;
        }
        print('❌ Firebase error: ${e.code} - ${e.message}');
        return;
      }

      if (snapshot.docs.isEmpty) {
        print('📭 Tidak ada pengembalian reminder untuk user ini');
        return;
      }

      print('📋 Total pengembalian reminders: ${snapshot.docs.length}');

      for (final doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final tanggalKembali =
              (data['tanggalKembali'] as Timestamp?)?.toDate();

          if (tanggalKembali == null) continue;

          final returnDay = DateTime(
              tanggalKembali.year, tanggalKembali.month, tanggalKembali.day);

          // Kirim notifikasi jika hari ini adalah hari pengembalian atau sudah lewat
          if (returnDay.isAtSameMomentAs(today) || returnDay.isBefore(today)) {
            final alatName = data['alatName'] ?? 'Alat';
            final jumlah = data['jumlah'] ?? 1;
            final peminjamanId = data['peminjamanId'] ?? '';

            await _showPengembalianReminderNotification(data);
            print('📤 Notifikasi pengembalian dikirim untuk: $alatName');

            // Jika sudah lewat tanggal, update status menjadi overdue
            if (returnDay.isBefore(today)) {
              await doc.reference.update({
                'status': 'overdue',
                'lastNotified': Timestamp.now(),
              });
            } else {
              await doc.reference.update({
                'lastNotified': Timestamp.now(),
              });
            }
          }
        } catch (e) {
          print('❌ Error memproses pengembalian reminder individual: $e');
          continue;
        }
      }
    } catch (e) {
      print('❌ Error dalam checkAndProcessPengembalianReminders: $e');
    }
  }

  /// ❌ Batalkan pengingat pengembalian - CANCEL FUNCTION
  static Future<void> cancelPengembalianReminder(String peminjamanId) async {
    try {
      // Cancel local notification
      await _localNotifications.cancel(peminjamanId.hashCode);

      // Update status di Firestore
      await FirebaseFirestore.instance
          .collection('pengembalian_reminders')
          .doc(peminjamanId)
          .update({'status': 'cancelled', 'isActive': false});

      print('❌ Pengingat pengembalian dibatalkan untuk ID: $peminjamanId');
    } catch (e) {
      print('❌ Error canceling pengembalian reminder: $e');
    }
  }

  /// ✅ Tandai pengingat pengembalian sebagai selesai - COMPLETE FUNCTION
  static Future<void> completePengembalianReminder(String peminjamanId) async {
    try {
      // Cancel local notification
      await _localNotifications.cancel(peminjamanId.hashCode);

      // Update status di Firestore
      await FirebaseFirestore.instance
          .collection('pengembalian_reminders')
          .doc(peminjamanId)
          .update({
        'status': 'completed',
        'completedAt': Timestamp.now(),
        'isActive': false
      });

      print('✅ Pengingat pengembalian selesai untuk ID: $peminjamanId');
    } catch (e) {
      print('❌ Error completing pengembalian reminder: $e');
    }
  }

  // 🛠️ HELPER FUNCTIONS (PRIVATE)

  /// 📱 Schedule local notification untuk user saat ini
  static Future<void> _scheduleLocalReminderForCurrentUser({
    required String rapatId,
    required String judulRapat,
    required DateTime tanggalRapat,
    required String lokasi,
    String? linkOnline,
  }) async {
    final waktuPengingat = tanggalRapat.subtract(const Duration(hours: 2));

    if (waktuPengingat.isBefore(DateTime.now())) {
      print("⏰ Waktu pengingat sudah terlewat untuk rapat: $judulRapat");
      return;
    }

    try {
      final tz.Location local = tz.getLocation('Asia/Jakarta');
      final scheduledDate = tz.TZDateTime.from(waktuPengingat, local);

      await _localNotifications.zonedSchedule(
        rapatId.hashCode,
        '📅 Pengingat Rapat',
        'Rapat "$judulRapat" akan dimulai dalam 2 jam',
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'rapat_reminder_channel',
            'Pengingat Rapat',
            channelDescription: 'Notifikasi pengingat rapat',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(
              'Rapat: $judulRapat\n'
              'Waktu: ${DateFormat('dd MMM yyyy, HH:mm').format(tanggalRapat)}\n'
              'Lokasi: $lokasi\n'
              '${linkOnline != null && linkOnline.isNotEmpty ? 'Link: $linkOnline\n' : ''}'
              'Jangan sampai terlambat! 📝',
              contentTitle: '📅 Pengingat Rapat',
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'rapat_reminder',
          'rapatId': rapatId,
          'judulRapat': judulRapat,
          'tanggalRapat': tanggalRapat.toIso8601String(),
        }),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      print(
          '📱 Local reminder dijadwalkan untuk: ${DateFormat('dd/MM/yyyy HH:mm').format(waktuPengingat)}');
    } catch (e) {
      print('❌ Error scheduling local reminder: $e');
    }
  }

  /// 💾 Simpan data pengingat ke Firestore
  static Future<void> _saveRapatReminderToFirestore({
    required String rapatId,
    required String judulRapat,
    required DateTime tanggalRapat,
    required String lokasi,
    String? linkOnline,
  }) async {
    try {
      print('💾 Saving reminder to Firestore...');
      print('🆔 RapatId: $rapatId');

      final waktuPengingat = tanggalRapat.subtract(const Duration(hours: 2));
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      final reminderData = {
        'rapatId': rapatId,
        'judulRapat': judulRapat,
        'tanggalRapat': Timestamp.fromDate(tanggalRapat),
        'waktuPengingat': Timestamp.fromDate(waktuPengingat),
        'lokasi': lokasi,
        'linkOnline': linkOnline ?? '',
        'status': 'scheduled',
        'createdAt': Timestamp.now(),
        'createdBy': currentUserId ?? '',
        'notifiedUsers': <String>[],
        'totalNotified': 0,
        'isActive': true,
      };

      final docRef =
          FirebaseFirestore.instance.collection('rapat_reminders').doc(rapatId);

      await docRef.set(reminderData, SetOptions(merge: true));

      // Verify document was created
      final createdDoc = await docRef.get();
      if (createdDoc.exists) {
        print('✅ Document verified - exists in Firestore!');
      } else {
        throw Exception('Document not found after creation!');
      }
    } catch (e) {
      print('❌ Error saving reminder data: $e');
      rethrow;
    }
  }

  /// 📤 Tampilkan notifikasi pengingat
  static Future<void> _showReminderNotification(
      Map<String, dynamic> reminderData) async {
    try {
      final judulRapat = reminderData['judulRapat'] ?? 'Rapat';
      final lokasi = reminderData['lokasi'] ?? 'TBD';
      final linkOnline = reminderData['linkOnline'] as String? ?? '';
      final tanggalRapat =
          (reminderData['tanggalRapat'] as Timestamp?)?.toDate() ??
              DateTime.now();

      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      await _localNotifications.show(
        notificationId,
        '📅 Pengingat Rapat',
        'Rapat "$judulRapat" akan dimulai dalam 2 jam',
        NotificationDetails(
          android: AndroidNotificationDetails(
            'rapat_reminder_channel',
            'Pengingat Rapat',
            channelDescription: 'Notifikasi pengingat rapat',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(
              'Rapat: $judulRapat\n'
              'Waktu: ${DateFormat('dd MMMM yyyy, HH:mm', 'id').format(tanggalRapat)}\n'
              'Lokasi: $lokasi\n'
              '${linkOnline.isNotEmpty ? 'Link: $linkOnline\n' : ''}'
              'Jangan sampai terlambat! 📝',
              contentTitle: '📅 Pengingat Rapat',
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            categoryIdentifier: 'rapat_reminder',
          ),
        ),
        payload: jsonEncode({
          'type': 'rapat_reminder',
          'rapatId': reminderData['rapatId'],
          'judulRapat': judulRapat,
          'tanggalRapat': tanggalRapat.toIso8601String(),
          'lokasi': lokasi,
          'linkOnline': linkOnline,
        }),
      );

      print('📤 Notifikasi berhasil ditampilkan untuk: $judulRapat');
    } catch (e) {
      print('❌ Error menampilkan notifikasi: $e');
    }
  }

  /// ⚡ Kirim notifikasi langsung untuk waktu dekat
  static Future<void> _sendImmediateReminderNotification(
      String rapatId,
      String judulRapat,
      DateTime tanggalRapat,
      String lokasi,
      String? linkOnline) async {
    try {
      await _showReminderNotification({
        'rapatId': rapatId,
        'judulRapat': judulRapat,
        'tanggalRapat': Timestamp.fromDate(tanggalRapat),
        'lokasi': lokasi,
        'linkOnline': linkOnline,
      });
    } catch (e) {
      print('❌ Error sending immediate reminder: $e');
    }
  }

  // 🔧 PENGEMBALIAN HELPER FUNCTIONS (PRIVATE)

  /// 📱 Schedule local notification untuk pengembalian alat
  static Future<void> _scheduleLocalPengembalianReminder({
    required String peminjamanId,
    required String alatName,
    required DateTime tanggalKembali,
    required DateTime tanggalPengingat,
    required int jumlah,
  }) async {
    if (tanggalPengingat.isBefore(DateTime.now())) {
      print("⏰ Waktu pengingat pengembalian sudah terlewat untuk: $alatName");
      return;
    }

    try {
      final tz.Location local = tz.getLocation('Asia/Jakarta');
      final scheduledDate = tz.TZDateTime.from(tanggalPengingat, local);

      await _localNotifications.zonedSchedule(
        peminjamanId.hashCode,
        '🔔 Pengingat Pengembalian',
        'Hari ini Anda harus mengembalikan "$alatName"',
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'pengembalian_reminder_channel',
            'Pengingat Pengembalian',
            channelDescription: 'Notifikasi pengingat pengembalian alat',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(
              'Alat: $alatName\n'
              'Jumlah: $jumlah unit\n'
              'Batas waktu: ${DateFormat('dd MMMM yyyy', 'id').format(tanggalKembali)}\n'
              'Segera kembalikan alat ke admin! ⏰',
              contentTitle: '🔔 Pengingat Pengembalian',
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode({
          'type': 'pengembalian_reminder',
          'peminjamanId': peminjamanId,
          'alatName': alatName,
          'tanggalKembali': tanggalKembali.toIso8601String(),
          'jumlah': jumlah,
        }),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      print(
          '📱 Local pengembalian reminder dijadwalkan untuk: ${DateFormat('dd/MM/yyyy HH:mm').format(tanggalPengingat)}');
    } catch (e) {
      print('❌ Error scheduling local pengembalian reminder: $e');
    }
  }

  /// 💾 Simpan data pengingat pengembalian ke Firestore
  static Future<void> _savePengembalianReminderToFirestore({
    required String peminjamanId,
    required String userId,
    required String userName,
    required String alatName,
    required DateTime tanggalKembali,
    required DateTime tanggalPengingat,
    required int jumlah,
  }) async {
    try {
      print('💾 Saving pengembalian reminder to Firestore...');
      print('🆔 PeminjamanId: $peminjamanId');

      final reminderData = {
        'peminjamanId': peminjamanId,
        'userId': userId,
        'userName': userName,
        'alatName': alatName,
        'jumlah': jumlah,
        'tanggalKembali': Timestamp.fromDate(tanggalKembali),
        'tanggalPengingat': Timestamp.fromDate(tanggalPengingat),
        'status': 'scheduled',
        'createdAt': Timestamp.now(),
        'isActive': true,
        'lastNotified': null,
      };

      final docRef = FirebaseFirestore.instance
          .collection('pengembalian_reminders')
          .doc(peminjamanId);

      await docRef.set(reminderData, SetOptions(merge: true));

      print('✅ Pengembalian reminder saved to Firestore!');
    } catch (e) {
      print('❌ Error saving pengembalian reminder data: $e');
      rethrow;
    }
  }

  /// 📤 Tampilkan notifikasi pengingat pengembalian
  static Future<void> _showPengembalianReminderNotification(
      Map<String, dynamic> reminderData) async {
    try {
      final alatName = reminderData['alatName'] ?? 'Alat';
      final jumlah = reminderData['jumlah'] ?? 1;
      final tanggalKembali =
          (reminderData['tanggalKembali'] as Timestamp?)?.toDate() ??
              DateTime.now();

      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      // Tentukan urgency berdasarkan tanggal
      final now = DateTime.now();
      final returnDay = DateTime(
          tanggalKembali.year, tanggalKembali.month, tanggalKembali.day);
      final today = DateTime(now.year, now.month, now.day);

      final isOverdue = returnDay.isBefore(today);
      final isToday = returnDay.isAtSameMomentAs(today);

      String title;
      String body;
      if (isOverdue) {
        title = '⚠️ TERLAMBAT - Pengembalian Alat';
        body = 'Anda sudah terlambat mengembalikan "$alatName"!';
      } else if (isToday) {
        title = '🔔 Pengingat Pengembalian';
        body = 'Hari ini Anda harus mengembalikan "$alatName"';
      } else {
        title = '🔔 Pengingat Pengembalian';
        body = 'Mengingatkan pengembalian "$alatName"';
      }

      await _localNotifications.show(
        notificationId,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'pengembalian_reminder_channel',
            'Pengingat Pengembalian',
            channelDescription: 'Notifikasi pengingat pengembalian alat',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            styleInformation: BigTextStyleInformation(
              'Alat: $alatName\n'
              'Jumlah: $jumlah unit\n'
              'Batas waktu: ${DateFormat('dd MMMM yyyy', 'id').format(tanggalKembali)}\n'
              '${isOverdue ? 'SEGERA hubungi admin untuk mengembalikan!' : 'Segera kembalikan alat ke admin!'} ⏰',
              contentTitle: title,
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            categoryIdentifier: 'pengembalian_reminder',
          ),
        ),
        payload: jsonEncode({
          'type': 'pengembalian_reminder',
          'peminjamanId': reminderData['peminjamanId'],
          'alatName': alatName,
          'tanggalKembali': tanggalKembali.toIso8601String(),
          'jumlah': jumlah,
          'isOverdue': isOverdue,
        }),
      );

      print('📤 Notifikasi pengembalian berhasil ditampilkan untuk: $alatName');
    } catch (e) {
      print('❌ Error menampilkan notifikasi pengembalian: $e');
    }
  }

  /// ⚡ Kirim notifikasi pengembalian langsung
  static Future<void> _sendImmediatePengembalianNotification({
    required String peminjamanId,
    required String alatName,
    required DateTime tanggalKembali,
    required int jumlah,
  }) async {
    try {
      await _showPengembalianReminderNotification({
        'peminjamanId': peminjamanId,
        'alatName': alatName,
        'tanggalKembali': Timestamp.fromDate(tanggalKembali),
        'jumlah': jumlah,
      });
    } catch (e) {
      print('❌ Error sending immediate pengembalian reminder: $e');
    }
  }

  // 🔧 SYSTEM FUNCTIONS

  /// 🎯 Initialize reminder system
  static Future<void> initializeReminderSystem() async {
    try {
      // Subscribe ke topic untuk notifikasi global
      await _messaging.subscribeToTopic('rapat_reminders');
      await _messaging.subscribeToTopic('pengembalian_reminders');
      print('✅ Subscribed to reminder topics');

      // Setup periodic check setiap 5 menit
      _setupReminderTimer();
      print('✅ Timer reminder setup complete');

      // Check pending reminders saat app dibuka (dengan delay)
      Future.delayed(const Duration(seconds: 3), () {
        checkAndProcessReminders().catchError((e) {
          print('❌ Error pada initial reminder check: $e');
        });

        // 🆕 Check pengembalian reminders
        checkAndProcessPengembalianReminders().catchError((e) {
          print('❌ Error pada initial pengembalian reminder check: $e');
        });
      });

      print('✅ Reminder system berhasil diinisialisasi');
    } catch (e) {
      print('❌ Error initializing reminder system: $e');
    }
  }

  /// ⏰ Setup periodic timer untuk check reminder
  static void _setupReminderTimer() {
    _reminderTimer?.cancel(); // Cancel existing timer

    _reminderTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      checkAndProcessReminders().catchError((e) {
        print('❌ Error dalam periodic reminder check: $e');
      });

      // 🆕 Check pengembalian reminders setiap 5 menit juga
      checkAndProcessPengembalianReminders().catchError((e) {
        print('❌ Error dalam periodic pengembalian reminder check: $e');
      });
    });
  }

  /// 🔄 Cleanup timer saat app ditutup
  static void dispose() {
    _reminderTimer?.cancel();
  }

  // 📦 LEGACY FUNCTIONS (UNTUK COMPATIBILITY)

  /// ✅ Fungsi lama untuk pengingat peminjaman (existing)
  static Future<void> schedulePengingatPengembalian({
    required String peminjamanId,
    required String userId,
    required String alatName,
    required DateTime tanggalKembali,
  }) async {
    print(
        '⚠️ Using legacy function. Please use schedulePengingatPengembalianAlat instead.');

    // Fallback untuk compatibility - get user data
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        print("User tidak ditemukan");
        return;
      }

      final userName = userDoc.data()?['name'] ?? 'Unknown User';

      // Call new function
      await schedulePengingatPengembalianAlat(
        peminjamanId: peminjamanId,
        userId: userId,
        userName: userName,
        alatName: alatName,
        tanggalKembali: tanggalKembali,
        jumlah: 1, // Default jumlah
      );
    } catch (e) {
      print("Error dalam legacy schedulePengingatPengembalian: $e");
    }
  }

  /// 🔍 Check dan kirim pengingat peminjaman (existing - deprecated)
  static Future<void> checkAndSendPengingat() async {
    print(
        '⚠️ Using deprecated function. Pengingat now handled by checkAndProcessPengembalianReminders.');

    // Fallback for compatibility
    await checkAndProcessPengembalianReminders();
  }
}
