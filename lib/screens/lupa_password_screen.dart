import 'dart:math';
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
  static const Color _deepBlue = Color(0xFF0D2B5B);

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
        backgroundColor: isError ? Colors.redAccent : Colors.green,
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
        _showSnack('Nomor HP belum terdaftar di sistem DAMPING.', isError: true);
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

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text(
            'Password Diperbarui',
            style: TextStyle(color: _deepBlue, fontWeight: FontWeight.bold),
          ),
          content: Text(
            info ??
                'Password akun Anda berhasil diatur ulang. Silakan login menggunakan password baru.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              },
              child: const Text('Kembali ke Login'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Lupa Password'),
        backgroundColor: Colors.white,
        foregroundColor: _deepBlue,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_reset_rounded, size: 76, color: _primaryBlue),
            const SizedBox(height: 16),
            Text(
              _step == 0
                  ? 'Pulihkan Kata Sandi'
                  : _step == 1
                      ? 'Verifikasi Kode'
                      : 'Atur Password Baru',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _deepBlue,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _step == 0
                  ? 'Masukkan nomor HP yang terdaftar untuk menerima kode verifikasi simulasi.'
                  : _step == 1
                      ? 'Masukkan 6 digit kode verifikasi yang dikirimkan (simulasi lokal).'
                      : 'Buat password baru yang kuat minimal 6 karakter.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54, height: 1.4),
            ),
            const SizedBox(height: 24),
            if (_step == 0) ...[
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor HP Terdaftar',
                  hintText: 'Contoh: 081234567890',
                  prefixIcon: Icon(Icons.phone_outlined, color: _primaryBlue),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isProcessing ? null : _sendCode,
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Kirim Kode Verifikasi'),
              ),
            ],
            if (_step == 1) ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFB8D5FF)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: _primaryBlue),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mode Simulasi: Kode verifikasi Anda adalah $_generatedCode',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _deepBlue,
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
                decoration: const InputDecoration(
                  labelText: 'Kode Verifikasi (6 Digit)',
                  prefixIcon:
                      Icon(Icons.verified_user_outlined, color: _primaryBlue),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _verifyCode,
                child: const Text('Verifikasi Kode'),
              ),
              TextButton(
                onPressed: () => setState(() => _step = 0),
                child: const Text('Ubah Nomor HP'),
              ),
            ],
            if (_step == 2) ...[
              TextField(
                controller: _newPasswordController,
                obscureText: _obscureNew,
                decoration: InputDecoration(
                  labelText: 'Password Baru',
                  hintText: 'Minimal 6 karakter',
                  prefixIcon:
                      const Icon(Icons.lock_outline, color: _primaryBlue),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                    icon: Icon(
                      _obscureNew
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  labelText: 'Konfirmasi Password Baru',
                  prefixIcon:
                      const Icon(Icons.lock_outline, color: _primaryBlue),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isProcessing ? null : _saveNewPassword,
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan Password Baru'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
