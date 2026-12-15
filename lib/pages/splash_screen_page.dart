import 'dart:async';

import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'main_navigation_page.dart';

class SplashScreenPage extends StatefulWidget {
  const SplashScreenPage({super.key});

  @override
  State<SplashScreenPage> createState() => _SplashScreenPageState();
}

class _SplashScreenPageState extends State<SplashScreenPage>
    with SingleTickerProviderStateMixin {
  int _durasiDetik = 10;
  Timer? _timer;
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
    _mulaiHitungMundur();
  }

  void _mulaiHitungMundur() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_durasiDetik > 1) {
        setState(() {
          _durasiDetik--;
        });
      } else {
        _timer?.cancel();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationPage()),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaHeaderBeige,
      body: Stack(
        children: [
          // Lingkaran dekoratif sudut KANAN ATAS (seimbang & kontras lembut)
          Positioned(
            top: -85,
            right: -75,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: warnaAccentOrange.withValues(alpha: 0.11),
              ),
            ),
          ),
          Positioned(
            top: -40,
            right: -115,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: warnaForestGreen.withValues(alpha: 0.07),
              ),
            ),
          ),

          // Lingkaran dekoratif sudut KIRI BAWAH (simetris dengan kanan atas)
          Positioned(
            bottom: -85,
            left: -75,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: warnaAccentOrange.withValues(alpha: 0.11),
              ),
            ),
          ),
          Positioned(
            bottom: -40,
            left: -115,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: warnaForestGreen.withValues(alpha: 0.07),
              ),
            ),
          ),

          // Konten Utama di Tengah
          Center(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Memangkas ruang kosong atas-bawah logo_bahari.jpg agar rapat dengan teks
                      ClipRect(
                        child: Align(
                          alignment: Alignment.center,
                          heightFactor: 0.46,
                          child: SizedBox(
                            width: 280,
                            child: Image.asset(
                              'assets/images/logo_bahari.jpg',
                              fit: BoxFit.contain,
                              color: warnaHeaderBeige,
                              colorBlendMode: BlendMode.multiply,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.storefront_rounded,
                                size: 80,
                                color: warnaForestGreen,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Tipografi Estetik Editorial: BAHARI MART
                      const Text(
                        'BAHARI MART',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: warnaForestGreen,
                          letterSpacing: 3.2,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Garis Aksen Minimalis dengan Ikon Keranjang
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 36,
                            height: 2,
                            decoration: BoxDecoration(
                              color: warnaForestGreen.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              Icons.shopping_cart_rounded,
                              size: 16,
                              color: warnaAccentOrange,
                            ),
                          ),
                          Container(
                            width: 36,
                            height: 2,
                            decoration: BoxDecoration(
                              color: warnaForestGreen.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Tagline Kapsul Estetik
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: warnaAccentOrange,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: warnaAccentOrange.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Kebutuhan Lengkap, Belanja Praktis',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontStyle: FontStyle.italic,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),

                      // Indikator Memuat
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          color: warnaForestGreen,
                          strokeWidth: 3.0,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Menyiapkan Aplikasi ($_durasiDetik detik)...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                          color: warnaForestGreen.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}