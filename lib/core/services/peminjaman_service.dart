import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:sitika_app/models/peminjaman_model.dart';
import 'package:sitika_app/core/services/notification_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class PeminjamanService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 📊 STREAM DATA METHODS

  /// Stream real-time untuk admin - semua peminjaman
  Stream<List<Peminjaman>> streamAllPeminjaman() {
    return _firestore
        .collection('peminjaman')
        .orderBy('tanggalPeminjaman', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Peminjaman.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  /// Stream real-time untuk user - peminjaman berdasarkan userId
  Stream<List<Peminjaman>> streamPeminjamanByUser(String userId) {
    return _firestore
        .collection('peminjaman')
        .where('userId', isEqualTo: userId)
        .orderBy('tanggalPeminjaman', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Peminjaman.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  // 📋 FETCH DATA METHODS (ONCE)

  /// Ambil data peminjaman berdasarkan userId (once)
  Future<List<Peminjaman>> getPeminjamanByUser(String userId) async {
    final snapshot = await _firestore
        .collection('peminjaman')
        .where('userId', isEqualTo: userId)
        .orderBy('tanggalPeminjaman', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => Peminjaman.fromMap(doc.data(), doc.id))
        .toList();
  }

  /// Ambil semua peminjaman (once)
  Future<List<Peminjaman>> getAllPeminjaman() async {
    final snapshot = await _firestore
        .collection('peminjaman')
        .orderBy('tanggalPeminjaman', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => Peminjaman.fromMap(doc.data(), doc.id))
        .toList();
  }

  /// Ambil peminjaman berdasarkan ID
  Future<Peminjaman?> getPeminjamanById(String peminjamanId) async {
    try {
      final doc =
          await _firestore.collection('peminjaman').doc(peminjamanId).get();
      if (!doc.exists) {
        print('❌ Peminjaman with ID $peminjamanId not found');
        return null;
      }
      return Peminjaman.fromMap(doc.data()!, doc.id);
    } catch (e) {
      print('❌ Error getting peminjaman by ID: $e');
      return null;
    }
  }

  // 🎯 USER ACTIONS

  /// USER: Ajukan peminjaman alat
  Future<String> pinjamAlat(Peminjaman peminjaman) async {
    try {
      print('📝 Mengajukan peminjaman: ${peminjaman.alatName}');

      // Generate document reference dengan auto ID
      final peminjamanRef = _firestore.collection('peminjaman').doc();

      // Set ID pada peminjaman object
      final peminjamanWithId = peminjaman.copyWith(id: peminjamanRef.id);

      // Simpan data peminjaman ke Firestore
      await peminjamanRef.set(peminjamanWithId.toMap());

      // 🔔 TIDAK schedule pengingat di sini (hanya saat disetujui admin)
      // Pengingat dijadwalkan saat admin menyetujui peminjaman

      notifyListeners();
      print('✅ Peminjaman berhasil diajukan dengan ID: ${peminjamanRef.id}');
      return peminjamanRef.id;
    } catch (e) {
      print('❌ Error creating peminjaman: $e');
      rethrow;
    }
  }

  /// USER: Batalkan peminjaman (hanya bisa jika status masih 'menunggu')
  Future<void> cancelPeminjaman(String peminjamanId) async {
    try {
      final peminjamanDoc =
          await _firestore.collection('peminjaman').doc(peminjamanId).get();

      if (!peminjamanDoc.exists) {
        throw Exception('Peminjaman tidak ditemukan');
      }

      final peminjaman =
          Peminjaman.fromMap(peminjamanDoc.data()!, peminjamanId);

      if (peminjaman.status != 'menunggu') {
        throw Exception(
            'Peminjaman tidak dapat dibatalkan karena sudah diproses');
      }

      // Update status ke dibatalkan
      await _firestore.collection('peminjaman').doc(peminjamanId).update({
        'status': 'dibatalkan',
        'tanggalDibatalkan': Timestamp.now(),
      });

      // Cancel reminder jika ada (safety measure)
      try {
        await NotificationService.cancelPengembalianReminder(peminjamanId);
      } catch (e) {
        print('⚠️ No reminder to cancel: $e');
      }

      notifyListeners();
      print('✅ Peminjaman berhasil dibatalkan');
    } catch (e) {
      print('❌ Error canceling peminjaman: $e');
      rethrow;
    }
  }

  // 🎯 ADMIN ACTIONS

  /// ADMIN: Setujui peminjaman
  Future<void> approvePeminjaman(String peminjamanId) async {
    try {
      print('🔧 DEBUG: Starting approvePeminjaman for ID: $peminjamanId');

      // Get current peminjaman data
      final doc =
          await _firestore.collection('peminjaman').doc(peminjamanId).get();

      if (!doc.exists) {
        throw Exception('Peminjaman tidak ditemukan');
      }

      final data = doc.data()!;
      final currentStatus = data['status'] as String;

      print('🔧 DEBUG: Current status: "$currentStatus"');

      // 🔧 Fixed: Accept both 'menunggu' and 'pending' as valid pending status
      if (currentStatus != 'menunggu' && currentStatus != 'pending') {
        print('❌ Status bukan menunggu/pending, actual: "$currentStatus"');
        throw Exception(
            'Hanya peminjaman dengan status menunggu/pending yang dapat disetujui');
      }

      print('✅ Status valid, proceeding with approval...');

      // Extract data for notification scheduling
      final userId = data['userId'] as String;
      final userName = data['userName'] as String? ?? 'Unknown User';
      final alatName = data['alatName'] as String;
      final jumlah = data['jumlah'] as int? ?? 1;
      final tanggalKembali = (data['tanggalKembali'] as Timestamp).toDate();

      // Update status to 'disetujui'
      await _firestore.collection('peminjaman').doc(peminjamanId).update({
        'status': 'disetujui',
        'approvedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 🆕 Schedule pengingat pengembalian setelah approval
      try {
        print('🔔 Scheduling pengembalian reminder...');
        await NotificationService.schedulePengingatPengembalianAlat(
          peminjamanId: peminjamanId,
          userId: userId,
          userName: userName,
          alatName: alatName,
          tanggalKembali: tanggalKembali,
          jumlah: jumlah,
        );
        print('✅ Pengingat pengembalian berhasil dijadwalkan');
      } catch (reminderError) {
        print('❌ Error scheduling pengingat: $reminderError');
        // Don't throw - let the approval succeed even if reminder fails
      }

      notifyListeners();
      print('✅ Peminjaman berhasil disetujui');
    } catch (e) {
      print('❌ Error in approvePeminjaman: $e');
      rethrow;
    }
  }

  /// ADMIN: Tolak peminjaman
  Future<void> rejectPeminjaman(String peminjamanId, String reason) async {
    try {
      print('🔧 DEBUG: Starting rejectPeminjaman for ID: $peminjamanId');

      // Get current peminjaman data
      final doc =
          await _firestore.collection('peminjaman').doc(peminjamanId).get();

      if (!doc.exists) {
        throw Exception('Peminjaman tidak ditemukan');
      }

      final data = doc.data()!;
      final currentStatus = data['status'] as String;

      print('🔧 DEBUG: Current status: "$currentStatus"');

      // 🔧 Fixed: Accept both 'menunggu' and 'pending' as valid pending status
      if (currentStatus != 'menunggu' && currentStatus != 'pending') {
        print('❌ Status bukan menunggu/pending, actual: "$currentStatus"');
        throw Exception(
            'Hanya peminjaman dengan status menunggu/pending yang dapat ditolak');
      }

      print('✅ Status valid, proceeding with rejection...');

      // Update status to 'ditolak' with reason
      await _firestore.collection('peminjaman').doc(peminjamanId).update({
        'status': 'ditolak',
        'keterangan': reason,
        'rejectedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 🆕 Cancel any existing pengingat pengembalian (if any)
      try {
        await NotificationService.cancelPengembalianReminder(peminjamanId);
        print('✅ Pengingat pengembalian dibatalkan karena ditolak');
      } catch (reminderError) {
        print('❌ Error canceling pengingat: $reminderError');
        // Don't throw - rejection should succeed even if cancel fails
      }

      notifyListeners();
      print('✅ Peminjaman berhasil ditolak');
    } catch (e) {
      print('❌ Error in rejectPeminjaman: $e');
      rethrow;
    }
  }

  /// ADMIN: Konfirmasi pengembalian
  Future<void> confirmReturn(String peminjamanId) async {
    try {
      print('🔧 DEBUG: Starting confirmReturn for ID: $peminjamanId');

      // Get current peminjaman data
      final doc =
          await _firestore.collection('peminjaman').doc(peminjamanId).get();

      if (!doc.exists) {
        throw Exception('Peminjaman tidak ditemukan');
      }

      final data = doc.data()!;
      final currentStatus = data['status'] as String;

      print('🔧 DEBUG: Current status: "$currentStatus"');

      if (currentStatus != 'disetujui') {
        print('❌ Status bukan disetujui, actual: "$currentStatus"');
        throw Exception(
            'Hanya peminjaman yang disetujui yang dapat dikonfirmasi pengembaliannya');
      }

      print('✅ Status valid, proceeding with return confirmation...');

      // Update status to 'dikembalikan'
      await _firestore.collection('peminjaman').doc(peminjamanId).update({
        'status': 'dikembalikan',
        'tanggalDikembalikan': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 🆕 Complete pengingat pengembalian
      try {
        print('✅ Completing pengembalian reminder...');
        await NotificationService.completePengembalianReminder(peminjamanId);
        print('✅ Pengingat pengembalian berhasil diselesaikan');
      } catch (reminderError) {
        print('❌ Error completing pengingat: $reminderError');
        // Don't throw - let the confirmation succeed even if reminder completion fails
      }

      notifyListeners();
      print('✅ Pengembalian berhasil dikonfirmasi');
    } catch (e) {
      print('❌ Error in confirmReturn: $e');
      rethrow;
    }
  }

  // 🔧 UTILITY METHODS

  /// Update data peminjaman secara keseluruhan (untuk keperluan admin)
  Future<void> updatePeminjaman(Peminjaman peminjaman) async {
    try {
      if (peminjaman.id == null || peminjaman.id!.isEmpty) {
        throw Exception('ID peminjaman tidak valid');
      }

      await _firestore
          .collection('peminjaman')
          .doc(peminjaman.id)
          .update(peminjaman.toMap());

      notifyListeners();
      print('✅ Peminjaman berhasil diupdate');
    } catch (e) {
      print('❌ Error updating peminjaman: $e');
      rethrow;
    }
  }

  /// Get statistik peminjaman untuk dashboard admin
  Future<Map<String, int>> getPeminjamanStats() async {
    try {
      final snapshot = await _firestore.collection('peminjaman').get();

      Map<String, int> stats = {
        'total': 0,
        'menunggu': 0,
        'disetujui': 0,
        'ditolak': 0,
        'dikembalikan': 0,
        'dibatalkan': 0,
      };

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final status = data['status'] ?? 'unknown';

        stats['total'] = (stats['total'] ?? 0) + 1;
        stats[status] = (stats[status] ?? 0) + 1;
      }

      return stats;
    } catch (e) {
      print('❌ Error getting peminjaman stats: $e');
      return {
        'total': 0,
        'menunggu': 0,
        'disetujui': 0,
        'ditolak': 0,
        'dikembalikan': 0,
        'dibatalkan': 0,
      };
    }
  }

  /// Get peminjaman yang overdue (melewati tanggal kembali)
  Future<List<Peminjaman>> getOverduePeminjaman() async {
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('peminjaman')
          .where('status', isEqualTo: 'disetujui')
          .where('tanggalKembali', isLessThan: Timestamp.fromDate(now))
          .get();

      return snapshot.docs
          .map((doc) => Peminjaman.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('❌ Error getting overdue peminjaman: $e');
      return [];
    }
  }

  // 🗑️ LEGACY METHODS (DEPRECATED)

  /// ⚠️ DEPRECATED: Use specific methods instead
  @deprecated
  Future<void> updateStatusPeminjaman(
    String peminjamanId,
    String status,
    DateTime? tanggalDikembalikan,
    String alatId,
    int jumlah,
    String? catatan,
  ) async {
    print(
        '⚠️ updateStatusPeminjaman is deprecated. Use approvePeminjaman, rejectPeminjaman, or confirmReturn instead.');

    // Legacy compatibility
    if (status == 'disetujui') {
      await approvePeminjaman(peminjamanId);
    } else if (status == 'dikembalikan') {
      await confirmReturn(peminjamanId);
    } else if (status == 'ditolak') {
      await rejectPeminjaman(peminjamanId, catatan ?? 'No reason provided');
    }
  }
}
