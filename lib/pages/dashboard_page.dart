import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/produk.dart';
import 'kelola_pelanggan_page.dart';

// Palet Warna Brand BAHARI MART
const Color warnaForestGreen = Color(0xFF14532D);
const Color warnaAccentOrange = Color(0xFFEA580C);
const Color warnaCreamBg = Color(0xFFF3EFE6);
const Color warnaHeaderBeige = Color(0xFFE8DFCE);
const Color warnaCardSurface = Color(0xFFFAF8F5);
const Color warnaSoftSage = Color(0xFFE6EFE8);
const Color warnaSoftOrange = Color(0xFFFFEDD5);

class DashboardPage extends StatefulWidget {
  final VoidCallback? onBukaKasir;

  const DashboardPage({super.key, this.onBukaKasir});

  @override
  State<DashboardPage> createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage> {
  int _kategoriTerpilih = 0;
  String _kataKunci = '';
  final TextEditingController _searchController = TextEditingController();
  final List<String> _kategoriList = ['Semua', 'Pokok', 'Bumbu', 'Instan'];

  List<Produk> _daftarProdukDb = [];
  final Map<int, int> _qtyTerpilih = {};
  double _omzetHariIni = 0.0;
  int _jumlahTransaksiHariIni = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    muatDataProduk();
  }

  Future<void> muatDataProduk() async {
    final dataProduk = await DatabaseHelper.instance.getAllProduk();
    final ringkasanOmzet =
        await DatabaseHelper.instance.getRingkasanOmzetHariIni();
    if (!mounted) return;
    setState(() {
      _daftarProdukDb = dataProduk;
      final validIds = dataProduk.map((p) => p.id).whereType<int>().toSet();
      _qtyTerpilih.removeWhere((id, qty) {
        if (!validIds.contains(id)) return true;
        final produk = dataProduk.firstWhere((p) => p.id == id);
        return qty <= 0 || produk.stok <= 0;
      });
      for (final p in dataProduk) {
        if (p.id != null && (_qtyTerpilih[p.id!] ?? 0) > p.stok) {
          _qtyTerpilih[p.id!] = p.stok;
        }
      }
      _omzetHariIni =
          (ringkasanOmzet['total_omzet'] as num?)?.toDouble() ?? 0.0;
      _jumlahTransaksiHariIni =
          (ringkasanOmzet['total_transaksi'] as num?)?.toInt() ?? 0;
      _isLoading = false;
    });
  }

  int _keyProduk(Produk produk, int fallbackIndex) =>
      produk.id ?? -fallbackIndex;

  void _ubahQtyProduk(Produk produk, int fallbackIndex, int delta) {
    if (produk.stok <= 0) return;
    final key = _keyProduk(produk, fallbackIndex);
    final saatIni = _qtyTerpilih[key] ?? 0;
    final berikutnya = (saatIni + delta).clamp(0, produk.stok);

    setState(() {
      if (berikutnya == 0) {
        _qtyTerpilih.remove(key);
      } else {
        _qtyTerpilih[key] = berikutnya;
      }
    });

    if (delta > 0 && berikutnya > saatIni) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 950),
          behavior: SnackBarBehavior.floating,
          backgroundColor: warnaForestGreen,
          content: Text(
            '${produk.nama} ($berikutnya ${produk.satuan}) masuk pilihan transaksi',
          ),
        ),
      );
    }
  }

  int get _totalJenisItemTerpilih =>
      _qtyTerpilih.values.where((qty) => qty > 0).length;

  int get _totalKuantitasTerpilih =>
      _qtyTerpilih.values.fold(0, (sum, qty) => sum + qty);

  double get _estimasiSubtotalTerpilih {
    double total = 0;
    for (var i = 0; i < _daftarProdukDb.length; i++) {
      final p = _daftarProdukDb[i];
      final qty = _qtyTerpilih[_keyProduk(p, i)] ?? 0;
      if (qty > 0) {
        total += p.hargaAkhir * qty;
      }
    }
    return total;
  }

  Map<Produk, int> getPilihanProdukTerpilih() {
    final hasil = <Produk, int>{};
    for (var i = 0; i < _daftarProdukDb.length; i++) {
      final p = _daftarProdukDb[i];
      final qty = _qtyTerpilih[_keyProduk(p, i)] ?? 0;
      if (qty > 0 && p.stok > 0) {
        hasil[p] = qty.clamp(1, p.stok);
      }
    }
    return hasil;
  }

  void bersihkanPilihanTerpilih() {
    if (_qtyTerpilih.isEmpty) return;
    setState(() {
      _qtyTerpilih.clear();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatRupiah(double nominal) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(nominal);
  }

  int get _jumlahStokKritis => _daftarProdukDb
      .where(
        (p) =>
            p.statusStok == StatusStok.habis ||
            p.statusStok == StatusStok.menipis,
      )
      .length;

  void _tampilkanNotifikasiStok() {
    final habis = _daftarProdukDb
        .where((p) => p.statusStok == StatusStok.habis)
        .map((p) => p.nama)
        .toList();
    final menipis = _daftarProdukDb
        .where((p) => p.statusStok == StatusStok.menipis)
        .map((p) => p.nama)
        .toList();

    String pesan;
    if (habis.isEmpty && menipis.isEmpty) {
      pesan = 'Semua stok produk BAHARI MART dalam kondisi aman!';
    } else {
      final bagian = <String>[];
      if (habis.isNotEmpty) bagian.add('Habis: ${habis.join(", ")}');
      if (menipis.isNotEmpty) bagian.add('Menipis (<5): ${menipis.join(", ")}');
      pesan = bagian.join('  |  ');
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        behavior: SnackBarBehavior.floating,
        backgroundColor: (habis.isEmpty && menipis.isEmpty)
            ? warnaForestGreen
            : warnaAccentOrange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listTampil = _daftarProdukDb.where((p) {
      final cocokKategori = _kategoriTerpilih == 0 ||
          p.kategori == _kategoriList[_kategoriTerpilih];
      final cocokCari = _kataKunci.isEmpty ||
          p.nama.toLowerCase().contains(_kataKunci.toLowerCase());
      return cocokKategori && cocokCari;
    }).toList();

    final stokKritis = _jumlahStokKritis;
    final adaPilihan = _totalKuantitasTerpilih > 0;

    return Scaffold(
      backgroundColor: warnaCreamBg,
      appBar: AppBar(
        backgroundColor: warnaHeaderBeige,
        foregroundColor: warnaForestGreen,
        elevation: 0,
        toolbarHeight: 68,
        centerTitle: false,
        titleSpacing: 14,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: warnaForestGreen.withValues(alpha: 0.15),
          ),
        ),
        // HEADER ATAS DENGAN LOGO + TIPOGRAFI ESTETIK BAHARI MART
        title: Row(
          children: [
            ClipRect(
              child: Align(
                alignment: Alignment.center,
                heightFactor: 0.46,
                child: SizedBox(
                  width: 96,
                  child: Image.asset(
                    'assets/images/logo_bahari.jpg',
                    fit: BoxFit.contain,
                    color: warnaHeaderBeige,
                    colorBlendMode: BlendMode.multiply,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.storefront_rounded,
                      color: warnaForestGreen,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              height: 30,
              width: 1.5,
              decoration: BoxDecoration(
                color: warnaAccentOrange.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: const TextSpan(
                      style: TextStyle(
                        fontFamily: 'Palatino',
                        fontFamilyFallback: ['Georgia', 'Times New Roman'],
                        fontStyle: FontStyle.italic,
                        fontSize: 18.5,
                        height: 1.1,
                      ),
                      children: [
                        TextSpan(
                          text: 'BAHARI ',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.0,
                            color: warnaForestGreen,
                          ),
                        ),
                        TextSpan(
                          text: 'MART',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.4,
                            color: warnaAccentOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Bahan Harian Lengkap & Praktis',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontStyle: FontStyle.italic,
                      fontSize: 10.5,
                      letterSpacing: 0.4,
                      fontWeight: FontWeight.w600,
                      color: warnaForestGreen.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: warnaCardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: warnaForestGreen.withValues(alpha: 0.15),
                    ),
                  ),
                  child: IconButton(
                    tooltip: 'Peringatan Stok',
                    icon: const Icon(
                      Icons.notifications_outlined,
                      color: warnaForestGreen,
                    ),
                    onPressed: _tampilkanNotifikasiStok,
                  ),
                ),
                if (stokKritis > 0)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: warnaAccentOrange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$stokKritis',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: warnaForestGreen,
              onRefresh: muatDataProduk,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        // BLOK 1: Banner Omzet Real-Time dari SQLite
                        Container(
                          margin: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [warnaForestGreen, Color(0xFF1B6B3B)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: warnaAccentOrange.withValues(alpha: 0.65),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: warnaForestGreen.withValues(alpha: 0.22),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.payments_outlined,
                                          size: 14,
                                          color: warnaCreamBg.withValues(
                                            alpha: 0.85,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Total Penjualan Hari Ini',
                                          style: TextStyle(
                                            color: warnaCreamBg.withValues(
                                              alpha: 0.85,
                                            ),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatRupiah(_omzetHariIni),
                                      style: const TextStyle(
                                        color: warnaCreamBg,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: warnaAccentOrange,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.15,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.receipt_long_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$_jumlahTransaksiHariIni Faktur',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // BLOK 1B: Ringkasan Cepat & Akses Member GPS
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                          child: Row(
                            children: [
                              _buildMiniStatCard(
                                icon: Icons.inventory_2_outlined,
                                label: 'Katalog',
                                nilai: '${_daftarProdukDb.length} Item',
                                warnaIkon: warnaForestGreen,
                              ),
                              const SizedBox(width: 8),
                              _buildMiniStatCard(
                                icon: Icons.warning_amber_rounded,
                                label: 'Stok Kritis',
                                nilai: '$stokKritis Item',
                                warnaIkon: stokKritis > 0
                                    ? warnaAccentOrange
                                    : warnaForestGreen,
                                onTap: _tampilkanNotifikasiStok,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: InkWell(
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const KelolaPelangganPage(),
                                      ),
                                    );
                                    muatDataProduk();
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: warnaCardSurface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: warnaForestGreen.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: warnaSoftOrange,
                                          child: Icon(
                                            Icons.location_on_outlined,
                                            size: 16,
                                            color: warnaAccentOrange,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Member & GPS',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: warnaForestGreen,
                                                ),
                                              ),
                                              Text(
                                                'Kelola Pelanggan',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  color: warnaAccentOrange,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 18,
                                          color: warnaForestGreen,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // BLOK 2: Kolom Pencarian Cepat
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (value) {
                              setState(() {
                                _kataKunci = value;
                              });
                            },
                            decoration: InputDecoration(
                              hintText: 'Cari produk',
                              hintStyle: TextStyle(
                                color: warnaForestGreen.withValues(alpha: 0.5),
                                fontSize: 13,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: warnaForestGreen,
                              ),
                              suffixIcon: _kataKunci.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _kataKunci = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: warnaCardSurface,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 0,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: warnaForestGreen.withValues(
                                    alpha: 0.2,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: warnaAccentOrange,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // BLOK 3: Filter Kategori
                        SizedBox(
                          height: 38,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            itemCount: _kategoriList.length,
                            itemBuilder: (context, index) {
                              final isSelected = _kategoriTerpilih == index;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(_kategoriList[index]),
                                  selected: isSelected,
                                  backgroundColor: warnaCardSurface,
                                  selectedColor: warnaForestGreen,
                                  checkmarkColor: warnaCreamBg,
                                  side: BorderSide(
                                    color: isSelected
                                        ? warnaForestGreen
                                        : warnaForestGreen.withValues(
                                            alpha: 0.2,
                                          ),
                                  ),
                                  labelStyle: TextStyle(
                                    color: isSelected
                                        ? warnaCreamBg
                                        : warnaForestGreen,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                  onSelected: (val) {
                                    setState(() {
                                      _kategoriTerpilih = index;
                                    });
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),

                  // BLOK 4: Grid Katalog Responsif dari SQLite
                  if (_isLoading)
                    const SliverFillRemaining(
                      child: Center(
                        child: CircularProgressIndicator(
                          color: warnaForestGreen,
                        ),
                      ),
                    )
                  else if (listTampil.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 48,
                              color: warnaForestGreen.withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Produk tidak ditemukan',
                              style: TextStyle(
                                color: warnaForestGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        6,
                        14,
                        adaPilihan ? 88 : 24,
                      ),
                      sliver: SliverLayoutBuilder(
                        builder: (context, constraints) {
                          int jumlahKolom = 2;
                          if (constraints.crossAxisExtent >= 1100) {
                            jumlahKolom = 5;
                          } else if (constraints.crossAxisExtent >= 800) {
                            jumlahKolom = 4;
                          } else if (constraints.crossAxisExtent >= 550) {
                            jumlahKolom = 3;
                          }

                          return SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: jumlahKolom,
                              mainAxisExtent: 255,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final produk = listTampil[index];
                                final key = _keyProduk(produk, index);
                                final qty = _qtyTerpilih[key] ?? 0;

                                return _KartuProdukInteraktif(
                                  produk: produk,
                                  qtyTerpilih: qty,
                                  hargaFormatted: _formatRupiah(
                                    produk.hargaAkhir,
                                  ),
                                  hargaAsliFormatted: _formatRupiah(
                                    produk.harga,
                                  ),
                                  onTambahTap: () =>
                                      _ubahQtyProduk(produk, index, 1),
                                  onKurangTap: () =>
                                      _ubahQtyProduk(produk, index, -1),
                                );
                              },
                              childCount: listTampil.length,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (adaPilihan)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: BoxDecoration(
                color: warnaCardSurface,
                border: Border(
                  top: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.16),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: warnaForestGreen.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: warnaSoftOrange,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.shopping_bag_rounded,
                      color: warnaAccentOrange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_totalJenisItemTerpilih produk ($_totalKuantitasTerpilih item)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Georgia',
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: warnaForestGreen,
                          ),
                        ),
                        Text(
                          'Estimasi ${_formatRupiah(_estimasiSubtotalTerpilih)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: warnaAccentOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _qtyTerpilih.clear()),
                    child: Text(
                      'Reset',
                      style: TextStyle(
                        color: warnaForestGreen.withValues(alpha: 0.75),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: warnaAccentOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.point_of_sale_rounded, size: 17),
                    label: const Text(
                      'Ke Kasir',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () {
                      if (widget.onBukaKasir != null) {
                        widget.onBukaKasir!();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: warnaForestGreen,
                            content: Text(
                              'Buka tab Kasir di navigasi bawah untuk memproses transaksi.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard({
    required IconData icon,
    required String label,
    required String nilai,
    required Color warnaIkon,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: warnaCardSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: warnaForestGreen.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 14, color: warnaIkon),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: warnaForestGreen.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                nilai,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: warnaIkon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KartuProdukInteraktif extends StatefulWidget {
  final Produk produk;
  final int qtyTerpilih;
  final String hargaFormatted;
  final String hargaAsliFormatted;
  final VoidCallback onTambahTap;
  final VoidCallback onKurangTap;

  const _KartuProdukInteraktif({
    required this.produk,
    required this.qtyTerpilih,
    required this.hargaFormatted,
    required this.hargaAsliFormatted,
    required this.onTambahTap,
    required this.onKurangTap,
  });

  @override
  State<_KartuProdukInteraktif> createState() => _KartuProdukInteraktifState();
}

class _KartuProdukInteraktifState extends State<_KartuProdukInteraktif> {
  bool _isHovered = false;
  bool _isPressed = false;

  bool get _sedangNgambang =>
      _isHovered || _isPressed || widget.qtyTerpilih > 0;

  Widget _buildBadgeStok(Produk produk) {
    Color latar;
    Color teks;
    String label;

    switch (produk.statusStok) {
      case StatusStok.habis:
        latar = Colors.red.shade100;
        teks = Colors.red.shade900;
        label = 'Habis';
        break;
      case StatusStok.menipis:
        latar = warnaSoftOrange;
        teks = warnaAccentOrange;
        label = 'Menipis (${produk.stok})';
        break;
      case StatusStok.aman:
        latar = warnaSoftSage;
        teks = warnaForestGreen;
        label = 'Aman (${produk.stok})';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: teks,
        ),
      ),
    );
  }

  Widget _buildFallbackIkon(Produk produk) {
    return Container(
      color: warnaSoftSage,
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: warnaCardSurface,
          shape: BoxShape.circle,
          border: Border.all(
            color: warnaForestGreen.withValues(alpha: 0.15),
            width: 1.5,
          ),
        ),
        child: Icon(
          produk.ikon,
          size: 36,
          color: warnaForestGreen,
        ),
      ),
    );
  }

  Widget _buildGambarProduk(Produk produk) {
    final isHabis = produk.statusStok == StatusStok.habis;

    Widget kontenVisual;
    if (produk.gambar != null && produk.gambar!.trim().isNotEmpty) {
      kontenVisual = Container(
        color: Colors.white,
        padding: const EdgeInsets.all(8),
        width: double.infinity,
        height: double.infinity,
        child: ThermalReceiptHelper.buildProductImage(
          produk.gambar,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.contain,
        ),
      );
    } else {
      kontenVisual = _buildFallbackIkon(produk);
    }

    if (!isHabis) return kontenVisual;

    return ColorFiltered(
      colorFilter: const ColorFilter.mode(
        Colors.grey,
        BlendMode.saturation,
      ),
      child: Opacity(opacity: 0.65, child: kontenVisual),
    );
  }

  @override
  Widget build(BuildContext context) {
    final produk = widget.produk;
    final isHabis = produk.statusStok == StatusStok.habis;
    final bisaTambah = !isHabis && widget.qtyTerpilih < produk.stok;

    return MouseRegion(
      cursor: isHabis ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: bisaTambah ? widget.onTambahTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          transform: Matrix4.identity()
            ..translateByDouble(
              0.0,
              _sedangNgambang ? -7.0 : 0.0,
              0.0,
              1.0,
            )
            ..scaleByDouble(
              _sedangNgambang ? 1.02 : 1.0,
              _sedangNgambang ? 1.02 : 1.0,
              1.0,
              1.0,
            ),
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            color: warnaCardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.qtyTerpilih > 0
                  ? warnaForestGreen
                  : (_sedangNgambang
                      ? warnaAccentOrange
                      : warnaForestGreen.withValues(alpha: 0.14)),
              width: (widget.qtyTerpilih > 0 || _sedangNgambang) ? 1.8 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: warnaForestGreen.withValues(
                  alpha: _sedangNgambang ? 0.25 : 0.08,
                ),
                blurRadius: _sedangNgambang ? 18 : 6,
                spreadRadius: _sedangNgambang ? 1 : 0,
                offset: Offset(0, _sedangNgambang ? 10 : 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      _buildGambarProduk(produk),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: warnaForestGreen.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            produk.kategori,
                            style: const TextStyle(
                              color: warnaCreamBg,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (produk.diskonPersen > 0)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: warnaAccentOrange,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'HEMAT ${produk.diskonPersen}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: warnaForestGreen.withValues(alpha: 0.08),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              produk.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: warnaForestGreen,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _buildBadgeStok(produk),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (produk.diskonPersen > 0)
                                    Text(
                                      widget.hargaAsliFormatted,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey.shade600,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  Text(
                                    '${widget.hargaFormatted}/${produk.satuan}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: warnaForestGreen,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (widget.qtyTerpilih > 0)
                              Container(
                                decoration: BoxDecoration(
                                  color: warnaForestGreen,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: widget.onKurangTap,
                                      borderRadius: BorderRadius.circular(10),
                                      child: const Padding(
                                        padding: EdgeInsets.all(5),
                                        child: Icon(
                                          Icons.remove_rounded,
                                          color: warnaCreamBg,
                                          size: 15,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Text(
                                        '${widget.qtyTerpilih}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap:
                                          bisaTambah ? widget.onTambahTap : null,
                                      borderRadius: BorderRadius.circular(10),
                                      child: Padding(
                                        padding: const EdgeInsets.all(5),
                                        child: Icon(
                                          Icons.add_rounded,
                                          color: bisaTambah
                                              ? warnaCreamBg
                                              : warnaCreamBg.withValues(
                                                  alpha: 0.35,
                                                ),
                                          size: 15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              InkWell(
                                onTap: bisaTambah ? widget.onTambahTap : null,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isHabis
                                        ? Colors.grey.shade300
                                        : warnaAccentOrange,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.add_rounded,
                                    color: isHabis
                                        ? Colors.grey.shade500
                                        : Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}