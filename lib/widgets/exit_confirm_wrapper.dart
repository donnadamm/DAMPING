import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dialog konfirmasi keluar akun (Logout) untuk Profil Admin, Guru, & Orang Tua
Future<bool> showLogoutConfirmDialog(BuildContext context) async {
  final result = await _showAnimatedConfirmDialog(
    context: context,
    title: 'Keluar Akun?',
    message: 'Apakah Anda yakin ingin keluar dari akun ini?',
    confirmLabel: 'Keluar',
    cancelLabel: 'Batal',
    icon: Icons.logout_rounded,
  );
  return result == true;
}

/// Fungsi internal agar Exit & Logout punya tampilan, animasi, dan hover yang sama
Future<bool?> _showAnimatedConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  required IconData icon,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup dialog',
    barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return _AnimatedConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        icon: icon,
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, dialogChild) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 3.5 * curved.value,
          sigmaY: 3.5 * curved.value,
        ),
        child: FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
            child: dialogChild,
          ),
        ),
      );
    },
  );
}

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

        if (selectedIndex != 0) {
          onBackToHome();
          return;
        }

        final keluar = await _showAnimatedConfirmDialog(
          context: context,
          title: 'Keluar Aplikasi?',
          message: 'Apakah Anda yakin ingin keluar dari aplikasi DAMPING?',
          confirmLabel: 'Keluar',
          cancelLabel: 'Batal',
          icon: Icons.logout_rounded,
        );

        if (keluar == true) {
          SystemNavigator.pop();
        }
      },
      child: child,
    );
  }
}

class _AnimatedConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final IconData icon;

  const _AnimatedConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 30),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFFE4E6),
                    width: 4,
                  ),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFFE11D48),
                  size: 26,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF163B75),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _InteractiveDialogButton(
                      label: cancelLabel,
                      backgroundColor: const Color(0xFFF8FAFC),
                      hoverColor: const Color(0xFFF1F5F9),
                      textColor: const Color(0xFF475569),
                      borderColor: const Color(0xFFE2E8F0),
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InteractiveDialogButton(
                      label: confirmLabel,
                      backgroundColor: const Color(0xFFE11D48),
                      hoverColor: const Color(0xFFBE123C),
                      textColor: Colors.white,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InteractiveDialogButton extends StatefulWidget {
  final String label;
  final Color backgroundColor;
  final Color hoverColor;
  final Color textColor;
  final Color? borderColor;
  final VoidCallback onTap;

  const _InteractiveDialogButton({
    required this.label,
    required this.backgroundColor,
    required this.hoverColor,
    required this.textColor,
    this.borderColor,
    required this.onTap,
  });

  @override
  State<_InteractiveDialogButton> createState() =>
      _InteractiveDialogButtonState();
}

class _InteractiveDialogButtonState extends State<_InteractiveDialogButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final activeColor =
        (_isPressed || _isHovered) ? widget.hoverColor : widget.backgroundColor;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: activeColor,
              borderRadius: BorderRadius.circular(14),
              border: widget.borderColor != null
                  ? Border.all(color: widget.borderColor!)
                  : null,
            ),
            child: Text(
              widget.label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: widget.textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
