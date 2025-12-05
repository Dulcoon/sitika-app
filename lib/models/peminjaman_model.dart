import 'package:cloud_firestore/cloud_firestore.dart';

class Peminjaman {
  final String? id;
  final String userId;
  final String userName;
  final String alatId;
  final String alatName;
  final int jumlah;
  final DateTime tanggalPeminjaman;
  final DateTime tanggalKembali;
  final String
      status; // 'menunggu', 'disetujui', 'ditolak', 'dikembalikan', 'dibatalkan'
  final String? keterangan;
  final DateTime? tanggalDisetujui;
  final DateTime? tanggalDitolak;
  final DateTime? tanggalDikembalikan;
  final DateTime? tanggalDibatalkan;
  final String? alasanDitolak;

  Peminjaman({
    this.id, // 🆕 Parameter id opsional
    required this.userId,
    required this.userName,
    required this.alatId,
    required this.alatName,
    required this.jumlah,
    required this.tanggalPeminjaman,
    required this.tanggalKembali,
    this.status = 'menunggu',
    this.keterangan,
    this.tanggalDisetujui,
    this.tanggalDitolak,
    this.tanggalDikembalikan,
    this.tanggalDibatalkan,
    this.alasanDitolak,
  });

  // Factory untuk membuat dari Map (Firestore data)
  factory Peminjaman.fromMap(Map<String, dynamic> map, String docId) {
    return Peminjaman(
      id: docId, // 🆕 Menggunakan docId sebagai id
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      alatId: map['alatId'] ?? '',
      alatName: map['alatName'] ?? '',
      jumlah: map['jumlah'] ?? 0,
      tanggalPeminjaman: _parseTimestamp(map['tanggalPeminjaman']),
      tanggalKembali: _parseTimestamp(map['tanggalKembali']),
      status: map['status'] ?? 'menunggu',
      keterangan: map['keterangan'],
      tanggalDisetujui: map['tanggalDisetujui'] != null
          ? _parseTimestamp(map['tanggalDisetujui'])
          : null,
      tanggalDitolak: map['tanggalDitolak'] != null
          ? _parseTimestamp(map['tanggalDitolak'])
          : null,
      tanggalDikembalikan: map['tanggalDikembalikan'] != null
          ? _parseTimestamp(map['tanggalDikembalikan'])
          : null,
      tanggalDibatalkan: map['tanggalDibatalkan'] != null
          ? _parseTimestamp(map['tanggalDibatalkan'])
          : null,
      alasanDitolak: map['alasanDitolak'],
    );
  }

  // Convert ke Map untuk Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'alatId': alatId,
      'alatName': alatName,
      'jumlah': jumlah,
      'tanggalPeminjaman': Timestamp.fromDate(tanggalPeminjaman),
      'tanggalKembali': Timestamp.fromDate(tanggalKembali),
      'status': status,
      if (keterangan != null) 'keterangan': keterangan,
      if (tanggalDisetujui != null)
        'tanggalDisetujui': Timestamp.fromDate(tanggalDisetujui!),
      if (tanggalDitolak != null)
        'tanggalDitolak': Timestamp.fromDate(tanggalDitolak!),
      if (tanggalDikembalikan != null)
        'tanggalDikembalikan': Timestamp.fromDate(tanggalDikembalikan!),
      if (tanggalDibatalkan != null)
        'tanggalDibatalkan': Timestamp.fromDate(tanggalDibatalkan!),
      if (alasanDitolak != null) 'alasanDitolak': alasanDitolak,
    };
  }

  // 🆕 Method copyWith untuk membuat salinan dengan nilai baru
  Peminjaman copyWith({
    String? id,
    String? userId,
    String? userName,
    String? alatId,
    String? alatName,
    int? jumlah,
    DateTime? tanggalPeminjaman,
    DateTime? tanggalKembali,
    String? status,
    String? keterangan,
    DateTime? tanggalDisetujui,
    DateTime? tanggalDitolak,
    DateTime? tanggalDikembalikan,
    DateTime? tanggalDibatalkan,
    String? alasanDitolak,
  }) {
    return Peminjaman(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      alatId: alatId ?? this.alatId,
      alatName: alatName ?? this.alatName,
      jumlah: jumlah ?? this.jumlah,
      tanggalPeminjaman: tanggalPeminjaman ?? this.tanggalPeminjaman,
      tanggalKembali: tanggalKembali ?? this.tanggalKembali,
      status: status ?? this.status,
      keterangan: keterangan ?? this.keterangan,
      tanggalDisetujui: tanggalDisetujui ?? this.tanggalDisetujui,
      tanggalDitolak: tanggalDitolak ?? this.tanggalDitolak,
      tanggalDikembalikan: tanggalDikembalikan ?? this.tanggalDikembalikan,
      tanggalDibatalkan: tanggalDibatalkan ?? this.tanggalDibatalkan,
      alasanDitolak: alasanDitolak ?? this.alasanDitolak,
    );
  }

  // 🔍 Helper methods untuk status
  bool get isPending => status == 'menunggu';
  bool get isApproved => status == 'disetujui';
  bool get isRejected => status == 'ditolak';
  bool get isReturned => status == 'dikembalikan';
  bool get isCancelled => status == 'dibatalkan';

  // 🎨 Status color untuk UI
  String get statusColor {
    switch (status) {
      case 'menunggu':
        return 'orange';
      case 'disetujui':
        return 'green';
      case 'ditolak':
        return 'red';
      case 'dikembalikan':
        return 'blue';
      case 'dibatalkan':
        return 'grey';
      default:
        return 'grey';
    }
  }

  // 📅 Check apakah sudah overdue
  bool get isOverdue {
    if (status != 'disetujui') return false;
    return DateTime.now().isAfter(tanggalKembali);
  }

  // 📊 Durasi peminjaman dalam hari
  int get durasiPeminjamanHari {
    return tanggalKembali.difference(tanggalPeminjaman).inDays + 1;
  }

  // 🕒 Sisa waktu pengembalian (dalam hari, bisa negatif jika overdue)
  int get sisaHariPengembalian {
    if (status == 'dikembalikan') return 0;
    return tanggalKembali.difference(DateTime.now()).inDays;
  }

  // 📝 Status display yang user-friendly
  String get statusDisplay {
    switch (status) {
      case 'menunggu':
        return 'Menunggu Persetujuan';
      case 'disetujui':
        return 'Disetujui';
      case 'ditolak':
        return 'Ditolak';
      case 'dikembalikan':
        return 'Dikembalikan';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  // Helper method untuk parsing Timestamp ke DateTime
  static DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();
    if (timestamp is Timestamp) return timestamp.toDate();
    if (timestamp is DateTime) return timestamp;
    if (timestamp is String) {
      try {
        return DateTime.parse(timestamp);
      } catch (e) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  // 📊 toString untuk debugging
  @override
  String toString() {
    return 'Peminjaman{id: $id, userName: $userName, alatName: $alatName, status: $status, jumlah: $jumlah}';
  }

  // ⚖️ Equality comparison
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Peminjaman && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
