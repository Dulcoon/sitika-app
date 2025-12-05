class Alat {
  final String? id;
  final String nama;
  final String deskripsi;
  final int jumlah; // Stok saat ini
  final String kategori;

  Alat({
    this.id,
    required this.nama,
    required this.deskripsi,
    required this.jumlah,
    required this.kategori,
  });

  factory Alat.fromMap(Map<String, dynamic> map, String id) {
    return Alat(
      id: id,
      nama: map['nama'] ?? '',
      deskripsi: map['deskripsi'] ?? '',
      jumlah: (map['jumlah'] ?? 0).toInt(),
      kategori: map['kategori'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'deskripsi': deskripsi,
      'jumlah': jumlah,
      'kategori': kategori,
    };
  }

  // Getter opsional untuk menentukan ketersediaan berdasarkan jumlah
  bool get tersedia => jumlah > 0;
}
