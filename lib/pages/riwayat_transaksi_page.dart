import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/transaksi.dart';
import 'dashboard_page.dart';

enum _ModePeriode { tanggal, bulan, tahun, satuTahun }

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

  _ModePeriode _modePeriode = _ModePeriode.tanggal;
  DateTime _selectedDate = DateTime.now();
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  String _periodeTopSignature = '';
  Future<List<dynamic>>? _topProdukPeriodeFuture;

  @override
  void initState() {
    super.initState();
    muatDataRiwayat();
  }

  void muatDataRiwayat() {
    setState(() {
      _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
      _periodeTopSignature = '';
      _topProdukPeriodeFuture = null;
    });
  }

  DateTime? _parseTanggal(String isoString) {
    try {
      return DateTime.parse(isoString);
    } catch (_) {
      return null;
    }
  }

  DateTime _awalHari(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  DateTime _akhirHari(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day, 23, 59, 59, 999);

  bool _cocokDenganPeriode(Transaksi trx) {
    final dt = _parseTanggal(trx.tanggalTransaksi);
    if (dt == null) return false;

    switch (_modePeriode) {
      case _ModePeriode.tanggal:
        return dt.year == _selectedDate.year &&
            dt.month == _selectedDate.month &&
            dt.day == _selectedDate.day;
      case _ModePeriode.bulan:
        return dt.year == _selectedYear && dt.month == _selectedMonth;
      case _ModePeriode.tahun:
        return dt.year == _selectedYear;
      case _ModePeriode.satuTahun:
        final akhir = _akhirHari(DateTime.now());
        final mulai = _awalHari(akhir.subtract(const Duration(days: 364)));
        return !dt.isBefore(mulai) && !dt.isAfter(akhir);
    }
  }

  String _buatSignaturePeriode(List<Transaksi> trxTerfilter) {
    final ids = trxTerfilter
        .map((t) => '${t.id ?? t.nomorFaktur}:${t.totalBelanja}:${t.totalItem}')
        .join(',');
    return '${_modePeriode.name}|${_selectedDate.toIso8601String()}|$_selectedMonth|$_selectedYear|$ids';
  }

  Future<List<dynamic>> _hitungTopProdukDariTransaksi(
    List<Transaksi> trxTerfilter, {
    int limit = 5,
  }) async {
    if (trxTerfilter.isEmpty) return [];

    final Map<String, Map<String, dynamic>> rekap = {};

    for (final trx in trxTerfilter) {
      if (trx.id == null) continue;
      final details = await DatabaseHelper.instance.getDetailTransaksi(trx.id!);
      for (final d in details) {
        final key = '${d.idProduk}_${d.namaProduk}';
        final current = rekap[key];
        if (current == null) {
          rekap[key] = {
            'id_produk': d.idProduk,
            'nama_produk': d.namaProduk,
            'total_qty': d.jumlahQty,
            'total_omzet': d.subtotal,
          };
        } else {
          current['total_qty'] = (current['total_qty'] as int) + d.jumlahQty;
          current['total_omzet'] =
              (current['total_omzet'] as double) + d.subtotal;
        }
      }
    }

    final list = rekap.values.toList()
      ..sort((a, b) {
        final qtyA = (a['total_qty'] as num).toInt();
        final qtyB = (b['total_qty'] as num).toInt();
        if (qtyB != qtyA) return qtyB.compareTo(qtyA);
        final omzetA = (a['total_omzet'] as num).toDouble();
        final omzetB = (b['total_omzet'] as num).toDouble();
        return omzetB.compareTo(omzetA);
      });

    if (list.length > limit) {
      return list.sublist(0, limit);
    }
    return list;
  }

  Future<List<dynamic>> _ambilTopProdukTersinkron(
    List<Transaksi> trxTerfilter,
  ) {
    final sig = _buatSignaturePeriode(trxTerfilter);
    if (_periodeTopSignature != sig || _topProdukPeriodeFuture == null) {
      _periodeTopSignature = sig;
      _topProdukPeriodeFuture = _hitungTopProdukDariTransaksi(
        trxTerfilter,
        limit: 5,
      );
    }
    return _topProdukPeriodeFuture!;
  }

  String get _judulOmzet {
    switch (_modePeriode) {
      case _ModePeriode.tanggal:
        final now = DateTime.now();
        final isHariIni =
            _selectedDate.year == now.year &&
            _selectedDate.month == now.month &&
            _selectedDate.day == now.day;
        return isHariIni ? 'Omzet Penjualan Hari Ini' : 'Omzet Penjualan Tanggal';
      case _ModePeriode.bulan:
        return 'Omzet Penjualan Bulan';
      case _ModePeriode.tahun:
        return 'Omzet Penjualan Tahun';
      case _ModePeriode.satuTahun:
        return 'Omzet Penjualan 1 Tahun';
    }
  }

  String get _badgePeriode {
    switch (_modePeriode) {
      case _ModePeriode.tanggal:
        return DateFormat('dd MMMM yyyy').format(_selectedDate);
      case _ModePeriode.bulan:
        final dt = DateTime(_selectedYear, _selectedMonth, 1);
        return DateFormat('MMMM yyyy').format(dt);
      case _ModePeriode.tahun:
        return 'Tahun $_selectedYear';
      case _ModePeriode.satuTahun:
        final akhir = DateTime.now();
        final mulai = akhir.subtract(const Duration(days: 364));
        return '${DateFormat('dd MMM yy').format(mulai)} - ${DateFormat('dd MMM yy').format(akhir)}';
    }
  }

  List<int> _daftarTahunTersedia(List<Transaksi> semuaTrx) {
    final tahunSet = <int>{DateTime.now().year, _selectedYear};
    for (final trx in semuaTrx) {
      final dt = _parseTanggal(trx.tanggalTransaksi);
      if (dt != null) {
        tahunSet.add(dt.year);
      }
    }
    return tahunSet.toList()..sort((a, b) => b.compareTo(a));
  }

  Future<void> _bukaPickerTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: warnaForestGreen,
              onPrimary: warnaCreamBg,
              onSurface: warnaForestGreen,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _modePeriode = _ModePeriode.tanggal;
        _selectedDate = picked;
        _selectedMonth = picked.month;
        _selectedYear = picked.year;
      });
    }
  }

  void _bukaMenuFilterPeriode(List<Transaksi> semuaTrx) {
    final tahunList = _daftarTahunTersedia(semuaTrx);
    _ModePeriode tempMode = _modePeriode;
    int tempMonth = _selectedMonth;
    int tempYear = _selectedYear;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Widget buildKotakMode(
              _ModePeriode mode,
              String label,
              IconData icon,
            ) {
              final aktif = tempMode == mode;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setDialogState(() => tempMode = mode),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: aktif ? warnaForestGreen : warnaCreamBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: aktif
                            ? warnaForestGreen
                            : warnaForestGreen.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 16,
                          color: aktif ? warnaCreamBg : warnaForestGreen,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: aktif ? warnaCreamBg : warnaForestGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor: warnaCardSurface,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: warnaForestGreen.withValues(alpha: 0.18),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: warnaSoftOrange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              size: 15,
                              color: warnaAccentOrange,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Periode Omset',
                              style: TextStyle(
                                fontFamily: 'Georgia',
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: warnaForestGreen,
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => Navigator.pop(ctx),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.close,
                                size: 16,
                                color: warnaForestGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          buildKotakMode(
                            _ModePeriode.tanggal,
                            'Tanggal',
                            Icons.today,
                          ),
                          const SizedBox(width: 8),
                          buildKotakMode(
                            _ModePeriode.bulan,
                            'Bulan',
                            Icons.calendar_month,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          buildKotakMode(
                            _ModePeriode.tahun,
                            'Tahun',
                            Icons.date_range,
                          ),
                          const SizedBox(width: 8),
                          buildKotakMode(
                            _ModePeriode.satuTahun,
                            '1 Tahun',
                            Icons.history,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (tempMode == _ModePeriode.tanggal) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            Navigator.pop(ctx);
                            _bukaPickerTanggal();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: warnaCreamBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: warnaForestGreen.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today,
                                      size: 14,
                                      color: warnaAccentOrange,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      DateFormat(
                                        'dd MMMM yyyy',
                                      ).format(_selectedDate),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: warnaForestGreen,
                                      ),
                                    ),
                                  ],
                                ),
                                const Text(
                                  'Pilih',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: warnaAccentOrange,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: warnaForestGreen,
                              foregroundColor: warnaCreamBg,
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              setState(
                                () => _modePeriode = _ModePeriode.tanggal,
                              );
                              Navigator.pop(ctx);
                            },
                            child: const Text(
                              'Terapkan',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                      if (tempMode == _ModePeriode.bulan) ...[
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                initialValue: tempMonth,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: warnaCreamBg,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                items: List.generate(12, (i) {
                                  final b = i + 1;
                                  return DropdownMenuItem<int>(
                                    value: b,
                                    child: Text(
                                      DateFormat(
                                        'MMM',
                                      ).format(DateTime(2026, b, 1)),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  );
                                }),
                                onChanged: (v) {
                                  if (v != null) {
                                    setDialogState(() => tempMonth = v);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                initialValue: tempYear,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: warnaCreamBg,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                items: tahunList
                                    .map(
                                      (th) => DropdownMenuItem<int>(
                                        value: th,
                                        child: Text(
                                          '$th',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setDialogState(() => tempYear = v);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: warnaForestGreen,
                              foregroundColor: warnaCreamBg,
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                _modePeriode = _ModePeriode.bulan;
                                _selectedMonth = tempMonth;
                                _selectedYear = tempYear;
                              });
                              Navigator.pop(ctx);
                            },
                            child: const Text(
                              'Terapkan',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                      if (tempMode == _ModePeriode.tahun) ...[
                        DropdownButtonFormField<int>(
                          initialValue: tempYear,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: warnaCreamBg,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: tahunList
                              .map(
                                (th) => DropdownMenuItem<int>(
                                  value: th,
                                  child: Text(
                                    '$th',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => tempYear = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: warnaForestGreen,
                              foregroundColor: warnaCreamBg,
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                _modePeriode = _ModePeriode.tahun;
                                _selectedYear = tempYear;
                              });
                              Navigator.pop(ctx);
                            },
                            child: const Text(
                              'Terapkan',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                      if (tempMode == _ModePeriode.satuTahun) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: warnaCreamBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: warnaForestGreen.withValues(alpha: 0.16),
                            ),
                          ),
                          child: Text(
                            'Rekap 365 hari terakhir otomatis tanpa pilih bulan/tanggal.',
                            style: TextStyle(
                              fontSize: 11,
                              color: warnaForestGreen.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: warnaForestGreen,
                              foregroundColor: warnaCreamBg,
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              setState(
                                () => _modePeriode = _ModePeriode.satuTahun,
                              );
                              Navigator.pop(ctx);
                            },
                            child: const Text(
                              'Terapkan',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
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
    final dt = _parseTanggal(isoString);
    if (dt == null) return isoString;
    return DateFormat('dd MMM yyyy, HH:mm').format(dt);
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
        child: FutureBuilder<List<Transaksi>>(
          future: _transaksiFuture,
          builder: (context, snapshot) {
            final semuaTrx = snapshot.data ?? [];
            final trxTerfilter = semuaTrx.where(_cocokDenganPeriode).toList();

            double omzet = 0;
            int totalItem = 0;
            for (final trx in trxTerfilter) {
              omzet += trx.totalBelanja;
              totalItem += trx.totalItem;
            }
            final totalTrx = trxTerfilter.length;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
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
                              Expanded(
                                child: Text(
                                  _judulOmzet,
                                  style: TextStyle(
                                    color: warnaCreamBg.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => _bukaMenuFilterPeriode(semuaTrx),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: warnaAccentOrange,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _badgePeriode,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ],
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
                  ),
                  const SizedBox(height: 20),
                  const Row(
                    children: [
                      Icon(
                        Icons.trending_up,
                        color: warnaForestGreen,
                        size: 20,
                      ),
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
                  FutureBuilder<List<dynamic>>(
                    future: _ambilTopProdukTersinkron(trxTerfilter),
                    builder: (context, topSnap) {
                      if (topSnap.connectionState == ConnectionState.waiting &&
                          topSnap.data == null) {
                        return Card(
                          elevation: 0,
                          color: warnaCardSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: warnaForestGreen.withValues(alpha: 0.15),
                            ),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(14),
                            child: Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: warnaForestGreen,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      final topList = topSnap.data ?? [];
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
                              'Belum ada data produk terjual pada $_badgePeriode.',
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
                              final row = topList[i] as Map<String, dynamic>;
                              final nama =
                                  row['nama_produk']?.toString() ?? 'Produk';
                              final totalQty =
                                  (row['total_qty'] as num?)?.toInt() ?? 0;
                              final totalOmzet =
                                  (row['total_omzet'] as num?)?.toDouble() ??
                                  0.0;

                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daftar Faktur Transaksi',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: warnaForestGreen,
                        ),
                      ),
                      Text(
                        '${trxTerfilter.length} data',
                        style: TextStyle(
                          fontSize: 12,
                          color: warnaForestGreen.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      semuaTrx.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(
                          color: warnaForestGreen,
                        ),
                      ),
                    )
                  else if (snapshot.hasError)
                    Center(
                      child: Text('Terjadi kesalahan: ${snapshot.error}'),
                    )
                  else if (trxTerfilter.isEmpty)
                    Center(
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
                            Text(
                              'Belum ada transaksi pada $_badgePeriode',
                              style: const TextStyle(color: warnaForestGreen),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: trxTerfilter.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final trx = trxTerfilter[index];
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
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}