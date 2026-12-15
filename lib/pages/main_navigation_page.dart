import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'profil_toko_page.dart';
import 'riwayat_transaksi_page.dart';
import 'stok_page.dart';
import 'transaksi_pos_page.dart';

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _currentIndex = 0;

  final GlobalKey<DashboardPageState> _dashboardKey =
      GlobalKey<DashboardPageState>();
  final GlobalKey<TransaksiPosPageState> _posKey =
      GlobalKey<TransaksiPosPageState>();
  final GlobalKey<RiwayatTransaksiPageState> _riwayatKey =
      GlobalKey<RiwayatTransaksiPageState>();

  late final List<Widget> _pages = [
    DashboardPage(
      key: _dashboardKey,
      onBukaKasir: () => _pindahKeKasirDenganPilihan(),
    ),
    TransaksiPosPage(key: _posKey),
    const StokPage(),
    RiwayatTransaksiPage(key: _riwayatKey),
    const ProfilTokoPage(),
  ];

  void _pindahKeKasirDenganPilihan() {
    final dashboardState = _dashboardKey.currentState;
    final pilihan = dashboardState?.getPilihanProdukTerpilih() ?? {};

    setState(() {
      _currentIndex = 1;
    });

    _posKey.currentState?.muatSesiKasirDanPelanggan();
    _posKey.currentState?.muatKatalogProduk();
    if (pilihan.isNotEmpty) {
      _posKey.currentState?.terimaPilihanDariBeranda(pilihan);
      dashboardState?.bersihkanPilihanTerpilih();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaCreamBg,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: warnaCardSurface,
          border: Border(
            top: BorderSide(
              color: warnaForestGreen.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            if (index == 1) {
              _pindahKeKasirDenganPilihan();
              return;
            }
            setState(() {
              _currentIndex = index;
            });
            if (index == 0) {
              _dashboardKey.currentState?.muatDataProduk();
            } else if (index == 3) {
              _riwayatKey.currentState?.muatDataRiwayat();
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: warnaCardSurface,
          elevation: 0,
          selectedItemColor: warnaForestGreen,
          unselectedItemColor: warnaForestGreen.withValues(alpha: 0.45),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.point_of_sale_outlined),
              activeIcon: Icon(Icons.point_of_sale_rounded),
              label: 'Kasir',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2_rounded),
              label: 'Stok',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.store_outlined),
              activeIcon: Icon(Icons.store_rounded),
              label: 'Toko',
            ),
          ],
        ),
      ),
    );
  }
}