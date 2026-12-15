import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database/database_helper.dart';
import '../models/pelanggan.dart';
import 'dashboard_page.dart';
import 'form_pelanggan_page.dart';

class KelolaPelangganPage extends StatefulWidget {
  const KelolaPelangganPage({super.key});

  @override
  State<KelolaPelangganPage> createState() => _KelolaPelangganPageState();
}

class _KelolaPelangganPageState extends State<KelolaPelangganPage> {
  final TextEditingController _searchController = TextEditingController();
  List<Pelanggan> _pelangganList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _muatDataPelanggan();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _muatDataPelanggan() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAllPelanggan();
    if (!mounted) return;
    setState(() {
      _pelangganList = data;
      _isLoading = false;
    });
  }

  Future<void> _cariPelanggan(String keyword) async {
    if (keyword.trim().isEmpty) {
      _muatDataPelanggan();
      return;
    }
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.searchPelanggan(keyword.trim());
    if (!mounted) return;
    setState(() {
      _pelangganList = data;
      _isLoading = false;
    });
  }

  Future<void> _bukaRuteGoogleMaps(
    double latitude,
    double longitude,
    String namaPelanggan,
  ) async {
    // TANTANGAN 2: Tambahkan parameter rute khusus sepeda motor (&travelmode=two_wheeler)
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=two_wheeler',
    );
    try {
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal meluncurkan Google Maps: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _konfirmasiHapusPelanggan(Pelanggan pelanggan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: warnaCardSurface,
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text(
              'Hapus Pelanggan?',
              style: TextStyle(color: warnaForestGreen),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus data member "${pelanggan.namaPelanggan}" (${pelanggan.kodePelanggan})?\n\nTindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await DatabaseHelper.instance.deletePelanggan(pelanggan.id!);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Pelanggan "${pelanggan.namaPelanggan}" berhasil dihapus.',
                    ),
                    backgroundColor: warnaAccentOrange,
                  ),
                );
                _muatDataPelanggan();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        title: const Text(
          'Kelola Pelanggan & CRM',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: warnaForestGreen,
          ),
        ),
        backgroundColor: warnaHeaderBeige,
        foregroundColor: warnaForestGreen,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: warnaForestGreen.withValues(alpha: 0.15),
          ),
        ),
      ),
      body: Column(
        children: [
          // 1. Bilah Pencarian Realtime
          Container(
            padding: const EdgeInsets.all(12),
            color: warnaCreamBg,
            child: TextField(
              controller: _searchController,
              onChanged: _cariPelanggan,
              decoration: InputDecoration(
                hintText: 'Cari nama, nomor WA, atau kode member...',
                prefixIcon: const Icon(Icons.search, color: warnaForestGreen),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _muatDataPelanggan();
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 16,
                ),
                filled: true,
                fillColor: warnaCardSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.2),
                  ),
                ),
              ),
            ),
          ),

          // 2. Daftar Pelanggan
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: warnaForestGreen),
                  )
                : _pelangganList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 64,
                              color: warnaForestGreen.withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Belum ada data pelanggan.',
                              style: TextStyle(
                                fontSize: 16,
                                color: warnaForestGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Klik tombol (+) di bawah untuk menambah member baru.',
                              style: TextStyle(
                                fontSize: 12,
                                color: warnaForestGreen.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                        itemCount: _pelangganList.length,
                        itemBuilder: (context, index) {
                          final p = _pelangganList[index];
                          final hasGps = p.hasLocation;

                          return Card(
                            elevation: 1.5,
                            color: warnaCardSurface,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: warnaForestGreen.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: warnaSoftSage,
                                        child: Text(
                                          p.namaPelanggan.isNotEmpty
                                              ? p.namaPelanggan[0].toUpperCase()
                                              : 'P',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: warnaForestGreen,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.namaPelanggan,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: warnaForestGreen,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Terdaftar: ${p.createdAt}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: warnaForestGreen
                                                    .withValues(alpha: 0.65),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: warnaSoftOrange,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: warnaAccentOrange,
                                          ),
                                        ),
                                        child: Text(
                                          p.kodePelanggan,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: warnaAccentOrange,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 18),

                                  // Baris Kontak WhatsApp
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.phone,
                                        size: 16,
                                        color: warnaForestGreen,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        p.nomorWa,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: warnaForestGreen,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),

                                  // Baris Alamat Domisili
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.place,
                                        size: 16,
                                        color: warnaForestGreen.withValues(
                                          alpha: 0.7,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          p.alamat,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: warnaForestGreen.withValues(
                                              alpha: 0.85,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // Baris Tombol Aksi & Navigasi GPS
                                  Row(
                                    children: [
                                      if (hasGps)
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: () =>
                                                _bukaRuteGoogleMaps(
                                              p.latitude!,
                                              p.longitude!,
                                              p.namaPelanggan,
                                            ),
                                            icon: const Icon(
                                              Icons.directions,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Rute Google Maps',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: warnaForestGreen,
                                              foregroundColor: warnaCreamBg,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 10,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        )
                                      else
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade200,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: Colors.grey.shade300,
                                              ),
                                            ),
                                            child: const Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.location_off,
                                                  size: 14,
                                                  color: Colors.grey,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'GPS Belum Terekam',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      const SizedBox(width: 8),

                                      // Tombol Edit
                                      IconButton.filledTonal(
                                        onPressed: () async {
                                          final refresh = await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (ctx) =>
                                                  FormPelangganPage(
                                                pelanggan: p,
                                              ),
                                            ),
                                          );
                                          if (refresh == true) {
                                            _muatDataPelanggan();
                                          }
                                        },
                                        icon: const Icon(Icons.edit, size: 18),
                                        tooltip: 'Edit Data Pelanggan',
                                        style: IconButton.styleFrom(
                                          backgroundColor: warnaSoftSage,
                                          foregroundColor: warnaForestGreen,
                                        ),
                                      ),

                                      // Tombol Hapus
                                      IconButton.filledTonal(
                                        onPressed: () =>
                                            _konfirmasiHapusPelanggan(p),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                        ),
                                        tooltip: 'Hapus Pelanggan',
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.red.shade50,
                                          foregroundColor: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final refresh = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => const FormPelangganPage(),
            ),
          );
          if (refresh == true) {
            _muatDataPelanggan();
          }
        },
        backgroundColor: warnaAccentOrange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text(
          'Tambah Member',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}