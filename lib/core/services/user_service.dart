import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sitika_app/models/user_model.dart';

class UserService {
  static final _firestore = FirebaseFirestore.instance;

  /// Ambil user berdasarkan UID
  static Future<AppUser?> getUserByUid(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      return AppUser.fromMap({
        ...doc.data()!,
        'uid': uid, // pastikan UID tetap diset
      });
    }
    return null;
  }

  /// Buat user baru
  static Future<void> createUser(AppUser user) async {
    await _firestore.collection('users').doc(user.uid).set(user.toMap());
  }

  /// Perbarui data user
  static Future<void> updateUser(AppUser user) async {
    await _firestore.collection('users').doc(user.uid).update(user.toMap());
  }

  /// Stream semua user dalam bentuk list
  static Stream<List<AppUser>> getUsersStream() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return AppUser.fromMap({
          ...doc.data(),
          'uid': doc.id,
        });
      }).toList();
    });
  }

  /// Cari user berdasarkan nama (case-insensitive prefix match)
  static Future<List<AppUser>> searchUsers(String query) async {
    final snapshot = await _firestore
        .collection('users')
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThan: query + 'z')
        .get();

    return snapshot.docs.map((doc) {
      return AppUser.fromMap({
        ...doc.data(),
        'uid': doc.id,
      });
    }).toList();
  }

  /// Hapus user berdasarkan UID
  static Future<void> deleteUser(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
  }

  /// Update role user
  static Future<void> updateUserRole(String uid, String newRole) async {
    await _firestore.collection('users').doc(uid).update({'role': newRole});
  }
}
