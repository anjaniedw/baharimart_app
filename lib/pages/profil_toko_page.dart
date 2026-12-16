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
  static const List<String> _defaultAnggotaKelompok = [
    'Anjani Dwi',
    'Anggota Kelompok 2',
    'Anggota Kelompok 3',
  ];

  final _namaTokoController = TextEditingController();
  final _alamatController = TextEditingController();
  final _noWaController = TextEditingController();
  final _footerController = TextEditingController();

  bool _sedangMenyimpan = false;
  String _activeCashierName = 'Belum Ditentukan';
  int _jumlahPelanggan = 0;
  List<String> _anggotaKelompok = List<String>.from(_defaultAnggotaKelompok);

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
    final tersimpan = prefs.getStringList('anggota_kelompok_baharimart');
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
      if (tersimpan != null && tersimpan.isNotEmpty) {
        _anggotaKelompok = tersimpan;
      }
    });
  }

  Future<void> _simpanProfilToko() async {
    setState(() => _sedangMenyimpan = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nama_toko', _namaTokoController.text.trim());
    await prefs.setString('alamat_toko', _alamatController.text.trim());
    await prefs.setString('no_wa', _noWaController.text.trim());
    await prefs.setString('footer_struk', _footerController.text.trim());
    await prefs.setStringList('anggota_kelompok_baharimart', _anggotaKelompok);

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

  Future<void> _editAnggotaKelompok() async {
    final teksController = TextEditingController(
      text: _anggotaKelompok.join('\n'),
    );

    final hasil = await showDialog<List<String>>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: warnaCardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Anggota Kelompok',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: warnaForestGreen,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tulis satu nama per baris:',
                style: TextStyle(
                  fontSize: 12,
                  color: warnaForestGreen.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: teksController,
                maxLines: 5,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: warnaCreamBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: warnaForestGreen,
                foregroundColor: warnaCreamBg,
              ),
              onPressed: () {
                final daftar = teksController.text
                    .split('\n')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                Navigator.pop(ctx, daftar);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    teksController.dispose();

    if (hasil != null && hasil.isNotEmpty && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('anggota_kelompok_baharimart', hasil);
      if (!mounted) return;
      setState(() => _anggotaKelompok = hasil);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCashierSet =
        _activeCashierName.trim().isNotEmpty &&
        _activeCashierName != 'Belum Ditentukan';
    final alamatTampil = _alamatController.text.trim().isEmpty
        ? 'Jl. Brigjend H. Hasan Basry, Banjarmasin'
        : _alamatController.text.trim();
    final waTampil = _noWaController.text.trim().isEmpty
        ? '081234567890'
        : _noWaController.text.trim();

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
              onChanged: (_) => setState(() {}),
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
              onChanged: (_) => setState(() {}),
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
              onChanged: (_) => setState(() {}),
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

            // KARTU INFORMASI LANJUTAN, LOKASI & ANGGOTA KELOMPOK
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
                        const Expanded(
                          child: Text(
                            'Filosofi & Informasi BAHARI MART',
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: warnaForestGreen,
                            ),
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
                    const Divider(height: 22),

                    // INFORMASI LOKASI & KONTAK
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 17,
                          color: warnaAccentOrange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Lokasi Toko',
                                style: TextStyle(
                                  fontFamily: 'Georgia',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: warnaForestGreen,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                alamatTampil,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: warnaForestGreen.withValues(
                                    alpha: 0.82,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Kontak / WA: $waTampil',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: warnaForestGreen.withValues(
                                    alpha: 0.75,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 22),

                    // ANGGOTA KELOMPOK
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.groups_rounded,
                              size: 17,
                              color: warnaForestGreen,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Anggota Kelompok',
                              style: TextStyle(
                                fontFamily: 'Georgia',
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                                color: warnaForestGreen,
                              ),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: warnaAccentOrange,
                          ),
                          onPressed: _editAnggotaKelompok,
                          icon: const Icon(Icons.edit_outlined, size: 14),
                          label: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _anggotaKelompok.map((nama) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: warnaCreamBg.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: warnaForestGreen.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.person_outline,
                                size: 14,
                                color: warnaForestGreen,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                nama,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: warnaForestGreen,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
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