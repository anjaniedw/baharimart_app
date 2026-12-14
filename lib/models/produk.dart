import 'package:flutter/material.dart';

class Produk {
  final int id;
  final String nama;
  final String kategori;
  final double harga;
  final int stok;
  final String satuan;
  final IconData ikon;
  final int diskonPersen;

  const Produk({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.stok,
    required this.satuan,
    required this.ikon,
    this.diskonPersen = 0,
  });

  // Harga setelah diskon
  double get hargaAkhir => harga * (100 - diskonPersen) / 100;
}

const List<Produk> daftarProdukDummy = [
  Produk(
    id: 1,
    nama: 'Beras Premium',
    kategori: 'Pokok',
    harga: 14500,
    stok: 60,
    satuan: 'kg',
    ikon: Icons.rice_bowl,
  ),
  Produk(
    id: 2,
    nama: 'Minyak Goreng',
    kategori: 'Bumbu',
    harga: 18000,
    stok: 4,
    satuan: 'liter',
    ikon: Icons.opacity,
  ),
  Produk(
    id: 3,
    nama: 'Gula Pasir',
    kategori: 'Pokok',
    harga: 17500,
    stok: 35,
    satuan: 'kg',
    ikon: Icons.grain,
  ),
  Produk(
    id: 4,
    nama: 'Telur Ayam',
    kategori: 'Pokok',
    harga: 30000,
    stok: 0,
    satuan: 'kg',
    ikon: Icons.egg,
  ),
  Produk(
    id: 5,
    nama: 'Mie Instan Goreng',
    kategori: 'Instan',
    harga: 3500,
    stok: 120,
    satuan: 'pcs',
    ikon: Icons.ramen_dining,
    diskonPersen: 20,
  ),
  Produk(
    id: 6,
    nama: 'Kecap Manis',
    kategori: 'Bumbu',
    harga: 12000,
    stok: 5,
    satuan: 'botol',
    ikon: Icons.liquor,
  ),
];
