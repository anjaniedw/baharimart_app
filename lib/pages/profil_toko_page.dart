import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import 'dashboard_page.dart';
import 'kelola_karyawan_page.dart';
import 'kelola_pelanggan_page.dart';

class ProfilTokoPage extends StatefulWidget {
  const ProfilTokoPage({super.key});

  @override
  State<ProfilTokoPage> createState() => ProfilTokoPageState();
}

class ProfilTokoPageState extends State<ProfilTokoPage> {
  final _namaTokoController = TextEditingController();
  final _alamatController = TextEditingController();
  final _noWaController = TextEditingController();
  final _footerController = TextEditingController();

  bool _sedangMenyimpan = false;
  String _activeCashierName = 'Belum Ditentukan';
  int _jumlahPelanggan = 0;

  @override
  void initState() {
    super.initState();
    _muatProfilToko();
  }

  @override
  void dispose() {
    _namaTokoController.dispose();
    _alamatController.dispose();
    _noWaController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  Future<void> _muatProfilToko() async {
    final prefs = await SharedPreferences.getInstance();
    final totalMember = await DatabaseHelper.instance.countPelanggan();
    if (!mounted) return;
    setState(() {
      _namaTokoController.text = prefs.getString('nama_toko') ?? 'BAHARI MART';
      _alamatController.text =
          prefs.getString('alamat_toko') ??
          'Jl. Brigjend H. Hasan Basry, Banjarmasin';
      _noWaController.text = prefs.getString('no_wa') ?? '081234567890';
      _footerController.text =
          prefs.getString('footer_struk') ??
          'Kebutuhan Lengkap, Belanja Praktis. Terima Kasih Atas Kunjungan Anda!';
      _activeCashierName =
          prefs.getString('active_cashier_name') ?? 'Belum Ditentukan';
      _jumlahPelanggan = totalMember;
    });
  }

  Future<void> _simpanProfilToko() async {
    setState(() => _sedangMenyimpan = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nama_toko', _namaTokoController.text.trim());
    await prefs.setString('alamat_toko', _alamatController.text.trim());
    await prefs.setString('no_wa', _noWaController.text.trim());
    await prefs.setString('footer_struk', _footerController.text.trim());

    if (!mounted) return;
    setState(() => _sedangMenyimpan = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Identitas BAHARI MART berhasil diperbarui!'),
        backgroundColor: warnaForestGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        title: const Text(
          'Profil & Pengaturan Toko',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // KARTU RINGKASAN KASIR BERTUGAS + TOMBOL KELOLA KARYAWAN
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warnaCardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: warnaForestGreen.withValues(alpha: 0.18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: warnaForestGreen.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: warnaForestGreen,
                    child: Icon(
                      Icons.storefront,
                      color: warnaCreamBg,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KASIR AKTIF SHIFT INI',
                          style: TextStyle(
                            color: warnaForestGreen.withValues(alpha: 0.65),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _activeCashierName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: warnaForestGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: warnaForestGreen,
                      side: const BorderSide(color: warnaForestGreen),
                    ),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const KelolaKaryawanPage(),
                        ),
                      );
                      _muatProfilToko();
                    },
                    icon: const Icon(Icons.people_outline, size: 16),
                    label: const Text('Kelola'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // MENU MANAJEMEN DATA PELANGGAN & LOKASI GPS (MODUL M13 + TANTANGAN 3)
            Container(
              decoration: BoxDecoration(
                color: warnaCardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: warnaForestGreen.withValues(alpha: 0.18),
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
                leading: const CircleAvatar(
                  radius: 20,
                  backgroundColor: warnaAccentOrange,
                  child: Icon(Icons.people_alt, color: Colors.white, size: 20),
                ),
                title: const Text(
                  'Data Pelanggan & Lokasi GPS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: warnaForestGreen,
                  ),
                ),
                subtitle: Text(
                  '$_jumlahPelanggan Member Pelanggan Terdaftar',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: warnaForestGreen.withValues(alpha: 0.7),
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: warnaForestGreen,
                ),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const KelolaPelangganPage(),
                    ),
                  );
                  _muatProfilToko();
                },
              ),
            ),
            const SizedBox(height: 20),

            // FORM IDENTITAS USAHA (SHAREDPREFERENCES)
            const Text(
              'IDENTITAS USAHA & STRUK KASIR',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: warnaForestGreen,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),

            // 1. Nama Toko
            TextFormField(
              controller: _namaTokoController,
              decoration: InputDecoration(
                labelText: 'Nama Toko / Usaha',
                prefixIcon: const Icon(Icons.store, color: warnaForestGreen),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: warnaCardSurface,
              ),
            ),
            const SizedBox(height: 14),

            // 2. Alamat Toko
            TextFormField(
              controller: _alamatController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Alamat Toko',
                prefixIcon: const Icon(
                  Icons.location_on_outlined,
                  color: warnaForestGreen,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: warnaCardSurface,
              ),
            ),
            const SizedBox(height: 14),

            // 3. Kontak WhatsApp / Telepon
            TextFormField(
              controller: _noWaController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Nomor WhatsApp / Kontak Toko',
                prefixIcon: const Icon(
                  Icons.phone_outlined,
                  color: warnaForestGreen,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: warnaCardSurface,
              ),
            ),
            const SizedBox(height: 14),

            // 4. Catatan Kaki Struk (Footer Nota)
            TextFormField(
              controller: _footerController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Catatan Kaki Struk (Footer Nota)',
                hintText: 'Contoh: Kebutuhan Lengkap, Belanja Praktis.',
                prefixIcon: const Icon(
                  Icons.receipt_outlined,
                  color: warnaForestGreen,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: warnaCardSurface,
              ),
            ),
            const SizedBox(height: 20),

            // Tombol Simpan Pengaturan
            ElevatedButton.icon(
              onPressed: _sedangMenyimpan ? null : _simpanProfilToko,
              style: ElevatedButton.styleFrom(
                backgroundColor: warnaForestGreen,
                foregroundColor: warnaCreamBg,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _sedangMenyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: warnaCreamBg,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(
                _sedangMenyimpan
                    ? 'Menyimpan Pengaturan...'
                    : 'Simpan Profil Toko',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // KARTU FILOSOFI BRAND BAHARI MART
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warnaSoftSage,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: warnaForestGreen.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: warnaForestGreen,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Filosofi BAHARI MART',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: warnaForestGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'BAHARI MART memadukan kedekatan nilai toko tradisional dengan kemudahan berbelanja secara modern. Tagline: "Kebutuhan Lengkap, Belanja Praktis."',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: warnaForestGreen.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}