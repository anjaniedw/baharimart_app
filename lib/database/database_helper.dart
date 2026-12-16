import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/produk.dart';
import '../models/transaksi.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('bahari_mart.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return await databaseFactory.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: _createDB,
          onUpgrade: _onUpgradeDB,
        ),
      );
    } else {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, filePath);
      return await openDatabase(
        path,
        version: 4,
        onCreate: _createDB,
        onUpgrade: _onUpgradeDB,
      );
    }
  }

  Future<void> _seedProdukAwal(Database db) async {
    try {
      final count = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM produk'),
          ) ??
          0;
      if (count == 0) {
        for (final produk in daftarProdukDummy) {
          await db.insert('produk', produk.toMap());
        }
      }
    } catch (_) {}
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga REAL NOT NULL,
        stok INTEGER NOT NULL,
        satuan TEXT NOT NULL,
        gambar TEXT,
        diskon_persen INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await _seedProdukAwal(db);

    await _buatDanIsiTabelKaryawan(db);
    await _buatDanIsiTabelPelanggan(db);
    await _buatDanIsiTabelTransaksi(db);
  }

  Future<void> _onUpgradeDB(Database db, int oldVersion, int newVersion) async {
    await _seedProdukAwal(db);

    if (oldVersion < 2) {
      await _buatDanIsiTabelKaryawan(db);
    }

    if (oldVersion < 3) {
      await _buatDanIsiTabelPelanggan(db);
    }

    if (oldVersion < 4) {
      await _buatDanIsiTabelTransaksi(db);
    }
  }

  Future<void> _buatDanIsiTabelKaryawan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');

    final countKaryawan = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM karyawan'),
        ) ??
        0;
    if (countKaryawan == 0) {
      await db.rawInsert('''
        INSERT INTO karyawan (nama_karyawan, pin, peran)
        VALUES ('Ahmad Kasir', '1234', 'Kasir')
      ''');
      await db.rawInsert('''
        INSERT INTO karyawan (nama_karyawan, pin, peran)
        VALUES ('Siti Supervisor', '8888', 'Manajer')
      ''');
    }
  }

  Future<void> _buatDanIsiTabelPelanggan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_pelanggan TEXT UNIQUE NOT NULL,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        alamat TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL
      )
    ''');

    final countPelanggan = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM pelanggan'),
        ) ??
        0;
    if (countPelanggan == 0) {
      await db.rawInsert('''
        INSERT INTO pelanggan (kode_pelanggan, nama_pelanggan, nomor_wa, alamat, latitude, longitude, created_at)
        VALUES ('CUST-001', 'Warung Bu Siti', '6281234567890', 'Jl. Hasan Basri No. 12, Banjarmasin', -3.298280, 114.588820, '2026-11-01 09:00:00')
      ''');
      await db.rawInsert('''
        INSERT INTO pelanggan (kode_pelanggan, nama_pelanggan, nomor_wa, alamat, latitude, longitude, created_at)
        VALUES ('CUST-002', 'Budi Santoso', '6285712345678', 'Jl. Kayu Tangi II No. 45, Banjarmasin', -3.295410, 114.582150, '2026-11-02 10:30:00')
      ''');
    }
  }

  Future<void> _buatDanIsiTabelTransaksi(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT UNIQUE NOT NULL,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER NOT NULL,
        id_pelanggan INTEGER,
        total_item INTEGER NOT NULL,
        total_belanja REAL NOT NULL,
        nominal_bayar REAL NOT NULL,
        nominal_kembali REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_transaksi TEXT DEFAULT 'SELESAI'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga_satuan REAL NOT NULL,
        jumlah_qty INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi) REFERENCES transaksi (id) ON DELETE CASCADE
      )
    ''');

    final countTrx = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM transaksi'),
        ) ??
        0;
    if (countTrx == 0) {
      await _seedTransaksiAwal(db);
    }
  }

  double _hargaEfektifProduk(Produk p) {
    final diskon = p.diskonPersen.clamp(0, 100);
    return (p.harga * (1 - (diskon / 100.0))).roundToDouble();
  }

  Future<void> _seedTransaksiAwal(Database db) async {
    try {
      final rowsProduk = await db.query('produk', orderBy: 'id ASC');
      if (rowsProduk.isEmpty) return;

      final produkList = rowsProduk.map((m) => Produk.fromMap(m)).toList();

      Produk cariProduk(String namaMengandung, int fallbackIndex) {
        final lower = namaMengandung.toLowerCase();
        for (final p in produkList) {
          if (p.nama.toLowerCase().contains(lower)) {
            return p;
          }
        }
        return produkList[fallbackIndex % produkList.length];
      }

      final pBeras = cariProduk('beras', 0);
      final pMinyak = cariProduk('minyak', 1);
      final pGula = cariProduk('gula', 2);
      final pTelur = cariProduk('telur', 3);

      final hargaBeras = _hargaEfektifProduk(pBeras);
      final hargaMinyak = _hargaEfektifProduk(pMinyak);
      final hargaGula = _hargaEfektifProduk(pGula);
      final hargaTelur = _hargaEfektifProduk(pTelur);

      final now = DateTime.now();
      final tglStr = now.toIso8601String();
      final dateCode =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

      final subtotal1A = hargaBeras * 1;
      final subtotal1B = hargaMinyak * 1;
      final total1 = subtotal1A + subtotal1B;
      final bayar1 = ((total1 / 10000).ceil() * 10000).toDouble();
      final kembali1 = bayar1 - total1;

      final idT1 = await db.rawInsert(
        '''
        INSERT INTO transaksi (nomor_faktur, tanggal_transaksi, id_karyawan, id_pelanggan, total_item, total_belanja, nominal_bayar, nominal_kembali, metode_pembayaran, status_transaksi)
        VALUES (?, ?, 1, 1, 2, ?, ?, ?, 'TUNAI', 'SELESAI')
        ''',
        ['INV-$dateCode-001', tglStr, total1, bayar1, kembali1],
      );

      await db.rawInsert(
        '''
        INSERT INTO detail_transaksi (id_transaksi, id_produk, nama_produk, harga_satuan, jumlah_qty, subtotal)
        VALUES (?, ?, ?, ?, 1, ?)
        ''',
        [
          idT1,
          pBeras.id ?? 1,
          pBeras.nama,
          hargaBeras,
          subtotal1A,
        ],
      );
      await db.rawInsert(
        '''
        INSERT INTO detail_transaksi (id_transaksi, id_produk, nama_produk, harga_satuan, jumlah_qty, subtotal)
        VALUES (?, ?, ?, ?, 1, ?)
        ''',
        [
          idT1,
          pMinyak.id ?? 2,
          pMinyak.nama,
          hargaMinyak,
          subtotal1B,
        ],
      );

      final subtotal2A = hargaGula * 1;
      final subtotal2B = hargaTelur * 1;
      final total2 = subtotal2A + subtotal2B;
      final bayar2 = ((total2 / 10000).ceil() * 10000).toDouble();
      final kembali2 = bayar2 - total2;

      final idT2 = await db.rawInsert(
        '''
        INSERT INTO transaksi (nomor_faktur, tanggal_transaksi, id_karyawan, id_pelanggan, total_item, total_belanja, nominal_bayar, nominal_kembali, metode_pembayaran, status_transaksi)
        VALUES (?, ?, 1, 2, 2, ?, ?, ?, 'QRIS', 'SELESAI')
        ''',
        ['INV-$dateCode-002', tglStr, total2, bayar2, kembali2],
      );

      await db.rawInsert(
        '''
        INSERT INTO detail_transaksi (id_transaksi, id_produk, nama_produk, harga_satuan, jumlah_qty, subtotal)
        VALUES (?, ?, ?, ?, 1, ?)
        ''',
        [
          idT2,
          pGula.id ?? 3,
          pGula.nama,
          hargaGula,
          subtotal2A,
        ],
      );
      await db.rawInsert(
        '''
        INSERT INTO detail_transaksi (id_transaksi, id_produk, nama_produk, harga_satuan, jumlah_qty, subtotal)
        VALUES (?, ?, ?, ?, 1, ?)
        ''',
        [
          idT2,
          pTelur.id ?? 4,
          pTelur.nama,
          hargaTelur,
          subtotal2B,
        ],
      );
    } catch (_) {}
  }

  // =========================================================================
  // METODE TRANSAKSI POS & DETAIL (MODUL M14)
  // =========================================================================

  Future<int> simpanTransaksi(
    Transaksi transaksi,
    List<DetailTransaksi> details,
  ) async {
    final db = await instance.database;
    return await db.transaction<int>((txn) async {
      final idTransaksi = await txn.insert('transaksi', transaksi.toMap());

      for (final item in details) {
        final detailWithId = DetailTransaksi(
          idTransaksi: idTransaksi,
          idProduk: item.idProduk,
          namaProduk: item.namaProduk,
          hargaSatuan: item.hargaSatuan,
          jumlahQty: item.jumlahQty,
          subtotal: item.subtotal,
        );
        await txn.insert('detail_transaksi', detailWithId.toMap());

        await txn.rawUpdate(
          '''
          UPDATE produk
          SET stok = stok - ?
          WHERE id = ?
          ''',
          [item.jumlahQty, item.idProduk],
        );
      }

      return idTransaksi;
    });
  }

  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT
        t.*,
        k.nama_karyawan AS nama_karyawan,
        p.nama_pelanggan AS nama_pelanggan
      FROM transaksi t
      LEFT JOIN karyawan k ON t.id_karyawan = k.id
      LEFT JOIN pelanggan p ON t.id_pelanggan = p.id
      ORDER BY t.id DESC
    ''');
    return result.map((json) => Transaksi.fromMap(json)).toList();
  }

  Future<List<DetailTransaksi>> getDetailTransaksi(int idTransaksi) async {
    final db = await instance.database;
    final result = await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
      orderBy: 'id ASC',
    );
    return result.map((json) => DetailTransaksi.fromMap(json)).toList();
  }

  Future getRingkasanOmzetHariIni() async {
    final db = await instance.database;
    final now = DateTime.now();
    final todayPrefix =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item_terjual
      FROM transaksi
      WHERE tanggal_transaksi LIKE ?
      ''',
      ['$todayPrefix%'],
    );

    if (result.isNotEmpty) {
      return {
        'total_omzet': (result[0]['total_omzet'] as num).toDouble(),
        'total_transaksi': result[0]['total_transaksi'] as int,
        'total_item_terjual': result[0]['total_item_terjual'] as int,
      };
    }

    return {
      'total_omzet': 0.0,
      'total_transaksi': 0,
      'total_item_terjual': 0,
    };
  }

  Future<String> generateNomorFaktur() async {
    final db = await instance.database;
    final now = DateTime.now();
    final dateCode =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count_today
      FROM transaksi
      WHERE nomor_faktur LIKE ?
      ''',
      ['INV-$dateCode-%'],
    );

    final count = (result[0]['count_today'] as int? ?? 0) + 1;
    final counterStr = count.toString().padLeft(3, '0');
    return 'INV-$dateCode-$counterStr';
  }

  Future<List> getTopProdukTerlaris({int limit = 5}) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      '''
      SELECT
        id_produk,
        nama_produk,
        COALESCE(SUM(jumlah_qty), 0) AS total_qty,
        COALESCE(SUM(subtotal), 0) AS total_omzet
      FROM detail_transaksi
      GROUP BY id_produk, nama_produk
      ORDER BY total_qty DESC, total_omzet DESC
      LIMIT ?
      ''',
      [limit],
    );
    return result;
  }

  // =========================================================================
  // METODE CRUD: TABEL PELANGGAN (MODUL M13)
  // =========================================================================

  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;
    return await db.insert('pelanggan', pelanggan.toMap());
  }

  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await instance.database;
    final result = await db.query('pelanggan', orderBy: 'id DESC');
    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<List<Pelanggan>> searchPelanggan(String keyword) async {
    final db = await instance.database;
    final result = await db.query(
      'pelanggan',
      where:
          'nama_pelanggan LIKE ? OR nomor_wa LIKE ? OR kode_pelanggan LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );
    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;
    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  Future<int> deletePelanggan(int id) async {
    final db = await instance.database;
    return await db.delete('pelanggan', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countPelanggan() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM pelanggan');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // =========================================================================
  // METODE CRUD: TABEL KARYAWAN (MODUL M12)
  // =========================================================================

  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await instance.database;
    return await db.insert('karyawan', karyawan.toMap());
  }

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await instance.database;
    final result = await db.query('karyawan', orderBy: 'id ASC');
    return result.map((json) => Karyawan.fromMap(json)).toList();
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await instance.database;
    return await db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await instance.database;
    return await db.delete('karyawan', where: 'id = ?', whereArgs: [id]);
  }

  // =========================================================================
  // METODE CRUD: TABEL PRODUK (MODUL M11)
  // =========================================================================

  Future<int> tambahProduk(Produk produk) async {
    final db = await instance.database;
    return await db.insert('produk', produk.toMap());
  }

  Future<List<Produk>> getAllProduk() async {
    final db = await instance.database;
    final result = await db.query('produk', orderBy: 'id DESC');
    return result.map((map) => Produk.fromMap(map)).toList();
  }

  Future<List<Produk>> getProdukByKategori(String kategori) async {
    final db = await instance.database;
    if (kategori == 'Semua') return await getAllProduk();
    final result = await db.query(
      'produk',
      where: 'kategori = ?',
      whereArgs: [kategori],
      orderBy: 'id DESC',
    );
    return result.map((map) => Produk.fromMap(map)).toList();
  }

  Future<List<Produk>> searchProduk(String keyword) async {
    final db = await instance.database;
    final result = await db.query(
      'produk',
      where: 'nama LIKE ?',
      whereArgs: ['%$keyword%'],
      orderBy: 'id DESC',
    );
    return result.map((map) => Produk.fromMap(map)).toList();
  }

  Future<int> updateProduk(Produk produk) async {
    final db = await instance.database;
    return await db.update(
      'produk',
      produk.toMap(),
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  Future<int> hapusProduk(int id) async {
    final db = await instance.database;
    return await db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countProduk() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM produk');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}