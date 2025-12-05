import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/alat_model.dart';

class AlatService {
  final CollectionReference _alatCollection =
      FirebaseFirestore.instance.collection('alat');

  // Tambah alat baru
  Future<void> tambahAlat(Alat alat) async {
    await _alatCollection.add(alat.toMap());
  }

  // Update alat
  Future<void> updateAlat(Alat alat) async {
    await _alatCollection.doc(alat.id).update(alat.toMap());
  }

  // Hapus alat
  Future<void> hapusAlat(String id) async {
    await _alatCollection.doc(id).delete();
  }

  // Stream list alat real-time
  Stream<List<Alat>> getAlatList() {
    return _alatCollection.snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) =>
                  Alat.fromMap(doc.data() as Map<String, dynamic>, doc.id))
              .toList(),
        );
  }

  // Get semua kategori unik
  Future<List<String>> getAllKategori() async {
    final querySnapshot = await _alatCollection.get();
    final Set<String> categories = {};

    for (final doc in querySnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['kategori'] != null) {
        categories.add(data['kategori'].toString());
      }
    }

    return categories.toList();
  }

  // Cek ketersediaan stok
  Future<bool> isAlatAvailable(String alatId, int jumlah) async {
    final doc = await _alatCollection.doc(alatId).get();
    if (!doc.exists) return false;

    final data = doc.data() as Map<String, dynamic>;
    final currentStock = data['jumlah'] as int? ?? 0;
    return currentStock >= jumlah;
  }

  // Update stok alat
  Future<void> updateStokAlat(String alatId, int newJumlah) async {
    await _alatCollection.doc(alatId).update({'jumlah': newJumlah});
  }
}
