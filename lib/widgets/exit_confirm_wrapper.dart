import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ExitConfirmWrapper extends StatelessWidget {
  final int selectedIndex;
  final VoidCallback onBackToHome;
  final Widget child;

  const ExitConfirmWrapper({
    super.key,
    required this.selectedIndex,
    required this.onBackToHome,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // Jika bukan di tab Beranda, kembalikan ke Beranda dulu
        if (selectedIndex != 0) {
          onBackToHome();
          return;
        }

        // Jika sudah di tab Beranda, tanya konfirmasi keluar aplikasi
        final keluar = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text(
              'Keluar Aplikasi?',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF163B75),
              ),
            ),
            content: const Text(
              'Apakah Anda yakin ingin keluar dari aplikasi DAMPING?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text(
                  'Batal',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Keluar'),
              ),
            ],
          ),
        );

        if (keluar == true) {
          SystemNavigator.pop();
        }
      },
      child: child,
    );
  }
}