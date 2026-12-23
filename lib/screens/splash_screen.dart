import 'dart:async';
import 'package:flutter/material.dart';
import '../services/session_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navigationTimer;
  bool _hasNavigated = false;
  Future<UserSession?>? _restoreFuture;

  static const Color _titleNavy = Color(0xFF0A3977);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();

    // Mulai restore sesi paralel agar tidak menambah jeda setelah timer habis
    _restoreFuture = SessionService.instance.restoreSession();

    _navigationTimer = Timer(
      const Duration(milliseconds: 1400),
      () {
        unawaited(_navigateAfterSplash());
      },
    );
  }

  Future<void> _navigateAfterSplash() async {
    if (_hasNavigated || !mounted) return;

    UserSession? user;
    try {
      user = await (_restoreFuture ?? SessionService.instance.restoreSession())
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      user = SessionService.instance.currentUser;
    }

    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final route = switch (user?.role) {
      'admin' => '/dashboard_admin',
      'guru' => '/dashboard_guru',
      'parent' || 'orang_tua' => '/dashboard_parent',
      _ => '/login',
    };

    Navigator.pushReplacementNamed(context, route);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          children: [
            // 1. Base gradasi biru lembut dengan cahaya menyebar di tengah
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF4794F2),
                    Color(0xFF69AEFA),
                    Color(0xFF3E8CEE),
                    Color(0xFF2874E6),
                  ],
                  stops: [0.0, 0.35, 0.70, 1.0],
                ),
              ),
              child: SizedBox.expand(),
            ),

            // 2. Soft Radial Light di area tengah (tanpa batas lingkaran kaku)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.18),
                  radius: 0.85,
                  colors: [
                    Color(0xAAE6F3FF),
                    Color(0x44A9D4FF),
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.50, 1.0],
                ),
              ),
              child: SizedBox.expand(),
            ),

            // 3. Aksen lengkungan halus transparan di sisi kanan atas
            const Positioned(
              top: 0,
              right: 0,
              left: 0,
              height: 280,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _TopSoftCloudPainter(),
                ),
              ),
            ),

            // 4. Gelombang bawah lembut berlapis & saling menyilang
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 280,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SoftBottomWavePainter(),
                ),
              ),
            ),

            // 5. Konten Utama
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Logo tanpa lingkaran pembungkus kaku
                          Image.asset(
                            'assets/android_fg.png',
                            width: 190,
                            height: 190,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.school_rounded,
                                size: 110,
                                color: Colors.white,
                              );
                            },
                          ),

                          const SizedBox(height: 10),

                          // Judul: DAMPING
                          const Text(
                            'DAMPING',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.8,
                              color: _titleNavy,
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Subjudul lembut
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'Digitalisasi Administrasi Monitoring\ndan Pendampingan',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.94),
                                height: 1.4,
                              ),
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Tagline
                          const Text(
                            'Catat. Pantau. Dampingi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: Colors.white,
                            ),
                          ),

                          // Dorong sedikit ke atas agar seimbang dengan ombak bawah
                          const SizedBox(height: 48),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopSoftCloudPainter extends CustomPainter {
  const _TopSoftCloudPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width * 0.65, size.height * 0.52)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.30,
        size.width,
        size.height * 0.28,
      )
      ..lineTo(size.width, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.70,
        size.width * 0.65,
        size.height * 0.52,
      )
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SoftBottomWavePainter extends CustomPainter {
  const _SoftBottomWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wave1 = Paint()
      ..color = const Color(0xFFB3DAFF).withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    final wave2 = Paint()
      ..color = const Color(0xFF91C7FF).withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    final wave3 = Paint()
      ..color = const Color(0xFF69AEFF).withValues(alpha: 0.20)
      ..style = PaintingStyle.fill;

    // Gelombang besar dari kiri melengkung ke kanan bawah
    final path1 = Path()
      ..moveTo(0, size.height * 0.18)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.10,
        size.width * 0.55,
        size.height * 0.55,
        size.width,
        size.height * 0.76,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    // Gelombang besar dari kanan melengkung ke kiri bawah (menyilang)
    final path2 = Path()
      ..moveTo(0, size.height * 0.70)
      ..cubicTo(
        size.width * 0.42,
        size.height * 0.65,
        size.width * 0.70,
        size.height * 0.16,
        size.width,
        size.height * 0.34,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    // Lapisan dasar lembut
    final path3 = Path()
      ..moveTo(0, size.height * 0.52)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.96,
        size.width,
        size.height * 0.48,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path1, wave1);
    canvas.drawPath(path2, wave2);
    canvas.drawPath(path3, wave3);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
