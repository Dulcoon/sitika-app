import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/rapat_model.dart';

class RapatService {
  final CollectionReference _rapatCollection =
      FirebaseFirestore.instance.collection('rapat');
  final CollectionReference _userCollection =
      FirebaseFirestore.instance.collection('users');

  // Untuk admin: Buat rapat baru
  Future<String> createRapat(Rapat rapat) async {
    try {
      print('📝 Creating new rapat in RapatService...');

      // Buat document reference dengan auto-generated ID
      final docRef =
          _rapatCollection.doc(); // Gunakan collection reference yang sudah ada

      print('🆔 Generated document ID: ${docRef.id}');

      // Set ID pada rapat object
      final rapatWithId = rapat.copyWith(id: docRef.id);

      // Save ke Firestore menggunakan toFirestore() untuk consistency
      await docRef.set(rapatWithId.toFirestore());

      print('✅ Rapat saved successfully with ID: ${docRef.id}');
      return docRef.id; // Return ID yang benar
    } catch (e) {
      print('❌ Error creating rapat in RapatService: $e');
      rethrow; // Pastikan error di-throw ulang
    }
  }

  // Untuk admin: Update rapat
  Future<void> updateRapat(Rapat rapat) async {
    try {
      if (rapat.id == null) {
        throw Exception('ID rapat tidak boleh null saat update');
      }

      print('🔄 Updating rapat with ID: ${rapat.id}');

      // Gunakan toFirestore() untuk consistency dengan createRapat
      await _rapatCollection.doc(rapat.id).update(rapat.toFirestore());

      print('✅ Rapat updated successfully');
    } catch (e) {
      print('❌ Error updating rapat: $e');
      throw e;
    }
  }

  // Untuk admin: Hapus rapat
  Future<void> deleteRapat(String id) async {
    try {
      print('🗑️ Deleting rapat with ID: $id');
      await _rapatCollection.doc(id).delete();
      print('✅ Rapat deleted successfully');
    } catch (e) {
      print('❌ Error deleting rapat: $e');
      throw e;
    }
  }

  // Untuk semua: Dapatkan daftar rapat (semua rapat, urut tanggal)
  Stream<List<Rapat>> getRapatList() {
    return _rapatCollection
        .orderBy('tanggal', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                Rapat.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  // Untuk user: Dapatkan rapat yang masih aktif berdasarkan masaAktifHingga
  Stream<List<Rapat>> getUpcomingRapat() {
    return _rapatCollection
        .where('masaAktifHingga', isGreaterThanOrEqualTo: DateTime.now())
        .orderBy('masaAktifHingga', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                Rapat.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  // Untuk absensi: Tambahkan peserta hadir
  Future<void> tambahPesertaHadir({
    required String rapatId,
    required String userId,
    required String namaUser,
  }) async {
    try {
      final peserta = PesertaHadir(
        userId: userId,
        nama: namaUser,
        waktuAbsen: DateTime.now(),
      );

      await _rapatCollection.doc(rapatId).update({
        'pesertaHadir': FieldValue.arrayUnion([peserta.toMap()]),
      });

      print('✅ Peserta $namaUser berhasil ditambahkan ke rapat $rapatId');
    } catch (e) {
      print('❌ Error adding peserta hadir: $e');
      throw e;
    }
  }

  // Untuk mengecek apakah user sudah absen pada rapat tertentu
  Future<bool> sudahAbsen(String rapatId, String userId) async {
    try {
      final doc = await _rapatCollection.doc(rapatId).get();
      if (!doc.exists) return false;

      final pesertaHadir = (doc.data() as Map<String, dynamic>)['pesertaHadir']
              as List<dynamic>? ??
          [];

      final sudahAbsen =
          pesertaHadir.any((peserta) => peserta['userId'] == userId);
      print('🔍 User $userId sudah absen di rapat $rapatId: $sudahAbsen');

      return sudahAbsen;
    } catch (e) {
      print('❌ Error checking absensi: $e');
      return false;
    }
  }

  // 🆔 Helper: Get rapat by ID
  Future<Rapat?> getRapatById(String rapatId) async {
    try {
      final doc = await _rapatCollection.doc(rapatId).get();
      if (!doc.exists) {
        print('❌ Rapat with ID $rapatId not found');
        return null;
      }

      return Rapat.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    } catch (e) {
      print('❌ Error getting rapat by ID: $e');
      return null;
    }
  }
}
