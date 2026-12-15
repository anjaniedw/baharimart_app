import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database/database_helper.dart';
import '../models/cart_item.dart';
import '../models/pelanggan.dart';
import '../models/produk.dart';
import '../models/transaksi.dart';
import 'dashboard_page.dart';

class TransaksiPosPage extends StatefulWidget {
  const TransaksiPosPage({super.key});

  @override
  State<TransaksiPosPage> createState() => TransaksiPosPageState();
}

class TransaksiPosPageState extends State<TransaksiPosPage> {
  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Data Sesi Kasir & Pelanggan
  int _activeCashierId = 1;
  String _activeCashierName = 'Ahmad Kasir';
  List<Pelanggan> _daftarPelanggan = [];
  Pelanggan? _pelangganTerpilih;

  // Filter Kategori & Pencarian BAHARI MART
  int _kategoriTerpilih = 0;
  final List<String> _kategoriList = ['Semua', 'Pokok', 'Bumbu', 'Instan'];
  final _searchController = TextEditingController();
  String _keywordPencarian = '';

  // Data Produk dari SQLite
  late Future<List<Produk>> _produkFuture;

  // State Keranjang Belanja Dinamis (In-Memory Cart State)
  final Map<int, CartItem> _cart = {};

  int get _totalItemCart =>
      _cart.values.fold(0, (sum, item) => sum + item.kuantiti);

  double get _totalBelanjaCart =>
      _cart.values.fold(0.0, (sum, item) => sum + item.subtotal);

  @override
  void initState() {
    super.initState();
    muatSesiKasirDanPelanggan();
    muatKatalogProduk();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> muatSesiKasirDanPelanggan() async {
    final prefs = await SharedPreferences.getInstance();
    final pelangganList = await DatabaseHelper.instance.getAllPelanggan();
    if (!mounted) return;
    setState(() {
      _activeCashierId = prefs.getInt('active_cashier_id') ?? 1;
      _activeCashierName =
          prefs.getString('active_cashier_name') ?? 'Ahmad Kasir';
      _daftarPelanggan = pelangganList;
      if (_pelangganTerpilih != null) {
        final match = pelangganList
            .where((p) => p.id == _pelangganTerpilih!.id)
            .toList();
        _pelangganTerpilih = match.isNotEmpty ? match.first : null;
      }
    });
  }

  void muatKatalogProduk() {
    setState(() {
      if (_keywordPencarian.isNotEmpty) {
        _produkFuture = DatabaseHelper.instance.searchProduk(_keywordPencarian);
      } else {
        _produkFuture = DatabaseHelper.instance.getProdukByKategori(
          _kategoriList[_kategoriTerpilih],
        );
      }
    });
  }

  void tambahKeCart(Produk produk) {
    if (produk.stok <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stok ${produk.nama} habis!'),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    setState(() {
      if (_cart.containsKey(produk.id)) {
        final item = _cart[produk.id]!;
        if (!item.tambahKuantiti()) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Stok tidak mencukupi! Maksimal ${produk.nama} hanya ${produk.stok} ${produk.satuan}.',
              ),
              backgroundColor: warnaAccentOrange,
              duration: const Duration(seconds: 1),
            ),
          );
        }
      } else {
        _cart[produk.id!] = CartItem(produk: produk, kuantiti: 1);
      }
    });
  }

  void terimaPilihanDariBeranda(Map<Produk, int> pilihan) {
    if (pilihan.isEmpty) return;

    int jumlahJenisMasuk = 0;
    setState(() {
      pilihan.forEach((produk, qtyDiminta) {
        if (produk.id == null || produk.stok <= 0 || qtyDiminta <= 0) return;

        final existing = _cart[produk.id!];
        final qtySekarang = existing?.kuantiti ?? 0;
        final targetQty = (qtySekarang + qtyDiminta).clamp(1, produk.stok);

        if (targetQty > qtySekarang) {
          _cart[produk.id!] = CartItem(produk: produk, kuantiti: targetQty);
          jumlahJenisMasuk++;
        }
      });
    });

    if (jumlahJenisMasuk > 0 && mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          backgroundColor: warnaForestGreen,
          content: Text(
            '$jumlahJenisMasuk jenis produk dari Beranda masuk ke keranjang Kasir',
          ),
        ),
      );
    }
  }

  void _kurangiDariCart(int idProduk) {
    setState(() {
      if (_cart.containsKey(idProduk)) {
        final item = _cart[idProduk]!;
        if (item.kuantiti > 1) {
          item.kurangiKuantiti();
        } else {
          _cart.remove(idProduk);
        }
      }
    });
  }

  void _hapusItemCart(int idProduk) {
    setState(() {
      _cart.remove(idProduk);
    });
  }

  void _resetCart() {
    setState(() {
      _cart.clear();
      _pelangganTerpilih = null;
    });
  }

  Future<void> _kirimStrukWhatsApp({
    required Pelanggan pelanggan,
    required String nomorFaktur,
    required List<CartItem> items,
    required double totalBelanja,
    required double nominalBayar,
    required double kembali,
    required String metode,
  }) async {
    final buffer = StringBuffer();
    buffer.writeln('*STRUK DIGITAL BAHARI MART*');
    buffer.writeln('No. Faktur: $nomorFaktur');
    buffer.writeln(
      'Waktu: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
    );
    buffer.writeln('Kasir: $_activeCashierName');
    buffer.writeln('Pelanggan: ${pelanggan.namaPelanggan}');
    buffer.writeln('--------------------------------');
    for (final item in items) {
      buffer.writeln(
        '${item.produk.nama} (${item.kuantiti}x ${_currency.format(item.produk.hargaAkhir)}) = ${_currency.format(item.subtotal)}',
      );
    }
    buffer.writeln('--------------------------------');
    buffer.writeln('*Total Belanja: ${_currency.format(totalBelanja)}*');
    buffer.writeln('Metode: $metode');
    buffer.writeln('Bayar: ${_currency.format(nominalBayar)}');
    buffer.writeln('Kembali: ${_currency.format(kembali)}');
    buffer.writeln('\nTerima kasih telah berbelanja di BAHARI MART!');

    final encoded = Uri.encodeComponent(buffer.toString());
    final waUrl = Uri.parse('https://wa.me/${pelanggan.nomorWa}?text=$encoded');

    try {
      await launchUrl(waUrl, mode: LaunchMode.externalApplication);
    } catch (_) {
      await launchUrl(waUrl, mode: LaunchMode.platformDefault);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                Icons.point_of_sale_rounded,
                size: 20,
                color: warnaForestGreen,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Transaksi Kasir',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Palatino',
                fontFamilyFallback: ['Georgia', 'Times New Roman'],
                fontWeight: FontWeight.w900,
                fontSize: 19,
                letterSpacing: 0.6,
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
        actions: [
          if (_cart.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                icon: const Icon(
                  Icons.delete_sweep_outlined,
                  color: Colors.red,
                ),
                tooltip: 'Kosongkan Keranjang',
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: warnaCardSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: const Text(
                        'Kosongkan Keranjang?',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontWeight: FontWeight.bold,
                          color: warnaForestGreen,
                        ),
                      ),
                      content: const Text(
                        'Seluruh barang belanjaan di keranjang akan dihapus.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Batal'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _resetCart();
                          },
                          child: const Text('Kosongkan'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // 1. BILAH INFO SESI KASIR BERTUGAS & PILIHAN MEMBER PELANGGAN
          Container(
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: warnaCardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: warnaForestGreen.withValues(alpha: 0.16),
              ),
              boxShadow: [
                BoxShadow(
                  color: warnaForestGreen.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 17,
                            backgroundColor: warnaSoftSage,
                            child: Icon(
                              Icons.badge_outlined,
                              size: 18,
                              color: warnaForestGreen,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kasir Bertugas',
                                  style: TextStyle(
                                    fontFamily: 'Georgia',
                                    fontStyle: FontStyle.italic,
                                    fontSize: 10,
                                    color: warnaForestGreen.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                                Text(
                                  _activeCashierName,
                                  style: const TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: warnaForestGreen,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: warnaCreamBg.withValues(alpha: 0.55),
                          border: Border.all(
                            color: _pelangganTerpilih != null
                                ? warnaAccentOrange.withValues(alpha: 0.55)
                                : warnaForestGreen.withValues(alpha: 0.22),
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Pelanggan?>(
                            value: _pelangganTerpilih,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: warnaForestGreen,
                            ),
                            hint: const Text(
                              'Pelanggan Umum',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: warnaForestGreen,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem<Pelanggan?>(
                                value: null,
                                child: Text(
                                  'Pelanggan Umum',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: warnaForestGreen,
                                  ),
                                ),
                              ),
                              ..._daftarPelanggan.map(
                                (p) => DropdownMenuItem<Pelanggan?>(
                                  value: p,
                                  child: Text(
                                    '${p.namaPelanggan} (${p.kodePelanggan})',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: warnaForestGreen,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              setState(() => _pelangganTerpilih = val);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_pelangganTerpilih != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: warnaSoftOrange.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          size: 14,
                          color: warnaAccentOrange,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Member aktif: ${_pelangganTerpilih!.namaPelanggan} • Kode ${_pelangganTerpilih!.kodePelanggan}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: warnaForestGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 2. KOTAK PENCARIAN PRODUK
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari produk',
                hintStyle: TextStyle(
                  fontFamily: 'Georgia',
                  fontStyle: FontStyle.italic,
                  fontSize: 12.5,
                  color: warnaForestGreen.withValues(alpha: 0.52),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: warnaForestGreen,
                ),
                suffixIcon: _keywordPencarian.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _keywordPencarian = '';
                            muatKatalogProduk();
                          });
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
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
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: warnaAccentOrange,
                    width: 1.5,
                  ),
                ),
              ),
              onChanged: (val) {
                setState(() {
                  _keywordPencarian = val;
                  muatKatalogProduk();
                });
              },
            ),
          ),

          // 3. FILTER KATEGORI PRODUK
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
                  child: ChoiceChip(
                    label: Text(_kategoriList[index]),
                    selected: isSelected,
                    selectedColor: warnaForestGreen,
                    backgroundColor: warnaCardSurface,
                    checkmarkColor: warnaCreamBg,
                    side: BorderSide(
                      color: isSelected
                          ? warnaForestGreen
                          : warnaForestGreen.withValues(alpha: 0.2),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? warnaCreamBg : warnaForestGreen,
                      fontSize: 11.5,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w600,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _kategoriTerpilih = index;
                          _searchController.clear();
                          _keywordPencarian = '';
                        });
                        muatKatalogProduk();
                      }
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // 4. GRID KATALOG PRODUK DARI SQLITE
          Expanded(
            child: FutureBuilder<List<Produk>>(
              future: _produkFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: warnaForestGreen),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Terjadi kesalahan: ${snapshot.error}'),
                  );
                }
                final produkList = snapshot.data ?? [];
                if (produkList.isEmpty) {
                  return const Center(
                    child: Text(
                      'Katalog barang kosong',
                      style: TextStyle(color: warnaForestGreen),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    int cols = 2;
                    if (constraints.maxWidth >= 900) {
                      cols = 4;
                    } else if (constraints.maxWidth >= 600) {
                      cols = 3;
                    }

                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 108),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisExtent: 186,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: produkList.length,
                      itemBuilder: (context, index) {
                        final p = produkList[index];
                        final inCartQty = _cart[p.id]?.kuantiti ?? 0;
                        return _KartuProdukKasirEstetik(
                          produk: p,
                          inCartQty: inCartQty,
                          currency: _currency,
                          onTap: () => tambahKeCart(p),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      // 5. BILAH KERANJANG BAWAH (STICKY BOTTOM CART BAR)
      bottomSheet: _cart.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: warnaCardSurface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                border: Border(
                  top: BorderSide(
                    color: warnaForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: warnaForestGreen.withValues(alpha: 0.14),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: warnaSoftSage,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                      color: warnaForestGreen,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_totalItemCart item dipilih',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: warnaForestGreen.withValues(alpha: 0.72),
                          ),
                        ),
                        Text(
                          _currency.format(_totalBelanjaCart),
                          style: const TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: warnaForestGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: warnaAccentOrange,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.shopping_cart_checkout, size: 19),
                    label: const Text(
                      'Keranjang & Bayar',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: _tampilkanLembarKeranjang,
                  ),
                ],
              ),
            ),
    );
  }

  void _tampilkanLembarKeranjang() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: warnaCardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 16,
                left: 16,
                right: 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.shopping_cart_outlined,
                              color: warnaForestGreen,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Keranjang Belanja ($_totalItemCart Item)',
                              style: const TextStyle(
                                fontFamily: 'Georgia',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: warnaForestGreen,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cart.values.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _cart.values.elementAt(index);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.produk.nama,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: warnaForestGreen,
                                        ),
                                      ),
                                      Text(
                                        '${_currency.format(item.produk.hargaAkhir)} x ${item.kuantiti}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: warnaForestGreen.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        _currency.format(item.subtotal),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: warnaAccentOrange,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                        color: Colors.red,
                                      ),
                                      onPressed: () {
                                        _kurangiDariCart(item.produk.id!);
                                        setModalState(() {});
                                        setState(() {});
                                        if (_cart.isEmpty) {
                                          Navigator.pop(context);
                                        }
                                      },
                                    ),
                                    Text(
                                      '${item.kuantiti}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: warnaForestGreen,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                        color: warnaForestGreen,
                                      ),
                                      onPressed: () {
                                        tambahKeCart(item.produk);
                                        setModalState(() {});
                                        setState(() {});
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.grey,
                                        size: 20,
                                      ),
                                      tooltip: 'Hapus Item',
                                      onPressed: () {
                                        _hapusItemCart(item.produk.id!);
                                        setModalState(() {});
                                        setState(() {});
                                        if (_cart.isEmpty) {
                                          Navigator.pop(context);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Tagihan Belanja:',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: warnaForestGreen,
                          ),
                        ),
                        Text(
                          _currency.format(_totalBelanjaCart),
                          style: const TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: warnaForestGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: warnaForestGreen,
                          foregroundColor: warnaCreamBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _tampilkanDialogPembayaran();
                        },
                        child: const Text(
                          'Lanjutkan Pembayaran Tunai / QRIS',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _tampilkanDialogPembayaran() {
    final bayarController = TextEditingController();
    double nominalBayar = 0.0;
    String metodePembayaran = 'TUNAI';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final kembali = nominalBayar - _totalBelanjaCart;
            final isLunas = nominalBayar >= _totalBelanjaCart;

            return AlertDialog(
              backgroundColor: warnaCardSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Pembayaran Transaksi',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: warnaForestGreen,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: warnaSoftSage,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Pembayaran:',
                            style: TextStyle(
                              fontSize: 11,
                              color: warnaForestGreen.withValues(alpha: 0.75),
                            ),
                          ),
                          Text(
                            _currency.format(_totalBelanjaCart),
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: warnaForestGreen,
                            ),
                          ),
                          Text(
                            'Pelanggan: ${_pelangganTerpilih?.namaPelanggan ?? "Pelanggan Umum"}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: warnaForestGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: ['TUNAI', 'QRIS', 'TRANSFER'].map((metode) {
                        final isSel = metodePembayaran == metode;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: ChoiceChip(
                              label: Text(
                                metode,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: isSel
                                      ? warnaCreamBg
                                      : warnaForestGreen,
                                ),
                              ),
                              selected: isSel,
                              selectedColor: warnaForestGreen,
                              backgroundColor: Colors.white,
                              checkmarkColor: warnaCreamBg,
                              onSelected: (val) {
                                if (val) {
                                  setDialogState(() {
                                    metodePembayaran = metode;
                                    if (metode != 'TUNAI') {
                                      nominalBayar = _totalBelanjaCart;
                                      bayarController.text =
                                          _totalBelanjaCart.toInt().toString();
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bayarController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nominal Uang Diterima',
                        prefixText: 'Rp ',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (val) {
                        final parsed = double.tryParse(val) ?? 0.0;
                        setDialogState(() {
                          nominalBayar = parsed;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        ActionChip(
                          label: const Text(
                            'Uang Pas',
                            style: TextStyle(fontSize: 11),
                          ),
                          onPressed: () {
                            setDialogState(() {
                              nominalBayar = _totalBelanjaCart;
                              bayarController.text =
                                  _totalBelanjaCart.toInt().toString();
                            });
                          },
                        ),
                        ...[10000, 20000, 50000, 100000]
                            .where((n) => n >= _totalBelanjaCart)
                            .map((nom) {
                          return ActionChip(
                            label: Text(
                              _currency.format(nom),
                              style: const TextStyle(fontSize: 11),
                            ),
                            onPressed: () {
                              setDialogState(() {
                                nominalBayar = nom.toDouble();
                                bayarController.text = nom.toString();
                              });
                            },
                          );
                        }),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Uang Kembalian:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: warnaForestGreen,
                          ),
                        ),
                        Text(
                          isLunas
                              ? _currency.format(kembali)
                              : 'Kurang ${_currency.format(kembali.abs())}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isLunas ? warnaForestGreen : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isLunas ? warnaAccentOrange : Colors.grey,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: !isLunas
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await _eksekusiSimpanTransaksi(
                            nominalBayar,
                            kembali,
                            metodePembayaran,
                          );
                        },
                  child: const Text(
                    'Selesaikan Transaksi',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _eksekusiSimpanTransaksi(
    double nominalBayar,
    double kembali,
    String metode,
  ) async {
    try {
      final nomorFaktur = await DatabaseHelper.instance.generateNomorFaktur();
      final nowStr = DateTime.now().toIso8601String();
      final snapshotItems = _cart.values.toList();
      final snapshotPelanggan = _pelangganTerpilih;
      final snapshotTotal = _totalBelanjaCart;

      final trx = Transaksi(
        nomorFaktur: nomorFaktur,
        tanggalTransaksi: nowStr,
        idKaryawan: _activeCashierId,
        idPelanggan: snapshotPelanggan?.id,
        totalItem: _totalItemCart,
        totalBelanja: snapshotTotal,
        nominalBayar: nominalBayar,
        nominalKembali: kembali,
        metodePembayaran: metode,
        statusTransaksi: 'SELESAI',
      );

      final details = snapshotItems.map((item) {
        return DetailTransaksi(
          idTransaksi: 0,
          idProduk: item.produk.id!,
          namaProduk: item.produk.nama,
          hargaSatuan: item.produk.hargaAkhir,
          jumlahQty: item.kuantiti,
          subtotal: item.subtotal,
        );
      }).toList();

      await DatabaseHelper.instance.simpanTransaksi(trx, details);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: warnaCardSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: warnaForestGreen, size: 28),
                SizedBox(width: 8),
                Text(
                  'Transaksi Berhasil!',
                  style: TextStyle(color: warnaForestGreen),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No Faktur: $nomorFaktur',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: warnaForestGreen,
                  ),
                ),
                Text(
                  'Waktu: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                ),
                Text('Kasir: $_activeCashierName'),
                Text(
                  'Pelanggan: ${snapshotPelanggan?.namaPelanggan ?? "Pelanggan Umum"}',
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Belanja:'),
                    Text(
                      _currency.format(snapshotTotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: warnaForestGreen,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Uang Bayar:'),
                    Text(_currency.format(nominalBayar)),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Uang Kembali:'),
                    Text(
                      _currency.format(kembali),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: warnaForestGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              if (snapshotPelanggan != null)
                OutlinedButton.icon(
                  onPressed: () => _kirimStrukWhatsApp(
                    pelanggan: snapshotPelanggan,
                    nomorFaktur: nomorFaktur,
                    items: snapshotItems,
                    totalBelanja: snapshotTotal,
                    nominalBayar: nominalBayar,
                    kembali: kembali,
                    metode: metode,
                  ),
                  icon: const Icon(Icons.share, size: 16),
                  label: const Text('Kirim Struk WA'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: warnaForestGreen,
                    side: const BorderSide(color: warnaForestGreen),
                  ),
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: warnaAccentOrange,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _resetCart();
                  muatKatalogProduk();
                },
                child: const Text(
                  'Transaksi Baru',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan transaksi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class _KartuProdukKasirEstetik extends StatefulWidget {
  final Produk produk;
  final int inCartQty;
  final NumberFormat currency;
  final VoidCallback onTap;

  const _KartuProdukKasirEstetik({
    required this.produk,
    required this.inCartQty,
    required this.currency,
    required this.onTap,
  });

  @override
  State<_KartuProdukKasirEstetik> createState() =>
      _KartuProdukKasirEstetikState();
}

class _KartuProdukKasirEstetikState extends State<_KartuProdukKasirEstetik> {
  bool _isHovered = false;
  bool _isPressed = false;

  bool get _aktif => _isHovered || _isPressed || widget.inCartQty > 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.produk;
    final isOutOfStock = p.stok <= 0;
    final isLowStock = p.stok > 0 && p.stok < 5;

    return MouseRegion(
      cursor: isOutOfStock ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) {
          if (!isOutOfStock) setState(() => _isPressed = true);
        },
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: isOutOfStock ? null : widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isOutOfStock ? Colors.grey.shade100 : warnaCardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isOutOfStock
                  ? Colors.grey.shade300
                  : _aktif
                      ? warnaAccentOrange
                      : warnaForestGreen.withValues(alpha: 0.16),
              width: _aktif && !isOutOfStock ? 1.8 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: warnaForestGreen.withValues(
                  alpha: _isHovered && !isOutOfStock ? 0.14 : 0.05,
                ),
                blurRadius: _isHovered && !isOutOfStock ? 12 : 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris atas: Kategori + Badge jumlah di keranjang
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: warnaSoftSage,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        p.kategori,
                        style: const TextStyle(
                          fontSize: 10,
                          color: warnaForestGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (widget.inCartQty > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: warnaAccentOrange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${widget.inCartQty}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 7),

                // Nama produk & ikon estetik
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6.5),
                      decoration: BoxDecoration(
                        color: warnaCreamBg,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: warnaForestGreen.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Icon(
                        p.ikon,
                        size: 17,
                        color: isOutOfStock ? Colors.grey : warnaForestGreen,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        p.nama,
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: isOutOfStock
                              ? Colors.grey.shade600
                              : warnaForestGreen,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                if (isLowStock && !isOutOfStock) ...[
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: warnaSoftOrange,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: warnaAccentOrange.withValues(alpha: 0.7),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 11,
                          color: warnaAccentOrange,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Menipis (Sisa ${p.stok})',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: warnaAccentOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const Spacer(),

                if (p.diskonPersen > 0)
                  Text(
                    widget.currency.format(p.harga),
                    style: TextStyle(
                      fontSize: 9.5,
                      color: Colors.grey.shade600,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${widget.currency.format(p.hargaAkhir)}/${p.satuan}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              color: warnaForestGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                isOutOfStock
                                    ? Icons.cancel_outlined
                                    : isLowStock
                                        ? Icons.warning_amber_rounded
                                        : Icons.inventory_2_outlined,
                                size: 11.5,
                                color: isOutOfStock
                                    ? Colors.red
                                    : isLowStock
                                        ? warnaAccentOrange
                                        : warnaForestGreen,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  isOutOfStock
                                      ? 'Stok Habis'
                                      : 'Stok: ${p.stok} ${p.satuan}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isOutOfStock
                                        ? Colors.red
                                        : isLowStock
                                            ? warnaAccentOrange
                                            : warnaForestGreen
                                                .withValues(alpha: 0.75),
                                    fontWeight: (isOutOfStock || isLowStock)
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: isOutOfStock
                            ? Colors.grey.shade300
                            : warnaAccentOrange,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 16,
                        color:
                            isOutOfStock ? Colors.grey.shade500 : Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}