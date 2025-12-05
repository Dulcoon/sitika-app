import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sitika_app/models/user_model.dart';
import 'package:sitika_app/core/services/notification_service.dart';
import 'package:sitika_app/utils/api_constants.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  AuthService() {
    _auth.authStateChanges().listen((User? user) async {
      if (user == null) {
        _currentUser = null;
      } else {
        await _loadUserData(user.uid);
      }
      notifyListeners();
    });
  }

  Future<void> _loadUserData(String uid) async {
    try {
      _isLoading = true;
      notifyListeners();

      final userDoc = await _firestore.collection('users').doc(uid).get();

      if (userDoc.exists) {
        _currentUser = AppUser.fromMap({
          ...userDoc.data()!,
          'uid': uid,
          'fcmToken': userDoc.data()!['fcmToken'] ?? '',
          'npm': userDoc.data()!['npm'] ?? '',
        });
      } else {
        _currentUser = null;
        if (_auth.currentUser != null) {
          await _auth.signOut();
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
      _currentUser = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AppUser?> login(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      await NotificationService.initializeFCM();
      await _loadUserData(userCredential.user!.uid);

      return _currentUser;
    } on FirebaseAuthException catch (e) {
      debugPrint("Firebase Auth Error: ${e.code} - ${e.message}");
      rethrow;
    } catch (e) {
      debugPrint("Login error: $e");
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      _isLoading = true;
      notifyListeners();
      await _auth.signOut();
      _currentUser = null;
    } catch (e) {
      debugPrint("Logout error: $e");
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Stream<AppUser?> get authStateChanges {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) {
        _currentUser = null;
        return null;
      }
      await _loadUserData(user.uid);
      return _currentUser;
    });
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);

      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      debugPrint('Change password error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Unexpected error in changePassword: $e');
      rethrow;
    }
  }

  Future<void> updateUserData(AppUser updatedUser) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _firestore
          .collection('users')
          .doc(updatedUser.uid)
          .update(updatedUser.toMap());

      await updateCurrentUser(updatedUser);
    } catch (e) {
      debugPrint('Error updating user data: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateCurrentUser(AppUser updatedUser) async {
    try {
      _currentUser = updatedUser;
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating current user: $e');
      rethrow;
    }
  }

  Future<void> checkAndUpdateAuthState() async {
    final user = _auth.currentUser;
    if (user == null) {
      _currentUser = null;
    } else {
      await _loadUserData(user.uid);
    }
    notifyListeners();
  }

  Future<AppUser?> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required String divisi,
    required String angkatan,
    required String npm,
  }) async {
    try {
      // Validasi NPM
      if (!_validateNpm(npm)) {
        throw FirebaseAuthException(
          code: 'invalid-npm',
          message: 'NPM harus terdiri dari 10 digit angka',
        );
      }

      _isLoading = true;
      notifyListeners();

      final response = await http.post(
        Uri.parse(
            '${ApiConstants.firebaseAuthUrl}?key=${ApiConstants.firebaseApiKey}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'returnSecureToken': false,
        }),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw FirebaseAuthException(
          code: responseData['error']['message'],
          message: responseData['error']['message'],
        );
      }

      final newUser = AppUser(
        uid: responseData['localId'],
        email: email,
        name: name,
        divisi: divisi,
        angkatan: angkatan,
        npm: npm,
        role: 'user',
        fcmToken: '',
      );

      await _firestore
          .collection('users')
          .doc(newUser.uid)
          .set(newUser.toMap());

      return newUser;
    } on FirebaseAuthException catch (e) {
      debugPrint('Create user error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Unexpected error in createUser: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _validateNpm(String npm) {
    // Validasi NPM: 10 digit angka
    return RegExp(r'^\d{10}$').hasMatch(npm);
  }
}
