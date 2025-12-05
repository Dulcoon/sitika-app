class AppUser {
  final String uid;
  final String name;
  final String email;
  final String divisi;
  final String angkatan;
  final String role;
  final String fcmToken;
  final String npm; // Field baru ditambahkan di sini

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.divisi,
    required this.angkatan,
    required this.role,
    required this.fcmToken,
    required this.npm, // Tambahkan ke constructor
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      divisi: map['divisi'] ?? '',
      angkatan: map['angkatan'] ?? '',
      role: map['role'] ?? 'user',
      fcmToken: map['fcmToken'] ?? '',
      npm: map['npm'] ?? '', // Tambahkan di sini
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'divisi': divisi,
      'angkatan': angkatan,
      'role': role,
      'fcmToken': fcmToken,
      'npm': npm, // Tambahkan di sini
    };
  }

  AppUser copyWith({
    String? uid,
    String? name,
    String? email,
    String? divisi,
    String? angkatan,
    String? role,
    String? fcmToken,
    String? npm, // Tambahkan parameter baru
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      divisi: divisi ?? this.divisi,
      angkatan: angkatan ?? this.angkatan,
      role: role ?? this.role,
      fcmToken: fcmToken ?? this.fcmToken,
      npm: npm ?? this.npm, // Tambahkan di sini
    );
  }
}
