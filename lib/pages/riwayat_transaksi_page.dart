import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/transaksi.dart';
import 'dashboard_page.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() => RiwayatTransaksiPageState();
}

class RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  late Future<List<Transaksi>> _transaksiFuture;
  late Future _omzetFuture;
  late Future<List> _topProdukFuture;

  @override
  void initState() {
    super.initState();
    muatDataRiwayat();
  }

  void muatDataRiwayat() {
    setState(() {
      _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
      _omzetFuture = DatabaseHelper.instance.getRingkasanOmzetHariIni();
      _topProdukFuture = DatabaseHelper.instance.getTopProdukTerlaris(limit: 5);
    });
  }

  void _tampilkanDetailTransaksi(Transaksi trx) async {
    final details = await DatabaseHelper.instance.getDetailTransaksi(trx.id!);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: warnaCardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(Icons.receipt_long, color: warnaForestGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trx.nomorFaktur,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: warnaForestGreen,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Waktu: ${_formatTanggal(trx.tanggalTransaksi)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: warnaForestGreen.withValues(alpha: 0.75),
                  ),
                ),
                Text(
                  'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Pelanggan: ${trx.namaPelanggan ?? "Pelanggan Umum"}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Metode: ${trx.metodePembayaran}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: warnaAccentOrange,
                  ),
                ),
                const Divider(height: 20),
                const Text(
                  'Rincian Belanja:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: warnaForestGreen,
                  ),
                ),
                const SizedBox(height: 8),
                ...details.map(
                  (d) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.namaProduk,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: warnaForestGreen,
                                ),
                              ),
                              Text(
                                '${_currency.format(d.hargaSatuan)} x ${d.jumlahQty}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: warnaForestGreen.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _currency.format(d.subtotal),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: warnaForestGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Tagihan:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _currency.format(trx.totalBelanja),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: warnaForestGreen,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Nominal Bayar:', style: TextStyle(fontSize: 12)),
                    Text(
                      _currency.format(trx.nominalBayar),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Kembalian:', style: TextStyle(fontSize: 12)),
                    Text(
                      _currency.format(trx.nominalKembali),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: warnaForestGreen,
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
              child: const Text('Tutup'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: warnaForestGreen,
                foregroundColor: warnaCreamBg,
              ),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text('Struk Thermal 58mm'),
              onPressed: () {
                Navigator.pop(ctx);
                ThermalReceiptHelper.showThermalPreviewDialog(
                  context,
                  transaksi: trx,
                  details: details,
                );
              },
            ),
          ],
        );
      },
    );
  }

  String _formatTanggal(String isoString) {
    try {
      final dt = DateTime.parse(isoString);
      return DateFormat('dd MMM yyyy, HH:mm').format(dt);
    } catch (_) {
      return isoString;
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
                Icons.receipt_long_outlined,
                size: 20,
                color: warnaForestGreen,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Riwayat & Laporan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Palatino',
                fontFamilyFallback: ['Georgia', 'Times New Roman'],
                fontWeight: FontWeight.w900,
                fontSize: 19,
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
        actions: [
          IconButton(
            icon: const Icon(Icons.table_view, color: warnaForestGreen),
            tooltip: 'Ekspor Rekap CSV',
            onPressed: () async {
              final listTrx = await _transaksiFuture;
              if (!context.mounted) return;
              ThermalReceiptHelper.showCsvExportDialog(
                context,
                listTransaksi: listTrx,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: warnaForestGreen),
            tooltip: 'Segarkan Laporan',
            onPressed: muatDataRiwayat,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => muatDataRiwayat(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. BANNER RINGKASAN OMZET HARI INI
              FutureBuilder(
                future: _omzetFuture,
                builder: (context, snapshot) {
                  final omzet = snapshot.data?['total_omzet'] ?? 0.0;
                  final totalTrx = snapshot.data?['total_transaksi'] ?? 0;
                  final totalItem = snapshot.data?['total_item_terjual'] ?? 0;

                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: warnaAccentOrange.withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                    ),
                    color: warnaForestGreen,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Omzet Penjualan Hari Ini',
                                style: TextStyle(
                                  color: warnaCreamBg.withValues(alpha: 0.8),
                                  fontSize: 12,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: warnaAccentOrange,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  DateFormat(
                                    'dd MMMM yyyy',
                                  ).format(DateTime.now()),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _currency.format(omzet),
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              color: warnaCreamBg,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(color: Colors.white24, height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Total Transaksi',
                                      style: TextStyle(
                                        color: warnaCreamBg.withValues(
                                          alpha: 0.75,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$totalTrx Faktur',
                                      style: const TextStyle(
                                        color: warnaCreamBg,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Produk Terjual',
                                      style: TextStyle(
                                        color: warnaCreamBg.withValues(
                                          alpha: 0.75,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$totalItem Item',
                                      style: const TextStyle(
                                        color: warnaCreamBg,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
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
              const SizedBox(height: 20),

              // 2. ANALITIK TOP PRODUK TERLARIS
              const Row(
                children: [
                  Icon(Icons.trending_up, color: warnaForestGreen, size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Produk Terlaris',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: warnaForestGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FutureBuilder<List>(
                future: _topProdukFuture,
                builder: (context, snapshot) {
                  final topList = snapshot.data ?? [];
                  if (topList.isEmpty) {
                    return Card(
                      elevation: 0,
                      color: warnaCardSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: warnaForestGreen.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Belum ada data produk terjual.',
                          style: TextStyle(
                            fontSize: 12,
                            color: warnaForestGreen.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    );
                  }

                  return Card(
                    elevation: 1.5,
                    color: warnaCardSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: warnaForestGreen.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: List.generate(topList.length, (i) {
                          final row = topList[i];
                          final nama =
                              row['nama_produk']?.toString() ?? 'Produk';
                          final totalQty =
                              (row['total_qty'] as num?)?.toInt() ?? 0;
                          final totalOmzet =
                              (row['total_omzet'] as num?)?.toDouble() ?? 0.0;

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: i == 0
                                      ? warnaAccentOrange
                                      : warnaSoftSage,
                                  child: Text(
                                    '#${i + 1}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: i == 0
                                          ? Colors.white
                                          : warnaForestGreen,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nama,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: warnaForestGreen,
                                        ),
                                      ),
                                      Text(
                                        'Terjual: $totalQty Item',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: warnaForestGreen.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  _currency.format(totalOmzet),
                                  style: const TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: warnaForestGreen,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // 3. JUDUL DAFTAR TRANSAKSI
              const Text(
                'Daftar Faktur Transaksi',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: warnaForestGreen,
                ),
              ),
              const SizedBox(height: 10),

              // 4. DAFTAR KARTU FAKTUR DARI SQLITE
              FutureBuilder<List<Transaksi>>(
                future: _transaksiFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(
                          color: warnaForestGreen,
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Terjadi kesalahan: ${snapshot.error}'),
                    );
                  }
                  final daftar = snapshot.data ?? [];
                  if (daftar.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 60,
                              color: warnaForestGreen.withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Belum ada transaksi tercatat',
                              style: TextStyle(color: warnaForestGreen),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: daftar.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final trx = daftar[index];
                      final isTunai = trx.metodePembayaran == 'TUNAI';

                      return Card(
                        elevation: 1.5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: warnaForestGreen.withValues(alpha: 0.15),
                          ),
                        ),
                        color: warnaCardSurface,
                        child: ListTile(
                          onTap: () => _tampilkanDetailTransaksi(trx),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          leading: const CircleAvatar(
                            backgroundColor: warnaSoftSage,
                            child: Icon(
                              Icons.point_of_sale,
                              color: warnaForestGreen,
                            ),
                          ),
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  trx.nomorFaktur,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: warnaForestGreen,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isTunai
                                      ? warnaSoftSage
                                      : warnaSoftOrange,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  trx.metodePembayaran,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isTunai
                                        ? warnaForestGreen
                                        : warnaAccentOrange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '${_formatTanggal(trx.tanggalTransaksi)} • ${trx.totalItem} Item',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: warnaForestGreen.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ),
                              Text(
                                'Kasir: ${trx.namaKaryawan ?? "Ahmad"} | Member: ${trx.namaPelanggan ?? "Umum"}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: warnaForestGreen.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _currency.format(trx.totalBelanja),
                                style: const TextStyle(
                                  fontFamily: 'Georgia',
                                  fontWeight: FontWeight.bold,
                                  color: warnaForestGreen,
                                  fontSize: 13,
                                ),
                              ),
                              const Text(
                                'Lihat Detail >',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: warnaAccentOrange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}