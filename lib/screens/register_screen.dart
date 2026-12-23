import 'package:flutter/material.dart';
import '../services/auth_service.dart';

// ==========================================
// 1. HALAMAN PILIH JENIS AKUN
// ==========================================
class RegisterTypeScreen extends StatelessWidget {
  const RegisterTypeScreen({super.key});

  static const Color _primaryBlue = Color(0xFF246BCE);
  static const Color _deepBlue = Color(0xFF163B75);
  static const Color _warmOrange = Color(0xFFEA580C);
  static const Color _bgColor = Color(0xFFF5F8FC);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text(
          'Pilih Jenis Akun',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: _deepBlue,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - value)),
                    child: child,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _deepBlue.withValues(alpha: 0.08),
                              blurRadius: 22,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/android_fg.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.school_rounded,
                              size: 40,
                              color: _primaryBlue,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Daftar Sebagai',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: _deepBlue,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Pilih jenis akun yang sesuai dengan peran Anda di sekolah.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF64748B),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _RoleSelectionCard(
                      title: 'Orang Tua / Wali',
                      subtitle:
                          'Pantau pelanggaran, poin, dan informasi anak secara langsung.',
                      icon: Icons.family_restroom_rounded,
                      accentColor: _warmOrange,
                      accentBg: const Color(0xFFFFF7ED),
                      badgeText: 'Wali Siswa',
                      onTap: () =>
                          Navigator.pushNamed(context, '/register_parent'),
                    ),
                    const SizedBox(height: 14),
                    _RoleSelectionCard(
                      title: 'Guru / Staf',
                      subtitle:
                          'Catat, pantau, dan kelola pembinaan kedisiplinan siswa.',
                      icon: Icons.school_rounded,
                      accentColor: _primaryBlue,
                      accentBg: const Color(0xFFEFF6FF),
                      badgeText: 'Pendidik',
                      onTap: () =>
                          Navigator.pushNamed(context, '/register_guru'),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Sudah punya akun? ',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Text(
                            'Masuk',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleSelectionCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color accentBg;
  final String badgeText;
  final VoidCallback onTap;

  const _RoleSelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.accentBg,
    required this.badgeText,
    required this.onTap,
  });

  @override
  State<_RoleSelectionCard> createState() => _RoleSelectionCardState();
}

class _RoleSelectionCardState extends State<_RoleSelectionCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final active = _isHovered || _isPressed;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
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
          scale: _isPressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: active
                    ? widget.accentColor.withValues(alpha: 0.65)
                    : const Color(0xFFE2E8F0),
                width: active ? 1.5 : 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: active
                      ? widget.accentColor.withValues(alpha: 0.14)
                      : const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: active ? 20 : 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: widget.accentBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.accentColor,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.title,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF163B75),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: widget.accentBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              widget.badgeText,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: widget.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color:
                        active ? widget.accentColor : const Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: active ? Colors.white : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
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
              hint: 'Contoh: Budi Santoso, S.Pd',
            ),
            const SizedBox(height: 16),
            _buildLabel('NIP / NUPTK *'),
            _buildField(
              controller: _nipController,
              hint: 'Masukkan NIP atau NUPTK',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            _buildLabel('Jabatan *'),
            DropdownButtonFormField<String>(
              initialValue: _selectedJabatan,
              isExpanded: true,
              decoration: const InputDecoration(),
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
              decoration: const InputDecoration(),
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
              hint: 'Contoh: 081234567890',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            _buildLabel('Password *'),
            _buildField(
              controller: _passwordController,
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
      if (!_students
          .any((s) => (s['id'] as num?)?.toInt() == _selectedStudentId)) {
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
                    hint: 'Masukkan nama lengkap',
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Hubungan dengan Siswa *'),
                  DropdownButtonFormField<String>(
                    initialValue: _hubungan,
                    decoration: const InputDecoration(),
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
                    decoration: const InputDecoration(),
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
                    decoration: const InputDecoration(),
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
