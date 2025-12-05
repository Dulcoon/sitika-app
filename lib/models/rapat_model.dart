import 'package:cloud_firestore/cloud_firestore.dart';

class PesertaHadir {
  final String userId;
  final String nama;
  final DateTime waktuAbsen;

  PesertaHadir({
    required this.userId,
    required this.nama,
    required this.waktuAbsen,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'nama': nama,
      'waktuAbsen': Timestamp.fromDate(waktuAbsen),
    };
  }

  factory PesertaHadir.fromMap(Map<String, dynamic> map) {
    return PesertaHadir(
      userId: map['userId'] ?? '',
      nama: map['nama'] ?? '',
      waktuAbsen: _parseTimestamp(map['waktuAbsen']),
    );
  }

  static DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();
    if (timestamp is Timestamp) return timestamp.toDate();
    if (timestamp is DateTime) return timestamp;
    return DateTime.now();
  }

  // 📝 Copy method untuk PesertaHadir
  PesertaHadir copyWith({
    String? userId,
    String? nama,
    DateTime? waktuAbsen,
  }) {
    return PesertaHadir(
      userId: userId ?? this.userId,
      nama: nama ?? this.nama,
      waktuAbsen: waktuAbsen ?? this.waktuAbsen,
    );
  }
}

class Rapat {
  final String? id;
  final String judul;
  final String deskripsi;
  final DateTime tanggal;
  final String lokasi;
  final String? linkOnline;
  final String createdBy;
  final DateTime createdAt;
  final List<PesertaHadir> pesertaHadir;
  final String? qrCodeData;
  final DateTime? qrCodeActiveTime;
  final DateTime masaAktifHingga;

  Rapat({
    this.id,
    required this.judul,
    required this.deskripsi,
    required this.tanggal,
    required this.lokasi,
    this.linkOnline,
    required this.createdBy,
    required this.createdAt,
    List<PesertaHadir>? pesertaHadir,
    this.qrCodeData,
    this.qrCodeActiveTime,
    required this.masaAktifHingga,
  }) : pesertaHadir = pesertaHadir ?? [];

  factory Rapat.fromMap(Map<String, dynamic> map, String docId) {
    return Rapat(
      id: docId,
      judul: map['judul'] ?? '',
      deskripsi: map['deskripsi'] ?? '',
      tanggal: _parseTimestamp(map['tanggal']),
      lokasi: map['lokasi'] ?? '',
      linkOnline: map['linkOnline'],
      createdBy: map['createdBy'] ?? '',
      createdAt: _parseTimestamp(map['createdAt']),
      pesertaHadir: (map['pesertaHadir'] as List<dynamic>?)
              ?.map((e) => PesertaHadir.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      qrCodeData: map['qrCodeData'],
      qrCodeActiveTime: map['qrCodeActiveTime'] != null
          ? _parseTimestamp(map['qrCodeActiveTime'])
          : null,
      masaAktifHingga: _parseTimestamp(map['masaAktifHingga']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'judul': judul,
      'deskripsi': deskripsi,
      'tanggal': Timestamp.fromDate(tanggal),
      'lokasi': lokasi,
      'linkOnline': linkOnline,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'pesertaHadir': pesertaHadir.map((e) => e.toMap()).toList(),
      if (qrCodeData != null) 'qrCodeData': qrCodeData,
      if (qrCodeActiveTime != null)
        'qrCodeActiveTime': Timestamp.fromDate(qrCodeActiveTime!),
      'masaAktifHingga': Timestamp.fromDate(masaAktifHingga),
    };
  }

  // 🎯 Method untuk convert ke Firestore format (sama dengan toMap)
  Map<String, dynamic> toFirestore() {
    return toMap();
  }

  // 📝 Copy method dengan parameter opsional untuk update nilai - INI YANG HILANG!
  Rapat copyWith({
    String? id,
    String? judul,
    String? deskripsi,
    DateTime? tanggal,
    String? lokasi,
    String? linkOnline,
    String? createdBy,
    DateTime? createdAt,
    List<PesertaHadir>? pesertaHadir,
    String? qrCodeData,
    DateTime? qrCodeActiveTime,
    DateTime? masaAktifHingga,
  }) {
    return Rapat(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      tanggal: tanggal ?? this.tanggal,
      lokasi: lokasi ?? this.lokasi,
      linkOnline: linkOnline ?? this.linkOnline,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      pesertaHadir: pesertaHadir ?? this.pesertaHadir,
      qrCodeData: qrCodeData ?? this.qrCodeData,
      qrCodeActiveTime: qrCodeActiveTime ?? this.qrCodeActiveTime,
      masaAktifHingga: masaAktifHingga ?? this.masaAktifHingga,
    );
  }

  // 🔍 Helper methods untuk validasi
  bool get isActive {
    final now = DateTime.now();
    return masaAktifHingga.isAfter(now);
  }

  bool get qrCodeActive {
    if (qrCodeActiveTime == null) return false;
    final now = DateTime.now();
    return qrCodeActiveTime!.isBefore(now) && masaAktifHingga.isAfter(now);
  }

  int get jumlahPeserta {
    return pesertaHadir.length;
  }

  // 👤 Check apakah user sudah absen
  bool isPesertaHadir(String userId) {
    return pesertaHadir.any((peserta) => peserta.userId == userId);
  }

  // 📅 Get formatted tanggal string
  String get formattedTanggal {
    return '${tanggal.day}/${tanggal.month}/${tanggal.year}';
  }

  String get formattedWaktu {
    final hour = tanggal.hour.toString().padLeft(2, '0');
    final minute = tanggal.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // 🕒 Status rapat berdasarkan waktu
  String get status {
    final now = DateTime.now();

    if (tanggal.isAfter(now)) {
      return 'Akan Datang';
    } else if (masaAktifHingga.isAfter(now)) {
      return 'Berlangsung';
    } else {
      return 'Selesai';
    }
  }

  // 🎨 Color untuk status
  String get statusColor {
    switch (status) {
      case 'Akan Datang':
        return 'blue';
      case 'Berlangsung':
        return 'green';
      case 'Selesai':
        return 'grey';
      default:
        return 'grey';
    }
  }

  // Fungsi helper static untuk parsing Timestamp ke DateTime
  static DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();
    if (timestamp is Timestamp) return timestamp.toDate();
    if (timestamp is DateTime) return timestamp;
    return DateTime.now();
  }

  // 📊 toString untuk debugging
  @override
  String toString() {
    return 'Rapat{id: $id, judul: $judul, tanggal: $tanggal, lokasi: $lokasi, pesertaHadir: ${pesertaHadir.length}}';
  }

  // ⚖️ Equality comparison
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Rapat && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
