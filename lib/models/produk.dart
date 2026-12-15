import 'package:flutter/material.dart';

enum StatusStok { aman, menipis, habis }

class Produk {
  final int? id;
  final String nama;
  final String kategori;
  final double harga;
  final int stok;
  final String satuan;
  final IconData ikon;
  final String? gambar;
  final int diskonPersen;

  const Produk({
    this.id,
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.stok,
    required this.satuan,
    this.ikon = Icons.inventory_2_rounded,
    this.gambar,
    this.diskonPersen = 0,
  });

  double get hargaAkhir => harga * (100 - diskonPersen) / 100;

  StatusStok get statusStok {
    if (stok <= 0) return StatusStok.habis;
    if (stok <= 10) return StatusStok.menipis;
    return StatusStok.aman;
  }

  String get labelStok {
    switch (statusStok) {
      case StatusStok.habis:
        return 'Habis';
      case StatusStok.menipis:
        return 'Menipis ($stok)';
      case StatusStok.aman:
        return 'Aman ($stok)';
    }
  }

  Produk copyWith({
    int? id,
    String? nama,
    String? kategori,
    double? harga,
    int? stok,
    String? satuan,
    IconData? ikon,
    String? gambar,
    int? diskonPersen,
  }) {
    return Produk(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      harga: harga ?? this.harga,
      stok: stok ?? this.stok,
      satuan: satuan ?? this.satuan,
      ikon: ikon ?? this.ikon,
      gambar: gambar ?? this.gambar,
      diskonPersen: diskonPersen ?? this.diskonPersen,
    );
  }

  // Mengubah objek Produk menjadi Map untuk disimpan ke tabel SQLite
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
      'satuan': satuan,
      'gambar': gambar ?? '',
      'diskon_persen': diskonPersen,
    };
  }

  // Mengubah baris data dari SQLite kembali menjadi objek Produk
  factory Produk.fromMap(Map<String, dynamic> map) {
    final kategoriStr = map['kategori'] as String? ?? 'Pokok';
    return Produk(
      id: map['id'] as int?,
      nama: map['nama'] as String? ?? '',
      kategori: kategoriStr,
      harga: (map['harga'] as num?)?.toDouble() ?? 0,
      stok: (map['stok'] as num?)?.toInt() ?? 0,
      satuan: map['satuan'] as String? ?? 'pcs',
      ikon: _ikonDefaultKategori(kategoriStr),
      gambar: (map['gambar'] as String?)?.isNotEmpty == true
          ? map['gambar'] as String
          : null,
      diskonPersen: (map['diskon_persen'] as num?)?.toInt() ?? 0,
    );
  }

  static IconData _ikonDefaultKategori(String kategori) {
    switch (kategori) {
      case 'Pokok':
        return Icons.rice_bowl_rounded;
      case 'Bumbu':
        return Icons.opacity_rounded;
      case 'Instan':
        return Icons.ramen_dining_rounded;
      default:
        return Icons.inventory_2_rounded;
    }
  }
}

// Data awal otomatis diisi ke SQLite saat aplikasi pertama kali dijalankan
const List<Produk> daftarProdukDummy = [
  Produk(
    nama: 'Beras Premium',
    kategori: 'Pokok',
    harga: 14500,
    stok: 60,
    satuan: 'kg',
    ikon: Icons.rice_bowl,
    gambar: 'assets/images/beras.jpg',
  ),
  Produk(
    nama: 'Minyak Goreng',
    kategori: 'Bumbu',
    harga: 18000,
    stok: 4,
    satuan: 'liter',
    ikon: Icons.opacity,
    gambar: 'assets/images/bimoli.jpg',
  ),
  Produk(
    nama: 'Gula Pasir',
    kategori: 'Pokok',
    harga: 17500,
    stok: 35,
    satuan: 'kg',
    ikon: Icons.grain,
    gambar: 'assets/images/gula.jpg',
  ),
  Produk(
    nama: 'Telur Ayam',
    kategori: 'Pokok',
    harga: 30000,
    stok: 0,
    satuan: 'kg',
    ikon: Icons.egg,
    gambar: 'assets/images/telur.jpg',
  ),
  Produk(
    nama: 'Mie Instan Goreng',
    kategori: 'Instan',
    harga: 3500,
    stok: 120,
    satuan: 'pcs',
    ikon: Icons.ramen_dining,
    gambar: 'assets/images/mie.jpg',
    diskonPersen: 20,
  ),
  Produk(
    nama: 'Kecap Manis',
    kategori: 'Bumbu',
    harga: 12000,
    stok: 5,
    satuan: 'botol',
    ikon: Icons.liquor,
    gambar: 'assets/images/kecap.jpg',
  ),
];