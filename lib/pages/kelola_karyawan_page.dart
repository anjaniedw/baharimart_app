import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import '../models/karyawan.dart';
import 'dashboard_page.dart';
import 'form_karyawan_page.dart';

class KelolaKaryawanPage extends StatefulWidget {
  const KelolaKaryawanPage({super.key});

  @override
  State<KelolaKaryawanPage> createState() => _KelolaKaryawanPageState();
}

class _KelolaKaryawanPageState extends State<KelolaKaryawanPage> {
  late Future<List<Karyawan>> _karyawanFuture;

  int? _activeCashierId;
  String _activeCashierName = 'Belum Ditentukan';

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _activeCashierId = prefs.getInt('active_cashier_id');
      _activeCashierName =
          prefs.getString('active_cashier_name') ?? 'Belum Ditentukan';
      _karyawanFuture = DatabaseHelper.instance.getAllKaryawan();
    });
  }

  Future<void> _setKasirAktif(Karyawan staf) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('active_cashier_id', staf.id!);
    await prefs.setString('active_cashier_name', staf.namaKaryawan);

    setState(() {
      _activeCashierId = staf.id;
      _activeCashierName = staf.namaKaryawan;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kasir aktif giliran saat ini: "${staf.namaKaryawan}"'),
        backgroundColor: warnaForestGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _konfirmasiHapusKaryawan(Karyawan staf) {
    // PROTEKSI: Tidak boleh menghapus kasir yang sedang aktif bertugas!
    if (staf.id == _activeCashierId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Karyawan "${staf.namaKaryawan}" sedang aktif bertugas! Ganti kasir aktif terlebih dahulu sebelum menghapus.',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: warnaCardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Hapus Karyawan?', style: TextStyle(color: warnaForestGreen)),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus staf "${staf.namaKaryawan}" (${staf.peran})? Data tidak dapat dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await DatabaseHelper.instance.deleteKaryawan(staf.id!);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Data staf "${staf.namaKaryawan}" telah dihapus!',
                  ),
                  backgroundColor: warnaAccentOrange,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              _muatData();
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(String peran) {
    Color bg;
    Color fg;
    if (peran == 'Manajer') {
      bg = warnaSoftOrange;
      fg = warnaAccentOrange;
    } else if (peran == 'Admin') {
      bg = Colors.blue.shade100;
      fg = Colors.blue.shade900;
    } else {
      bg = warnaSoftSage;
      fg = warnaForestGreen;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        peran,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        title: const Text(
          'Kelola Karyawan & Kasir',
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
          // 1. BANNER KASIR AKTIF ON-DUTY
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: warnaForestGreen,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: warnaAccentOrange.withValues(alpha: 0.7),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: warnaForestGreen.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: warnaCreamBg,
                  child: Icon(
                    Icons.verified_user_rounded,
                    color: warnaAccentOrange,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KASIR AKTIF BERJAGA SAAT INI',
                        style: TextStyle(
                          color: warnaCreamBg.withValues(alpha: 0.8),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _activeCashierName,
                        style: const TextStyle(
                          color: warnaCreamBg,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. DAFTAR KARYAWAN DARI DATABASE SQLITE
          Expanded(
            child: FutureBuilder<List<Karyawan>>(
              future: _karyawanFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: warnaForestGreen),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Terjadi kesalahan database: ${snapshot.error}',
                    ),
                  );
                }

                final daftarStaf = snapshot.data ?? [];
                if (daftarStaf.isEmpty) {
                  return const Center(
                    child: Text('Belum ada data karyawan terdaftar.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: daftarStaf.length,
                  itemBuilder: (context, index) {
                    final staf = daftarStaf[index];
                    final isActive = staf.id == _activeCashierId;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: warnaCardSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isActive
                              ? warnaAccentOrange
                              : warnaForestGreen.withValues(alpha: 0.15),
                          width: isActive ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: warnaForestGreen.withValues(alpha: 0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: isActive
                              ? warnaForestGreen
                              : warnaSoftSage,
                          foregroundColor: isActive
                              ? warnaCreamBg
                              : warnaForestGreen,
                          child: Text(
                            staf.namaKaryawan.isNotEmpty
                                ? staf.namaKaryawan[0].toUpperCase()
                                : '?',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                staf.namaKaryawan,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: warnaForestGreen,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildRoleBadge(staf.peran),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'PIN: ••••  |  ID: #${staf.id}',
                            style: TextStyle(
                              color: warnaForestGreen.withValues(alpha: 0.65),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Tombol Set Kasir Aktif
                            IconButton(
                              icon: Icon(
                                isActive
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: isActive
                                    ? warnaAccentOrange
                                    : Colors.grey,
                              ),
                              tooltip: isActive
                                  ? 'Kasir Aktif'
                                  : 'Set sebagai Kasir Aktif',
                              onPressed: () => _setKasirAktif(staf),
                            ),
                            // Tombol Edit Staf
                            IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: warnaForestGreen,
                              ),
                              tooltip: 'Edit Data',
                              onPressed: () async {
                                final refresh = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        FormKaryawanPage(karyawan: staf),
                                  ),
                                );
                                if (refresh == true) _muatData();
                              },
                            ),
                            // Tombol Hapus Staf
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: Colors.red.shade700,
                              ),
                              tooltip: 'Hapus Staf',
                              onPressed: () => _konfirmasiHapusKaryawan(staf),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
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
            MaterialPageRoute(builder: (context) => const FormKaryawanPage()),
          );
          if (refresh == true) _muatData();
        },
        backgroundColor: warnaAccentOrange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text(
          'Tambah Karyawan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
