import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dashboard_page.dart';

class TokoPage extends StatefulWidget {
  const TokoPage({super.key});

  @override
  State<TokoPage> createState() => _TokoPageState();
}

class _TokoPageState extends State<TokoPage> {
  bool _isLoading = true;
  bool _tokoBuka = true;

  String _namaPemilik = 'Owner Bahari Mart';
  String _alamatToko = 'Jl. Bahari Raya No. 12, Banjarmasin';
  String _noTelepon = '0812-3456-7890';
  String _jamOperasional = '07.00 – 21.00 WITA';

  @override
  void initState() {
    super.initState();
    _muatProfilToko();
  }

  Future<void> _muatProfilToko() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _tokoBuka = prefs.getBool('toko_buka') ?? true;
      _namaPemilik = prefs.getString('nama_pemilik') ?? 'Owner Bahari Mart';
      _alamatToko =
          prefs.getString('alamat_toko') ??
          'Jl. Bahari Raya No. 12, Banjarmasin';
      _noTelepon = prefs.getString('no_telepon') ?? '0812-3456-7890';
      _jamOperasional =
          prefs.getString('jam_operasional') ?? '07.00 – 21.00 WITA';
      _isLoading = false;
    });
  }

  Future<void> _ubahStatusToko(bool nilaiBaru) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('toko_buka', nilaiBaru);
    if (!mounted) return;
    setState(() => _tokoBuka = nilaiBaru);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        backgroundColor: nilaiBaru ? warnaForestGreen : warnaAccentOrange,
        content: Text(
          nilaiBaru
              ? 'Status toko diubah menjadi BUKA'
              : 'Status toko diubah menjadi TUTUP',
        ),
      ),
    );
  }

  void _bukaFormEditProfil() {
    final formKey = GlobalKey<FormState>();
    final pemilikController = TextEditingController(text: _namaPemilik);
    final alamatController = TextEditingController(text: _alamatToko);
    final telpController = TextEditingController(text: _noTelepon);
    final jamController = TextEditingController(text: _jamOperasional);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: warnaCardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Edit Informasi Toko',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: warnaForestGreen,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: warnaForestGreen),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pemilikController,
                    decoration: InputDecoration(
                      labelText: 'Nama Pengelola / Pemilik',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Nama pengelola wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: alamatController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Alamat Lengkap Toko',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Alamat toko wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: telpController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Nomor Telepon / WhatsApp',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Nomor telepon wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: jamController,
                    decoration: InputDecoration(
                      labelText: 'Jam Operasional',
                      hintText: '07.00 – 21.00 WITA',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Jam operasional wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: warnaForestGreen,
                        foregroundColor: warnaCreamBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.save_rounded),
                      label: const Text(
                        'Simpan Profil Toko',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;

                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString(
                          'nama_pemilik',
                          pemilikController.text.trim(),
                        );
                        await prefs.setString(
                          'alamat_toko',
                          alamatController.text.trim(),
                        );
                        await prefs.setString(
                          'no_telepon',
                          telpController.text.trim(),
                        );
                        await prefs.setString(
                          'jam_operasional',
                          jamController.text.trim(),
                        );

                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _muatProfilToko();

                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: warnaForestGreen,
                            content: Text(
                              'Profil BAHARI MART berhasil disimpan!',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        backgroundColor: warnaHeaderBeige,
        foregroundColor: warnaForestGreen,
        elevation: 0,
        title: const Text(
          'Profil Toko',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: warnaForestGreen,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Edit Profil Toko',
              icon: const Icon(Icons.edit_note_rounded, size: 28),
              onPressed: _bukaFormEditProfil,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: warnaForestGreen.withValues(alpha: 0.15),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: warnaForestGreen),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // KARTU 1: Header Brand BAHARI MART & Tagline
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: warnaForestGreen,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: warnaAccentOrange.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: warnaCreamBg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: warnaAccentOrange,
                              width: 3,
                            ),
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            size: 40,
                            color: warnaForestGreen,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'BAHARI MART',
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                            color: warnaCreamBg,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: warnaAccentOrange,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '"Kebutuhan Lengkap, Belanja Praktis."',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // KARTU 2: Sakelar Status Operasional (Buka / Tutup)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: warnaCardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: warnaForestGreen.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _tokoBuka
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: _tokoBuka
                                  ? warnaForestGreen
                                  : Colors.red.shade700,
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Status Operasional Toko',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: warnaForestGreen,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  _tokoBuka
                                      ? 'Toko sedang BUKA melayani pelanggan'
                                      : 'Toko sedang TUTUP sementara',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: warnaForestGreen.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Switch(
                          value: _tokoBuka,
                          activeThumbColor: warnaCreamBg,
                          activeTrackColor: warnaForestGreen,
                          onChanged: _ubahStatusToko,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // KARTU 3: Detail Informasi Toko
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: warnaCardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: warnaForestGreen.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Informasi Toko',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: warnaForestGreen,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _bukaFormEditProfil,
                              icon: const Icon(
                                Icons.edit,
                                size: 16,
                                color: warnaAccentOrange,
                              ),
                              label: const Text(
                                'Ubah',
                                style: TextStyle(
                                  color: warnaAccentOrange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        _buildBarisInfo(
                          Icons.person_rounded,
                          'Pengelola',
                          _namaPemilik,
                        ),
                        const SizedBox(height: 12),
                        _buildBarisInfo(
                          Icons.location_on_rounded,
                          'Alamat',
                          _alamatToko,
                        ),
                        const SizedBox(height: 12),
                        _buildBarisInfo(
                          Icons.phone_rounded,
                          'Telepon / WA',
                          _noTelepon,
                        ),
                        const SizedBox(height: 12),
                        _buildBarisInfo(
                          Icons.access_time_filled_rounded,
                          'Jam Buka',
                          _jamOperasional,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // KARTU 4: Filosofi Nama BAHARI MART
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
                                fontSize: 14.5,
                                color: warnaForestGreen,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'BAHARI MART (Bahan Harian) hadir sebagai identitas layanan penyedia sembako dan kebutuhan harian masyarakat. Nama Bahari membawa kesan akrab, kuat, dan menyatu dengan kearifan lokal, dipadukan dengan kata Mart yang mencerminkan pengalaman belanja modern yang praktis, cepat, dan nyaman.',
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

  Widget _buildBarisInfo(IconData ikon, String label, String nilai) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: warnaSoftSage,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(ikon, size: 18, color: warnaForestGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: warnaForestGreen.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                nilai,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: warnaForestGreen,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}