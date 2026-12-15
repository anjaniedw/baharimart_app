import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../database/database_helper.dart';
import '../models/karyawan.dart';
import 'dashboard_page.dart';

class FormKaryawanPage extends StatefulWidget {
  final Karyawan? karyawan;

  const FormKaryawanPage({super.key, this.karyawan});

  @override
  State<FormKaryawanPage> createState() => _FormKaryawanPageState();
}

class _FormKaryawanPageState extends State<FormKaryawanPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _pinController = TextEditingController();

  String _peranTerpilih = 'Kasir';
  final List<String> _daftarPeran = ['Kasir', 'Admin', 'Manajer'];

  bool _sedangMenyimpan = false;

  bool get _isEditMode => widget.karyawan != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      _namaController.text = widget.karyawan!.namaKaryawan;
      _pinController.text = widget.karyawan!.pin;
      if (_daftarPeran.contains(widget.karyawan!.peran)) {
        _peranTerpilih = widget.karyawan!.peran;
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _simpanKaryawan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _sedangMenyimpan = true);

    try {
      final dataKaryawan = Karyawan(
        id: _isEditMode ? widget.karyawan!.id : null,
        namaKaryawan: _namaController.text.trim(),
        pin: _pinController.text.trim(),
        peran: _peranTerpilih,
      );

      if (_isEditMode) {
        await DatabaseHelper.instance.updateKaryawan(dataKaryawan);
      } else {
        await DatabaseHelper.instance.insertKaryawan(dataKaryawan);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Data staf "${dataKaryawan.namaKaryawan}" berhasil diperbarui!'
                : 'Staf baru "${dataKaryawan.namaKaryawan}" berhasil ditambahkan!',
          ),
          backgroundColor: warnaForestGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan database: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Data Karyawan' : 'Tambah Staf Kasir Baru',
          style: const TextStyle(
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
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner Informasi Otorisasi
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: warnaSoftSage,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: warnaForestGreen.withValues(alpha: 0.25),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.badge_outlined,
                      color: warnaForestGreen,
                      size: 28,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Setiap staf BAHARI MART memiliki PIN 4 digit untuk otorisasi shift penjualan kasir.',
                        style: TextStyle(
                          color: warnaForestGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 1. Input Nama Lengkap Karyawan
              TextFormField(
                controller: _namaController,
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap Karyawan',
                  hintText: 'Contoh: Siti Rahmah',
                  prefixIcon: const Icon(
                    Icons.person_outline,
                    color: warnaForestGreen,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: warnaCardSurface,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama karyawan wajib diisi!';
                  }
                  if (val.trim().length < 3) {
                    return 'Nama karyawan minimal 3 karakter!';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 2. Input PIN Keamanan 4 Digit
              TextFormField(
                controller: _pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: InputDecoration(
                  labelText: 'PIN Kasir (4 Digit Angka)',
                  hintText: 'Contoh: 1234',
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: warnaForestGreen,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: warnaCardSurface,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'PIN kasir wajib diisi!';
                  }
                  if (val.trim().length != 4) {
                    return 'PIN kasir harus tepat 4 digit angka!';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 3. Dropdown Peran / Jabatan
              DropdownButtonFormField<String>(
                initialValue: _peranTerpilih,
                decoration: InputDecoration(
                  labelText: 'Peran / Jabatan Toko',
                  prefixIcon: const Icon(
                    Icons.work_outline,
                    color: warnaForestGreen,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: warnaCardSurface,
                ),
                items: _daftarPeran.map((peran) {
                  return DropdownMenuItem<String>(
                    value: peran,
                    child: Text(peran),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _peranTerpilih = val);
                },
              ),
              const SizedBox(height: 28),

              // 4. Tombol Simpan Data Karyawan
              ElevatedButton.icon(
                onPressed: _sedangMenyimpan ? null : _simpanKaryawan,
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
                    : Icon(
                        _isEditMode
                            ? Icons.check_circle_outline
                            : Icons.save_outlined,
                      ),
                label: Text(
                  _sedangMenyimpan
                      ? 'Menyimpan Data...'
                      : (_isEditMode
                            ? 'Perbarui Data Karyawan'
                            : 'Simpan Karyawan Baru'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
