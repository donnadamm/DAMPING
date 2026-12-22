import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _step = 0; // 0: phone, 1: code verification, 2: reset password
  String _generatedCode = '';
  bool _isProcessing = false;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  static const Color _primaryBlue = Color(0xFF246BCE);
  static const Color _deepBlue = Color(0xFF163B75);
  static const Color _bgColor = Color(0xFFF5F8FC);

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor:
            isError ? const Color(0xFFE11D48) : const Color(0xFF16A34A),
      ),
    );
  }

  Future<void> _sendCode() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 8) {
      _showSnack('Masukkan nomor HP yang valid.', isError: true);
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final exists = await AuthService.instance.isPhoneRegistered(phone);
      if (!mounted) return;
      if (!exists) {
        _showSnack('Nomor HP belum terdaftar di sistem DAMPING.',
            isError: true);
        return;
      }

      final code = (100000 + Random().nextInt(899999)).toString();
      setState(() {
        _generatedCode = code;
        _step = 1;
      });
      _showSnack('Kode verifikasi simulasi: $code');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _verifyCode() {
    if (_codeController.text.trim() != _generatedCode) {
      _showSnack('Kode verifikasi tidak sesuai.', isError: true);
      return;
    }
    setState(() => _step = 2);
    _showSnack('Verifikasi berhasil. Silakan buat password baru.');
  }

  Future<void> _saveNewPassword() async {
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (newPass.length < 6) {
      _showSnack('Password baru minimal 6 karakter.', isError: true);
      return;
    }
    if (newPass != confirmPass) {
      _showSnack('Konfirmasi password tidak cocok.', isError: true);
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final info = await AuthService.instance.resetPasswordByPhone(
        phone: _phoneController.text,
        newPassword: newPass,
      );
      if (!mounted) return;

      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'Berhasil',
        barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.35),
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (ctx, animation, secondaryAnimation) {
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
                        color: const Color(0xFFECFDF5),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFD1FAE5),
                          width: 4,
                        ),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF16A34A),
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Password Diperbarui',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _deepBlue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      info ??
                          'Password akun Anda berhasil diatur ulang. Silakan login menggunakan password baru.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _InteractiveActionButton(
                      label: 'Kembali ke Login',
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/login',
                          (route) => false,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        transitionBuilder: (ctx, animation, secondaryAnimation, child) {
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
                scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
                child: child,
              ),
            ),
          );
        },
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  InputDecoration _inputStyle({
    required String label,
    String? hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
      prefixIcon: Icon(icon, color: _primaryBlue, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primaryBlue, width: 1.5),
      ),
    );
  }

  Widget _buildStepIndicator() {
    const labels = ['Nomor HP', 'Verifikasi', 'Password'];

    return Row(
      children: List.generate(labels.length * 2 - 1, (index) {
        if (index.isOdd) {
          final isDone = _step > index ~/ 2;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              height: 2.5,
              margin: const EdgeInsets.only(bottom: 18, left: 4, right: 4),
              decoration: BoxDecoration(
                color: isDone ? _primaryBlue : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          );
        }

        final stepIdx = index ~/ 2;
        final isActive = _step == stepIdx;
        final isDone = _step > stepIdx;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive || isDone ? _primaryBlue : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isActive || isDone
                      ? _primaryBlue
                      : const Color(0xFFCBD5E1),
                  width: 1.6,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: _primaryBlue.withValues(alpha: 0.28),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: isDone
                  ? const Icon(Icons.check_rounded,
                      size: 16, color: Colors.white)
                  : Text(
                      '${stepIdx + 1}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color:
                            isActive ? Colors.white : const Color(0xFF64748B),
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              labels[stepIdx],
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? _deepBlue : const Color(0xFF64748B),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildStepContent() {
    if (_step == 0) {
      return Column(
        key: const ValueKey(0),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: _inputStyle(
              label: 'Nomor HP Terdaftar',
              hint: 'Contoh: 081234567890',
              icon: Icons.phone_outlined,
            ),
          ),
          const SizedBox(height: 20),
          _InteractiveActionButton(
            label: 'Kirim Kode Verifikasi',
            isLoading: _isProcessing,
            onTap: _sendCode,
          ),
        ],
      );
    }

    if (_step == 1) {
      return Column(
        key: const ValueKey(1),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: _primaryBlue, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: _deepBlue,
                      ),
                      children: [
                        const TextSpan(text: 'Mode Simulasi — Kode Anda: '),
                        TextSpan(
                          text: _generatedCode,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: _primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          TextField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 6,
              color: _deepBlue,
            ),
            decoration: _inputStyle(
              label: 'Kode Verifikasi (6 Digit)',
              icon: Icons.verified_user_outlined,
            ),
          ),
          const SizedBox(height: 14),
          _InteractiveActionButton(
            label: 'Verifikasi Kode',
            onTap: _verifyCode,
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => setState(() => _step = 0),
            style:
                TextButton.styleFrom(foregroundColor: const Color(0xFF64748B)),
            child: const Text(
              'Ubah Nomor HP',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }

    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _newPasswordController,
          obscureText: _obscureNew,
          decoration: _inputStyle(
            label: 'Password Baru',
            hint: 'Minimal 6 karakter',
            icon: Icons.lock_outline,
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscureNew = !_obscureNew),
              icon: Icon(
                _obscureNew
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF64748B),
                size: 20,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _confirmPasswordController,
          obscureText: _obscureConfirm,
          decoration: _inputStyle(
            label: 'Konfirmasi Password Baru',
            icon: Icons.lock_outline,
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              icon: Icon(
                _obscureConfirm
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF64748B),
                size: 20,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _InteractiveActionButton(
          label: 'Simpan Password Baru',
          isLoading: _isProcessing,
          onTap: _saveNewPassword,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Pulihkan Kata Sandi',
      'Verifikasi Kode',
      'Atur Password Baru',
    ];
    final subtitles = [
      'Masukkan nomor HP yang terdaftar untuk menerima kode verifikasi simulasi.',
      'Masukkan 6 digit kode verifikasi yang dikirimkan (simulasi lokal).',
      'Buat password baru yang kuat minimal 6 karakter.',
    ];
    final icons = [
      Icons.lock_reset_rounded,
      Icons.mark_email_read_outlined,
      Icons.password_rounded,
    ];

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text(
          'Lupa Password',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: _deepBlue,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),
                  // Ikon dengan ring lembut + transisi halus
                  Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale:
                            Tween<double>(begin: 0.85, end: 1.0).animate(anim),
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: Container(
                        key: ValueKey(_step),
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: _primaryBlue.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _primaryBlue.withValues(alpha: 0.14),
                            width: 6,
                          ),
                        ),
                        child: Icon(
                          icons[_step],
                          size: 32,
                          color: _primaryBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Column(
                      key: ValueKey('header_$_step'),
                      children: [
                        Text(
                          titles[_step],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: _deepBlue,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitles[_step],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF64748B),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: _buildStepIndicator(),
                  ),
                  const SizedBox(height: 20),
                  // Kartu Form Utama
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF0F172A).withValues(alpha: 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.06, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: _buildStepContent(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveActionButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  const _InteractiveActionButton({
    required this.label,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  State<_InteractiveActionButton> createState() =>
      _InteractiveActionButtonState();
}

class _InteractiveActionButtonState extends State<_InteractiveActionButton> {
  static const Color _primaryBlue = Color(0xFF246BCE);
  static const Color _hoverBlue = Color(0xFF1B56A8);

  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.isLoading;
    final bgColor = disabled
        ? _primaryBlue.withValues(alpha: 0.65)
        : (_isPressed || _isHovered ? _hoverBlue : _primaryBlue);

    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: disabled ? null : (_) => setState(() => _isPressed = true),
        onTapUp: disabled
            ? null
            : (_) {
                setState(() => _isPressed = false);
                widget.onTap();
              },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              boxShadow: disabled
                  ? null
                  : [
                      BoxShadow(
                        color: _primaryBlue.withValues(
                          alpha: _isHovered ? 0.34 : 0.22,
                        ),
                        blurRadius: _isHovered ? 16 : 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: disabled
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
