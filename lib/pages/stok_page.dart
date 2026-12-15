import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/produk.dart';
import 'dashboard_page.dart';

class StokPage extends StatefulWidget {
  const StokPage({super.key});

  @override
  State<StokPage> createState() => _StokPageState();
}

class _StokPageState extends State<StokPage> {
  List<Produk> _daftarProduk = [];
  bool _isLoading = true;
  final ImagePicker _picker = ImagePicker();

  final List<String> _opsiKategori = ['Pokok', 'Bumbu', 'Instan'];
  final List<String> _opsiSatuan = [
    'kg',
    'liter',
    'pcs',
    'botol',
    'bungkus',
    'dus',
  ];

  @override
  void initState() {
    super.initState();
    _muatDataProduk();
  }

  Future<void> _muatDataProduk() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAllProduk();
    if (!mounted) return;
    setState(() {
      _daftarProduk = data;
      _isLoading = false;
    });
  }

  String _formatRupiah(double nominal) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(nominal);
  }

  int get _jumlahMenipis =>
      _daftarProduk.where((p) => p.statusStok == StatusStok.menipis).length;

  int get _jumlahHabis =>
      _daftarProduk.where((p) => p.statusStok == StatusStok.habis).length;

  Future<void> _ambilFotoProduk({
    required ImageSource sumber,
    required TextEditingController gambarController,
    required VoidCallback onUpdated,
  }) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: sumber,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 70,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final base64String = base64Encode(bytes);
      gambarController.text = 'data:image/jpeg;base64,$base64String';
      onUpdated();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sumber == ImageSource.camera
                ? 'Foto produk berhasil dijepret dari Kamera!'
                : 'Foto produk berhasil dipilih dari Galeri!',
          ),
          backgroundColor: warnaForestGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengakses kamera/galeri: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _bukaFormProduk({Produk? produkEdit}) {
    final isEdit = produkEdit != null;
    final formKey = GlobalKey<FormState>();

    final namaController = TextEditingController(text: produkEdit?.nama ?? '');
    final hargaController = TextEditingController(
      text: produkEdit != null ? produkEdit.harga.toInt().toString() : '',
    );
    final stokController = TextEditingController(
      text: produkEdit != null ? produkEdit.stok.toString() : '',
    );
    final diskonController = TextEditingController(
      text: produkEdit != null ? produkEdit.diskonPersen.toString() : '0',
    );
    final gambarController = TextEditingController(
      text: produkEdit?.gambar ?? '',
    );

    String kategoriTerpilih = produkEdit?.kategori ?? 'Pokok';
    String satuanTerpilih = _opsiSatuan.contains(produkEdit?.satuan)
        ? produkEdit!.satuan
        : 'kg';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: warnaCardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final previewPath = gambarController.text.trim();
            final isBase64 = previewPath.startsWith('data:image');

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
                          Text(
                            isEdit ? 'Edit Produk' : 'Tambah Produk Baru',
                            style: const TextStyle(
                              fontFamily: 'Palatino',
                              fontFamilyFallback: ['Georgia', 'Times New Roman'],
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: warnaForestGreen,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: warnaForestGreen,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: warnaForestGreen.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                height: 120,
                                width: double.infinity,
                                child: previewPath.isNotEmpty
                                    ? ThermalReceiptHelper.buildProductImage(
                                        previewPath,
                                        height: 120,
                                        width: double.infinity,
                                        fit: BoxFit.contain,
                                      )
                                    : Container(
                                        color: warnaSoftSage,
                                        alignment: Alignment.center,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                              Icons.add_a_photo_outlined,
                                              size: 32,
                                              color: warnaForestGreen,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Belum ada foto produk',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: warnaForestGreen
                                                    .withValues(alpha: 0.75),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: warnaForestGreen,
                                      foregroundColor: warnaCreamBg,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Jepret Kamera',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    onPressed: () => _ambilFotoProduk(
                                      sumber: ImageSource.camera,
                                      gambarController: gambarController,
                                      onUpdated: () => setModalState(() {}),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: warnaForestGreen,
                                      side: const BorderSide(
                                        color: warnaForestGreen,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.photo_library_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Pilih Galeri',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    onPressed: () => _ambilFotoProduk(
                                      sumber: ImageSource.gallery,
                                      gambarController: gambarController,
                                      onUpdated: () => setModalState(() {}),
                                    ),
                                  ),
                                ),
                                if (previewPath.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  IconButton(
                                    tooltip: 'Hapus Foto',
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: Colors.red.shade700,
                                    ),
                                    onPressed: () {
                                      gambarController.clear();
                                      setModalState(() {});
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: namaController,
                        decoration: InputDecoration(
                          labelText: 'Nama Produk',
                          hintText: 'Contoh: Tepung Terigu 1kg',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Nama produk wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: kategoriTerpilih,
                              decoration: InputDecoration(
                                labelText: 'Kategori',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _opsiKategori
                                  .map(
                                    (k) => DropdownMenuItem(
                                      value: k,
                                      child: Text(k),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() => kategoriTerpilih = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: satuanTerpilih,
                              decoration: InputDecoration(
                                labelText: 'Satuan',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _opsiSatuan
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() => satuanTerpilih = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: hargaController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Harga (Rp)',
                                hintText: '15000',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (val) {
                                final angka = double.tryParse(val ?? '');
                                if (angka == null || angka <= 0) {
                                  return 'Harga tidak valid';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: stokController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Jumlah Stok',
                                hintText: '25',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (val) {
                                final angka = int.tryParse(val ?? '');
                                if (angka == null || angka < 0) {
                                  return 'Stok minimal 0';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          SizedBox(
                            width: 110,
                            child: TextFormField(
                              controller: diskonController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Diskon (%)',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: gambarController,
                              readOnly: isBase64,
                              onChanged: (_) => setModalState(() {}),
                              decoration: InputDecoration(
                                labelText: isBase64
                                    ? 'Foto Kamera/Galeri Terlampir'
                                    : 'Asset / URL Foto (Opsional)',
                                hintText: 'assets/images/beras.jpg',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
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
                          label: Text(
                            isEdit ? 'Simpan Perubahan' : 'Simpan ke Database',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;

                            final produkBaru = Produk(
                              id: produkEdit?.id,
                              nama: namaController.text.trim(),
                              kategori: kategoriTerpilih,
                              harga: double.parse(hargaController.text.trim()),
                              stok: int.parse(stokController.text.trim()),
                              satuan: satuanTerpilih,
                              gambar: gambarController.text.trim().isEmpty
                                  ? null
                                  : gambarController.text.trim(),
                              diskonPersen:
                                  int.tryParse(diskonController.text.trim()) ??
                                  0,
                            );

                            if (isEdit) {
                              await DatabaseHelper.instance.updateProduk(
                                produkBaru,
                              );
                            } else {
                              await DatabaseHelper.instance.tambahProduk(
                                produkBaru,
                              );
                            }

                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            _muatDataProduk();

                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: warnaForestGreen,
                                content: Text(
                                  isEdit
                                      ? 'Produk berhasil diperbarui!'
                                      : 'Produk baru tersimpan di SQLite!',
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
      },
    );
  }

  Future<void> _konfirmasiHapus(Produk produk) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: warnaCardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Produk?',
          style: TextStyle(
            fontFamily: 'Georgia',
            color: warnaForestGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text('Yakin ingin menghapus "${produk.nama}" dari stok?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin == true && produk.id != null) {
      await DatabaseHelper.instance.hapusProduk(produk.id!);
      _muatDataProduk();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: warnaAccentOrange,
          content: Text('${produk.nama} dihapus dari database'),
        ),
      );
    }
  }

  Widget _buildRingkasanChip({
    required IconData icon,
    required String label,
    required String nilai,
    required Color warna,
    required Color latar,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: warnaCardSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: warna.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: latar,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 15, color: warna),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: warnaForestGreen.withValues(alpha: 0.7),
                    ),
                  ),
                  Text(
                    nilai,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: warna,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        backgroundColor: warnaHeaderBeige,
        foregroundColor: warnaForestGreen,
        elevation: 0,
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
                Icons.inventory_2_outlined,
                size: 20,
                color: warnaForestGreen,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Manajemen Stok',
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: warnaForestGreen.withValues(alpha: 0.15),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: warnaAccentOrange,
        foregroundColor: Colors.white,
        elevation: 3,
        onPressed: () => _bukaFormProduk(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: warnaForestGreen),
            )
          : _daftarProduk.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada data produk di database.',
                    style: TextStyle(color: warnaForestGreen),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                      child: Row(
                        children: [
                          _buildRingkasanChip(
                            icon: Icons.layers_outlined,
                            label: 'Total Produk',
                            nilai: '${_daftarProduk.length} Item',
                            warna: warnaForestGreen,
                            latar: warnaSoftSage,
                          ),
                          const SizedBox(width: 8),
                          _buildRingkasanChip(
                            icon: Icons.warning_amber_rounded,
                            label: 'Menipis',
                            nilai: '$_jumlahMenipis Item',
                            warna: warnaAccentOrange,
                            latar: warnaSoftOrange,
                          ),
                          const SizedBox(width: 8),
                          _buildRingkasanChip(
                            icon: Icons.remove_circle_outline,
                            label: 'Habis',
                            nilai: '$_jumlahHabis Item',
                            warna: Colors.red.shade700,
                            latar: Colors.red.shade50,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 104),
                        itemCount: _daftarProduk.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final produk = _daftarProduk[index];
                          final isHabis = produk.statusStok == StatusStok.habis;
                          final isMenipis =
                              produk.statusStok == StatusStok.menipis;

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: warnaCardSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isMenipis
                                    ? warnaAccentOrange.withValues(alpha: 0.45)
                                    : warnaForestGreen.withValues(alpha: 0.15),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: warnaForestGreen.withValues(
                                    alpha: 0.05,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: warnaForestGreen.withValues(
                                          alpha: 0.12,
                                        ),
                                      ),
                                    ),
                                    child: (produk.gambar != null &&
                                            produk.gambar!.trim().isNotEmpty)
                                        ? ThermalReceiptHelper
                                            .buildProductImage(
                                            produk.gambar,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.contain,
                                          )
                                        : Icon(
                                            produk.ikon,
                                            color: warnaForestGreen,
                                            size: 26,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              produk.nama,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: 'Georgia',
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14.5,
                                                color: warnaForestGreen,
                                              ),
                                            ),
                                          ),
                                          if (produk.diskonPersen > 0) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: warnaAccentOrange,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                '-${produk.diskonPersen}%',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${_formatRupiah(produk.hargaAkhir)}/${produk.satuan}  •  ${produk.kategori}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: warnaForestGreen.withValues(
                                            alpha: 0.78,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isHabis
                                              ? Colors.red.shade100
                                              : isMenipis
                                                  ? warnaSoftOrange
                                                  : warnaSoftSage,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          produk.labelStok,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: isHabis
                                                ? Colors.red.shade900
                                                : isMenipis
                                                    ? warnaAccentOrange
                                                    : warnaForestGreen,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  decoration: BoxDecoration(
                                    color:
                                        warnaSoftSage.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: IconButton(
                                    tooltip: 'Edit Produk',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.edit_rounded,
                                      size: 19,
                                      color: warnaForestGreen,
                                    ),
                                    onPressed: () =>
                                        _bukaFormProduk(produkEdit: produk),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: IconButton(
                                    tooltip: 'Hapus Produk',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 19,
                                      color: Colors.red.shade700,
                                    ),
                                    onPressed: () => _konfirmasiHapus(produk),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}