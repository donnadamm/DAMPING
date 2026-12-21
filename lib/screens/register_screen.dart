import 'package:flutter/material.dart';
import '../services/auth_service.dart';

// ==========================================
// 1. HALAMAN PILIH JENIS AKUN
// ==========================================
class RegisterTypeScreen extends StatelessWidget {
  const RegisterTypeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Pilih Jenis Akun',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF246BCE),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Positioned(
            top: -60,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE8F1FF).withValues(alpha: 0.7),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE3EEFF).withValues(alpha: 0.5),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  const Icon(
                    Icons.app_registration_rounded,
                    size: 76,
                    color: Color(0xFF246BCE),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Daftar Sebagai',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0D2B5B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pilih jenis akun yang sesuai dengan peran Anda di sekolah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                  const SizedBox(height: 36),
                  _buildRoleCard(
                    title: 'Orang Tua / Wali',
                    subtitle: 'Pantau pelanggaran dan informasi anak',
                    icon: Icons.family_restroom,
                    isParent: true,
                    onTap: () => Navigator.pushNamed(context, '/register_parent'),
                  ),
                  const SizedBox(height: 16),
                  _buildRoleCard(
                    title: 'Guru / Staf',
                    subtitle: 'Catat, pantau, dan kelola pembinaan siswa',
                    icon: Icons.school,
                    isParent: false,
                    onTap: () => Navigator.pushNamed(context, '/register_guru'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isParent,
    required VoidCallback onTap,
  }) {
    const blue = Color(0xFF246BCE);
    final foreground = isParent ? const Color(0xFF0D2B5B) : Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isParent ? Colors.white : blue,
          borderRadius: BorderRadius.circular(16),
          border: isParent ? Border.all(color: blue, width: 1.5) : null,
          boxShadow: [
            BoxShadow(
              color: blue.withValues(alpha: isParent ? 0.1 : 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isParent
                    ? const Color(0xFFE8F1FF)
                    : Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: isParent ? blue : Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isParent ? Colors.black54 : Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: isParent ? blue : Colors.white,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 2. HALAMAN DAFTAR AKUN GURU / STAF
// ==========================================
class RegisterGuruScreen extends StatefulWidget {
  const RegisterGuruScreen({super.key});

  @override
  State<RegisterGuruScreen> createState() => _RegisterGuruScreenState();
}

class _RegisterGuruScreenState extends State<RegisterGuruScreen> {
  final _namaController = TextEditingController();
  final _nipController = TextEditingController();
  final _hpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String _selectedJabatan = 'Guru Mata Pelajaran';
  int? _selectedClassId;
  List<Map<String, Object?>> _classes = [];

  bool _isSaving = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  static const Color _headingBlue = Color(0xFF0D2B5B);
  static const List<String> _jabatanList = [
    'Guru Mata Pelajaran',
    'Wali Kelas',
    'Guru BK',
    'Staf Kesiswaan',
    'Wakil Kepala Sekolah',
  ];

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    final data = await AuthService.instance.getClasses();
    if (!mounted) return;
    setState(() => _classes = data);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nipController.dispose();
    _hpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _daftarGuru() async {
    if (_isSaving) return;

    final nama = _namaController.text.trim();
    final nip = _nipController.text.trim();
    final hp = _hpController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (nama.isEmpty || nip.isEmpty || hp.isEmpty || password.isEmpty) {
      _showMsg('Nama, NIP/NUPTK, Nomor HP, dan Password wajib diisi.',
          isError: true);
      return;
    }
    if (password.length < 6) {
      _showMsg('Password minimal 6 karakter.', isError: true);
      return;
    }
    if (password != confirm) {
      _showMsg('Konfirmasi password tidak cocok.', isError: true);
      return;
    }

    String positionLabel = _selectedJabatan;
    if (_selectedClassId != null) {
      final cls = _classes.firstWhere(
        (c) => (c['id'] as num?)?.toInt() == _selectedClassId,
        orElse: () => {},
      );
      if (cls.isNotEmpty) {
        positionLabel = '$_selectedJabatan - ${cls['name']}';
      }
    }

    setState(() => _isSaving = true);
    try {
      final error = await AuthService.instance.registerGuru(
        name: nama,
        nipOrNuptk: nip,
        position: positionLabel,
        classId: _selectedClassId,
        phone: hp,
        password: password,
      );
      if (!mounted) return;
      if (error != null) {
        _showMsg(error, isError: true);
        return;
      }
      await _showSuccessDialog(
        context,
        'Akun Guru/Staf berhasil dibuat. Silakan login menggunakan nomor HP dan password Anda.',
      );
    } catch (e) {
      if (mounted) _showMsg('Pendaftaran gagal: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Daftar Akun Guru / Staf'),
        backgroundColor: Colors.white,
        foregroundColor: _headingBlue,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLabel('Nama Lengkap *'),
            _buildField(
              controller: _namaController,
              icon: Icons.person_outline,
              hint: 'Contoh: Budi Santoso, S.Pd',
            ),
            const SizedBox(height: 16),
            _buildLabel('NIP / NUPTK *'),
            _buildField(
              controller: _nipController,
              icon: Icons.badge_outlined,
              hint: 'Masukkan NIP atau NUPTK',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            _buildLabel('Jabatan *'),
            DropdownButtonFormField<String>(
              initialValue: _selectedJabatan,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.work_outline, color: Color(0xFF246BCE)),
              ),
              items: _jabatanList
                  .map((j) => DropdownMenuItem(value: j, child: Text(j)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedJabatan = v);
              },
            ),
            const SizedBox(height: 16),
            _buildLabel('Kelas Wali (Opsional)'),
            DropdownButtonFormField<int?>(
              initialValue: _selectedClassId,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.class_outlined, color: Color(0xFF246BCE)),
              ),
              hint: const Text('Pilih kelas (jika wali kelas)'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Bukan Wali Kelas / Semua Kelas'),
                ),
                ..._classes.map(
                  (c) => DropdownMenuItem<int?>(
                    value: (c['id'] as num?)?.toInt(),
                    child: Text((c['name'] ?? '-').toString()),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _selectedClassId = v),
            ),
            const SizedBox(height: 16),
            _buildLabel('Nomor HP *'),
            _buildField(
              controller: _hpController,
              icon: Icons.phone_outlined,
              hint: 'Contoh: 081234567890',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            _buildLabel('Password *'),
            _buildField(
              controller: _passwordController,
              icon: Icons.lock_outline,
              hint: 'Minimal 6 karakter',
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildLabel('Konfirmasi Password *'),
            _buildField(
              controller: _confirmController,
              icon: Icons.lock_outline,
              hint: 'Ulangi password',
              obscureText: _obscureConfirm,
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
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _isSaving ? null : _daftarGuru,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Daftar & Simpan Akun'),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 3. HALAMAN DAFTAR AKUN ORANG TUA / WALI
// ==========================================
class RegisterParentScreen extends StatefulWidget {
  const RegisterParentScreen({super.key});

  @override
  State<RegisterParentScreen> createState() => _RegisterParentScreenState();
}

class _RegisterParentScreenState extends State<RegisterParentScreen> {
  final _namaController = TextEditingController();
  final _hpController = TextEditingController();
  final _nisController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String _hubungan = 'Ibu';
  List<Map<String, Object?>> _classes = [];
  List<Map<String, Object?>> _students = [];
  int? _selectedClassId;
  int? _selectedStudentId;

  bool _isLoadingData = true;
  bool _isSearching = false;
  bool _isSaving = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  static const Color _headingBlue = Color(0xFF0D2B5B);
  static const List<String> _hubunganList = ['Ayah', 'Ibu', 'Wali'];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      final classes = await AuthService.instance.getClasses();
      final students = await AuthService.instance.getStudentsWithClass();
      if (!mounted) return;
      setState(() {
        _classes = classes;
        _students = students;
        _isLoadingData = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  Future<void> _filterStudentsByClass(int? classId) async {
    final students = await AuthService.instance.getStudentsWithClass(
      classId: classId,
    );
    if (!mounted) return;
    setState(() {
      _selectedClassId = classId;
      _students = students;
      if (!_students.any((s) => (s['id'] as num?)?.toInt() == _selectedStudentId)) {
        _selectedStudentId = null;
      }
    });
  }

  Future<void> _cariSiswaByNis() async {
    final nis = _nisController.text.trim();
    if (nis.isEmpty) {
      _showMsg('Masukkan NIS anak terlebih dahulu.', isError: true);
      return;
    }

    setState(() => _isSearching = true);
    try {
      final found = await AuthService.instance.findStudentByNis(nis);
      if (!mounted) return;
      if (found == null) {
        _showMsg(
          'NIS tidak ditemukan. Pilih siswa dari daftar atau hubungi admin.',
          isError: true,
        );
        return;
      }
      setState(() {
        _selectedStudentId = (found['id'] as num?)?.toInt();
        _selectedClassId = (found['class_id'] as num?)?.toInt();
      });
      await _filterStudentsByClass(_selectedClassId);
      setState(() => _selectedStudentId = (found['id'] as num?)?.toInt());
      _showMsg('Siswa ditemukan: ${found['name']}');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _daftarOrangTua() async {
    if (_isSaving) return;

    final nama = _namaController.text.trim();
    final hp = _hpController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (nama.isEmpty || hp.isEmpty || password.isEmpty) {
      _showMsg('Nama lengkap, Nomor HP, dan Password wajib diisi.',
          isError: true);
      return;
    }
    if (password.length < 6) {
      _showMsg('Password minimal 6 karakter.', isError: true);
      return;
    }
    if (password != confirm) {
      _showMsg('Konfirmasi password tidak cocok.', isError: true);
      return;
    }
    if (_selectedStudentId == null) {
      _showMsg('Silakan cari NIS atau pilih data anak terlebih dahulu.',
          isError: true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final error = await AuthService.instance.registerParent(
        name: nama,
        relation: _hubungan,
        phone: hp,
        password: password,
        studentId: _selectedStudentId!,
      );
      if (!mounted) return;
      if (error != null) {
        _showMsg(error, isError: true);
        return;
      }
      await _showSuccessDialog(
        context,
        'Akun Orang Tua/Wali berhasil dibuat dan dihubungkan dengan data siswa.',
      );
    } catch (e) {
      if (mounted) _showMsg('Pendaftaran gagal: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hpController.dispose();
    _nisController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Daftar Akun Orang Tua'),
        backgroundColor: Colors.white,
        foregroundColor: _headingBlue,
        elevation: 0,
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Nama Lengkap Orang Tua / Wali *'),
                  _buildField(
                    controller: _namaController,
                    icon: Icons.person_outline,
                    hint: 'Masukkan nama lengkap',
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Hubungan dengan Siswa *'),
                  DropdownButtonFormField<String>(
                    initialValue: _hubungan,
                    decoration: const InputDecoration(
                      prefixIcon:
                          Icon(Icons.family_restroom, color: Color(0xFF246BCE)),
                    ),
                    items: _hubunganList
                        .map((h) => DropdownMenuItem(value: h, child: Text(h)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _hubungan = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Nomor HP *'),
                  _buildField(
                    controller: _hpController,
                    icon: Icons.phone_outlined,
                    hint: '081xxxxxxxxxx',
                    keyboardType: TextInputType.phone,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Divider(),
                  ),
                  const Text(
                    'Hubungkan Data Anak (Siswa)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _headingBlue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildLabel('Cari Berdasarkan NIS Anak'),
                  Row(
                    children: [
                      Expanded(
                        child: _buildField(
                          controller: _nisController,
                          icon: Icons.badge_outlined,
                          hint: 'Masukkan NIS anak',
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSearching ? null : _cariSiswaByNis,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(74, 50),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: _isSearching
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Cari'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildLabel('Filter Kelas'),
                  DropdownButtonFormField<int?>(
                    initialValue: _selectedClassId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon:
                          Icon(Icons.class_outlined, color: Color(0xFF246BCE)),
                    ),
                    hint: const Text('Semua Kelas'),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Semua Kelas'),
                      ),
                      ..._classes.map(
                        (c) => DropdownMenuItem<int?>(
                          value: (c['id'] as num?)?.toInt(),
                          child: Text((c['name'] ?? '-').toString()),
                        ),
                      ),
                    ],
                    onChanged: _filterStudentsByClass,
                  ),
                  const SizedBox(height: 14),
                  _buildLabel('Pilih Siswa *'),
                  DropdownButtonFormField<int?>(
                    initialValue: _students.any(
                      (s) => (s['id'] as num?)?.toInt() == _selectedStudentId,
                    )
                        ? _selectedStudentId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon:
                          Icon(Icons.person_search, color: Color(0xFF246BCE)),
                    ),
                    hint: const Text('Pilih nama anak'),
                    items: _students.map((s) {
                      final id = (s['id'] as num?)?.toInt();
                      final cls = (s['class_name'] ?? '-').toString();
                      return DropdownMenuItem<int?>(
                        value: id,
                        child: Text(
                          '${s['name']} ($cls • NIS: ${s['nis']})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedStudentId = v;
                        final match = _students.firstWhere(
                          (s) => (s['id'] as num?)?.toInt() == v,
                          orElse: () => {},
                        );
                        if (match.isNotEmpty) {
                          _nisController.text = (match['nis'] ?? '').toString();
                        }
                      });
                    },
                  ),
                  if (_students.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Belum ada data siswa di database. Hubungi Admin sekolah untuk menambahkan data siswa.',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Divider(),
                  ),
                  _buildLabel('Password *'),
                  _buildField(
                    controller: _passwordController,
                    icon: Icons.lock_outline,
                    hint: 'Minimal 6 karakter',
                    obscureText: _obscurePassword,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Konfirmasi Password *'),
                  _buildField(
                    controller: _confirmController,
                    icon: Icons.lock_outline,
                    hint: 'Ulangi password',
                    obscureText: _obscureConfirm,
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
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _daftarOrangTua,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Daftar Sekarang'),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }
}

// ==========================================
// 4. WIDGET BANTUAN BERSAMA
// ==========================================
Widget _buildLabel(String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 13,
        color: Color(0xFF0D2B5B),
      ),
    ),
  );
}

Widget _buildField({
  required TextEditingController controller,
  required IconData icon,
  required String hint,
  TextInputType keyboardType = TextInputType.text,
  bool obscureText = false,
  Widget? suffixIcon,
}) {
  return TextField(
    controller: controller,
    keyboardType: keyboardType,
    obscureText: obscureText,
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF246BCE)),
      suffixIcon: suffixIcon,
    ),
  );
}

Future<void> _showSuccessDialog(BuildContext context, String message) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.all(24),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.green, size: 60),
          const SizedBox(height: 16),
          const Text(
            'Pendaftaran Berhasil!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0D2B5B),
            ),
          ),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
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
    ),
  );
}
