import 'dart:async';
import 'package:flutter/material.dart';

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

  static const Color _skyBlueTop = Color(0xFF5CA4F6);
  static const Color _primaryBlueBottom = Color(0xFF246BCE);
  static const Color _titleNavy = Color(0xFF0D2B5B);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.90,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _controller.forward();

    _navigationTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    });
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
            // 1. Latar belakang LinearGradient vertikal
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _skyBlueTop,
                    _primaryBlueBottom,
                  ],
                ),
              ),
              child: SizedBox.expand(),
            ),

            // 2. Aksen lengkungan halus transparan di sisi kanan atas
            const Positioned(
              top: 0,
              right: 0,
              left: 0,
              height: 220,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _TopRightArcPainter(),
                ),
              ),
            ),

            // 3. Gelombang lembut berlapis semi-transparan di bagian bawah
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 210,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _BottomWavePainter(),
                ),
              ),
            ),

            // 4. Konten utama (Logo, Judul, Subjudul, Tagline)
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
                          // Logo Utama DAMPING (130x130 px)
                          Image.asset(
                            'assets/android_fg.png',
                            width: 130,
                            height: 130,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.school_rounded,
                                  size: 72,
                                  color: Colors.white,
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: 16),

                          // a) Judul: DAMPING
                          const Text(
                            'DAMPING',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.5,
                              color: _titleNavy,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // b) Subjudul (2 baris rapi dengan Padding horizontal)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              'Digitalisasi Administrasi Monitoring\ndan Pendampingan',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.95),
                                height: 1.45,
                              ),
                            ),
                          ),

                          // c) Tagline
                          const SizedBox(height: 28),
                          const Text(
                            'Catat. Pantau. Dampingi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                              color: Colors.white,
                            ),
                          ),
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

/// Aksen lengkungan halus semi-transparan di sisi kanan atas.
class _TopRightArcPainter extends CustomPainter {
  const _TopRightArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final outerArc = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;

    final innerArc = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final pathOuter = Path()
      ..moveTo(size.width * 0.42, 0)
      ..quadraticBezierTo(
        size.width * 0.58,
        size.height * 0.72,
        size.width,
        size.height * 0.85,
      )
      ..lineTo(size.width, 0)
      ..close();

    final pathInner = Path()
      ..moveTo(size.width * 0.62, 0)
      ..quadraticBezierTo(
        size.width * 0.74,
        size.height * 0.45,
        size.width,
        size.height * 0.54,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(pathOuter, outerArc);
    canvas.drawPath(pathInner, innerArc);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gelombang lembut berlapis semi-transparan putih di bagian bawah layar.
class _BottomWavePainter extends CustomPainter {
  const _BottomWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final backWave = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final middleWave = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final frontWave = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    final backPath = Path()
      ..moveTo(0, size.height * 0.30)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.08,
        size.width * 0.52,
        size.height * 0.62,
        size.width * 0.78,
        size.height * 0.42,
      )
      ..cubicTo(
        size.width * 0.90,
        size.height * 0.32,
        size.width * 0.96,
        size.height * 0.26,
        size.width,
        size.height * 0.30,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final middlePath = Path()
      ..moveTo(0, size.height * 0.56)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.80,
        size.width * 0.55,
        size.height * 0.36,
        size.width,
        size.height * 0.52,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final frontPath = Path()
      ..moveTo(0, size.height * 0.74)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.60,
        size.width * 0.66,
        size.height * 0.92,
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(backPath, backWave);
    canvas.drawPath(middlePath, middleWave);
    canvas.drawPath(frontPath, frontWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
