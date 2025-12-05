import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AbsensiService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Generate QR code data unik untuk rapat
  Future<String> generateQRCodeData(String rapatId) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'HIMATIKA_ABSEN_${rapatId}_$timestamp';
  }

  // Simpan data QR code ke dokumen rapat
  Future<void> setQRCodeForRapat(
    String rapatId,
    String qrData,
    DateTime activeTime,
  ) async {
    await _firestore.collection('rapat').doc(rapatId).update({
      'qrCodeData': qrData,
      'qrCodeActiveTime': Timestamp.fromDate(activeTime),
    });
  }

  // Proses absensi baik dari QR code maupun input manual
  Future<bool> prosesAbsensi({
    required String rapatId,
    required String userId,
    required String namaUser,
    required String qrData,
  }) async {
    try {
      final rapatDoc = await _firestore.collection('rapat').doc(rapatId).get();
      if (!rapatDoc.exists) {
        debugPrint('Dokumen rapat tidak ditemukan.');
        return false;
      }

      final rapatData = rapatDoc.data()!;
      final currentTime = DateTime.now();

      // Ambil waktu aktif QR code dan waktu selesai absensi (1 jam setelah rapat mulai)
      final qrActiveTime =
          (rapatData['qrCodeActiveTime'] as Timestamp).toDate();
      final waktuSelesaiAbsen = (rapatData['tanggal'] as Timestamp)
          .toDate()
          .add(const Duration(hours: 1));

      final savedQrCode =
          rapatData['qrCodeData']?.toString().trim().toLowerCase() ?? '';
      final inputQrCode = qrData.trim().toLowerCase();

      // Debug log
      debugPrint('Kode input      : $inputQrCode');
      debugPrint('Kode tersimpan  : $savedQrCode');
      debugPrint('Waktu sekarang  : $currentTime');
      debugPrint('QR aktif dari   : $qrActiveTime');
      debugPrint('Waktu selesai absen: $waktuSelesaiAbsen');

      // Validasi kode QR (case insensitive)
      final isValidCode = savedQrCode == inputQrCode;

      // Validasi waktu absensi (hanya antara qrActiveTime sampai waktuSelesaiAbsen)
      final isWithinAbsenTime = currentTime.isAfter(qrActiveTime) &&
          currentTime.isBefore(waktuSelesaiAbsen);

      if (!isValidCode) {
        debugPrint('Kode QR tidak valid');
        return false;
      }

      if (!isWithinAbsenTime) {
        debugPrint('Waktu absensi tidak valid');
        return false;
      }

      // Cek apakah user sudah absen
      final pesertaHadir = (rapatData['pesertaHadir'] as List<dynamic>? ?? []);
      final sudahAbsen =
          pesertaHadir.any((peserta) => peserta['userId'] == userId);

      if (sudahAbsen) {
        debugPrint('Pengguna sudah absen sebelumnya.');
        return true; // Tidak error, hanya tidak menambah absensi lagi
      }

      // Update field pesertaHadir dengan FieldValue.arrayUnion
      await _firestore.collection('rapat').doc(rapatId).update({
        'pesertaHadir': FieldValue.arrayUnion([
          {
            'userId': userId,
            'nama': namaUser,
            'waktuAbsen': Timestamp.fromDate(currentTime),
          }
        ]),
      });

      debugPrint('Absensi berhasil disimpan.');
      return true;
    } catch (e) {
      debugPrint('Error proses absensi: $e');
      return false;
    }
  }
}
