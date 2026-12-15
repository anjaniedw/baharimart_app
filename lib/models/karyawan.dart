// Model data representasi entitas Karyawan pada BAHARI MART
class Karyawan {
  final int? id;
  final String namaKaryawan;
  final String pin;
  final String peran; // 'Kasir', 'Admin', atau 'Manajer'

  const Karyawan({
    this.id,
    required this.namaKaryawan,
    required this.pin,
    required this.peran,
  });

  // Serialisasi: Dart Object -> Map untuk disimpan ke SQLite
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama_karyawan': namaKaryawan,
      'pin': pin,
      'peran': peran,
    };
  }

  // Deserialisasi: Map dari SQLite -> Dart Object
  factory Karyawan.fromMap(Map<String, dynamic> map) {
    return Karyawan(
      id: map['id'] as int?,
      namaKaryawan: map['nama_karyawan'] as String? ?? '',
      pin: map['pin'] as String? ?? '0000',
      peran: map['peran'] as String? ?? 'Kasir',
    );
  }
}