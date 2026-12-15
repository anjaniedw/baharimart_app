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
    final isCashierSet =
        _activeCashierName.trim().isNotEmpty &&
        _activeCashierName != 'Belum Ditentukan';

    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: warnaSoftSage,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: warnaForestGreen.withValues(alpha: 0.22),
                ),
              ),
              child: const Icon(
                Icons.storefront_outlined,
                size: 20,
                color: warnaForestGreen,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Profil & Pengaturan Toko',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Palatino',
                fontFamilyFallback: ['Georgia', 'Times New Roman'],
                fontWeight: FontWeight.w900,
                fontSize: 18.5,
                letterSpacing: 0.5,
                color: warnaForestGreen,
              ),
            ),
          ],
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // KARTU RINGKASAN KASIR BERTUGAS + TOMBOL KELOLA KARYAWAN
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: warnaCardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isCashierSet
                      ? warnaForestGreen.withValues(alpha: 0.18)
                      : warnaAccentOrange.withValues(alpha: 0.5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: warnaForestGreen.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor:
                        isCashierSet ? warnaForestGreen : warnaSoftOrange,
                    child: Icon(
                      Icons.storefront,
                      color: isCashierSet ? warnaCreamBg : warnaAccentOrange,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KASIR AKTIF SHIFT INI',
                          style: TextStyle(
                            color: warnaForestGreen.withValues(alpha: 0.65),
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _activeCashierName,
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontWeight: FontWeight.bold,
                            fontSize: 15.5,
                            color: isCashierSet
                                ? warnaForestGreen
                                : warnaAccentOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: warnaForestGreen,
                      backgroundColor: warnaCreamBg.withValues(alpha: 0.5),
                      side: const BorderSide(color: warnaForestGreen),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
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
                    label: const Text(
                      'Kelola',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // MENU MANAJEMEN DATA PELANGGAN & LOKASI GPS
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
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: const CircleAvatar(
                  radius: 20,
                  backgroundColor: warnaAccentOrange,
                  child: Icon(Icons.people_alt, color: Colors.white, size: 20),
                ),
                title: const Text(
                  'Data Pelanggan & Lokasi GPS',
                  style: TextStyle(
                    fontFamily: 'Georgia',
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
                    color: warnaForestGreen.withValues(alpha: 0.72),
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
            const SizedBox(height: 22),

            // FORM IDENTITAS USAHA (SHAREDPREFERENCES)
            const Text(
              'IDENTITAS USAHA & STRUK KASIR',
              style: TextStyle(
                fontFamily: 'Georgia',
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
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: warnaAccentOrange,
                    width: 1.5,
                  ),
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
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: warnaAccentOrange,
                    width: 1.5,
                  ),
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
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: warnaAccentOrange,
                    width: 1.5,
                  ),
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
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: warnaAccentOrange,
                    width: 1.5,
                  ),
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
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    warnaSoftSage,
                    warnaCardSurface,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: warnaForestGreen.withValues(alpha: 0.22),
                ),
                boxShadow: [
                  BoxShadow(
                    color: warnaForestGreen.withValues(alpha: 0.07),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: warnaForestGreen,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 17,
                            color: warnaCreamBg,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Filosofi BAHARI MART',
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: warnaForestGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: warnaCreamBg.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                        border: const Border(
                          left: BorderSide(
                            color: warnaAccentOrange,
                            width: 3.5,
                          ),
                        ),
                      ),
                      child: const Text(
                        '"Kebutuhan Lengkap, Belanja Praktis."',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: warnaForestGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'BAHARI MART memadukan kehangatan dan kedekatan toko sembako sehari-hari dengan pencatatan serta alur belanja yang cepat, rapi, dan modern.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: warnaForestGreen.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}