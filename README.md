# BAHARI MART
**Bahan Harian Lengkap & Praktis**

**BAHARI MART** adalah aplikasi Point of Sale (POS) dan manajemen toko sembako berbasis **Flutter** dan **SQLite** untuk memudahkan pencatatan penjualan harian, pemantauan stok barang, pengelolaan pelanggan member beserta titik GPS, hingga pencetakan struk dan ekspor laporan transaksi.

---

## Fitur Utama

### 1. Beranda & Katalog Cepat
- **Ringkasan Penjualan Real-Time**: Menampilkan total omzet dan jumlah faktur hari ini langsung dari SQLite.
- **Peringatan Stok Kritis**: Indikator dan notifikasi otomatis untuk produk yang menipis (`< 5`) maupun habis (`0`).
- **Pencarian & Filter Kategori**: Filter cepat berdasarkan kategori **Semua**, **Pokok**, **Bumbu**, dan **Instan**.
- **Pilih Produk Langsung ke Kasir**: Penambahan kuantitas produk (`+` / `-`) dari kartu Beranda yang otomatis diteruskan ke keranjang tab **Kasir**.

### 2. Kasir (Point of Sale / POS)
- **Sesi Kasir Aktif & Member Pelanggan**: Menampilkan kasir yang sedang bertugas serta pemilihan pelanggan umum atau member terdaftar.
- **Keranjang Belanja Dinamis**: Validasi otomatis terhadap batas stok, perhitungan diskon per produk, dan estimasi subtotal real-time.
- **Multi-Metode Pembayaran**: Mendukung pembayaran **TUNAI** (dengan tombol uang pas & nominal cepat serta hitung kembalian otomatis), **QRIS**, dan **TRANSFER**.
- **Kirim Struk Digital WhatsApp**: Opsi kirim ringkasan struk transaksi langsung ke nomor WhatsApp pelanggan terdaftar.

### 3. Manajemen Stok Produk
- Tambah, ubah, dan hapus data produk sembako beserta harga, satuan, stok, kategori, diskon persen, dan gambar produk.
- Pembaruan stok otomatis setiap kali transaksi kasir selesai diproses.

### 4. Riwayat Transaksi, Struk Thermal & Ekspor CSV
- Daftar faktur penjualan lengkap dengan detail item tiap transaksi.
- Pratinjau struk thermal **58mm** siap cetak.
- Ekspor rekap laporan transaksi ke format **CSV**.

### 5. Manajemen Toko, Karyawan & Pelanggan GPS
- Pengaturan profil toko **BAHARI MART** dan pergantian sesi kasir aktif.
- Pengelolaan data member pelanggan lengkap dengan nomor WhatsApp dan koordinat lokasi **GPS**.

---

## Struktur Proyek

```text
lib/
├── database/
│   └── database_helper.dart       # Manajemen database SQLite (produk, transaksi, pelanggan, karyawan)
├── helpers/
│   └── thermal_receipt_helper.dart # Utilitas tampilan gambar produk & format struk thermal 58mm
├── models/
│   ├── cart_item.dart              # Model item keranjang POS
│   ├── pelanggan.dart              # Model data member pelanggan & koordinat GPS
│   ├── produk.dart                 # Model produk sembako, diskon & status stok
│   └── transaksi.dart              # Model header & detail faktur transaksi
├── pages/
│   ├── dashboard_page.dart         # Halaman Beranda & pemilihan cepat produk
│   ├── kelola_pelanggan_page.dart  # Halaman manajemen member & lokasi GPS
│   ├── main_navigation_page.dart   # Navigasi utama 5 tab & sinkronisasi Beranda -> Kasir
│   ├── profil_toko_page.dart       # Halaman profil toko & pergantian kasir aktif
│   ├── riwayat_transaksi_page.dart # Halaman riwayat faktur, pratinjau struk & ekspor CSV
│   ├── splash_screen_page.dart     # Layar pembuka aplikasi
│   ├── stok_page.dart              # Halaman manajemen inventaris & stok produk
│   └── transaksi_pos_page.dart     # Halaman transaksi Kasir (POS) & pembayaran
└── main.dart                       # Entry point & konfigurasi tema BAHARI MART