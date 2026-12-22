import 'package:flutter/material.dart';
import 'login_screen.dart';
import '../services/auth_service.dart';
import '../services/local_database.dart';
import '../services/session_service.dart';

class ProfilGuruScreen extends StatefulWidget {
  const ProfilGuruScreen({super.key});

  @override
  State<ProfilGuruScreen> createState() => _ProfilGuruScreenState();
}

class _ProfilGuruScreenState extends State<ProfilGuruScreen> {
  static const Color _primaryBlue = Color(0xFF2C7DEB);
  static const Color _deepBlue = Color(0xFF163B75);
  static const Color _softBg = Color(0xFFF5F8FC);

  int? _userId;
  bool _isLoadingProfile = true;

  // Data Guru dari SessionService / LocalDatabase
  String _nama = 'Guru';
  String _nip = '-';
  String _email = '-';
  String _noHp = '-';
  String _alamat = '-';
  String _jabatan = 'Guru';
  final String _mapel = 'Rekayasa Perangkat Lunak';
  String _statusKepegawaian = 'Aktif • Guru';

  // Pengaturan Notifikasi
  bool _notifPelanggaran = true;
  bool _notifSP = true;
  bool _notifRekap = false;
  bool _notifPengumuman = true;

  @override
  void initState() {
    super.initState();
    _loadProfilGuru();
  }

  Future<void> _loadProfilGuru() async {
    final sessionUser = SessionService.instance.currentUser;
    if (sessionUser != null) {
      _userId = sessionUser.id;
      _nama = sessionUser.name;
      _noHp = sessionUser.phone;
    }

    try {
      final db = await LocalDatabase.instance.database;
      Map<String, Object?>? row;

      if (_userId != null) {
        final rows = await db.query(
          'users',
          where: 'id = ?',
          whereArgs: [_userId],
          limit: 1,
        );
        if (rows.isNotEmpty) row = rows.first;
      } else if (_noHp != '-' && _noHp.trim().isNotEmpty) {
        final rows = await db.query(
          'users',
          where: 'phone = ?',
          whereArgs: [_noHp.trim()],
          limit: 1,
        );
        if (rows.isNotEmpty) row = rows.first;
      }

      if (row != null) {
        _userId = (row['id'] as num?)?.toInt();
        final dbName = row['name']?.toString().trim();
        final dbPhone = row['phone']?.toString().trim();
        final dbNip = row['identity_number']?.toString().trim();
        final dbPos = row['position']?.toString().trim();
        final dbActive = (row['is_active'] as num?)?.toInt() == 1;

        if (dbName != null && dbName.isNotEmpty) _nama = dbName;
        if (dbPhone != null && dbPhone.isNotEmpty) _noHp = dbPhone;
        if (dbNip != null && dbNip.isNotEmpty) _nip = dbNip;
        if (dbPos != null && dbPos.isNotEmpty) _jabatan = dbPos;
        _statusKepegawaian = dbActive ? 'Aktif • Guru' : 'Nonaktif';

        // Cek apakah kolom opsional ada di baris DB
        if (row.containsKey('email') && row['email'] != null) {
          final dbEmail = row['email'].toString().trim();
          if (dbEmail.isNotEmpty) _email = dbEmail;
        }
        if (row.containsKey('address') && row['address'] != null) {
          final dbAlamat = row['address'].toString().trim();
          if (dbAlamat.isNotEmpty) _alamat = dbAlamat;
        }
      }
    } catch (e) {
      debugPrint('Gagal memuat profil guru: $e');
    }

    if (!mounted) return;
    setState(() {
      _isLoadingProfile = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _softBg,
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfilGuru,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    // Header Biru Melengkung
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.only(top: 60, bottom: 30),
                      decoration: const BoxDecoration(
                        color: _primaryBlue,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(30),
                          bottomRight: Radius.circular(30),
                        ),
                      ),
                      child: Column(
                        children: [
                          const CircleAvatar(
                            radius: 45,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.person,
                              size: 50,
                              color: _primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _nama,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _jabatan,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Aktif',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Daftar Menu Profil
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        children: [
                          _buildMenuItem(
                            Icons.person_outline,
                            'Data Pribadi',
                            subtitle: 'Kelola nama, kontak & alamat',
                            onTap: _showDataPribadi,
                          ),
                          _buildMenuItem(
                            Icons.school_outlined,
                            'Informasi Guru',
                            subtitle: 'NIP/NUPTK, jabatan & mata pelajaran',
                            onTap: _showInformasiGuru,
                          ),
                          _buildMenuItem(
                            Icons.class_outlined,
                            'Kelas yang Diampu',
                            subtitle: 'Daftar kelas & peran binaan',
                            onTap: _showKelasDiampu,
                          ),
                          _buildMenuItem(
                            Icons.lock_outline,
                            'Ubah Password',
                            subtitle: 'Perbarui keamanan akun Anda',
                            onTap: _showUbahPassword,
                          ),
                          _buildMenuItem(
                            Icons.notifications_none_rounded,
                            'Pengaturan Notifikasi',
                            subtitle: 'Atur peringatan pelanggaran & SP',
                            onTap: _showPengaturanNotifikasi,
                          ),
                          _buildMenuItem(
                            Icons.help_outline,
                            'Bantuan & Panduan',
                            subtitle: 'Panduan penggunaan & kontak admin',
                            onTap: _showBantuan,
                          ),

                          const SizedBox(height: 28),

                          // Tombol Keluar
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: () => _showLogoutDialog(context),
                              icon: const Icon(
                                Icons.logout,
                                color: Colors.redAccent,
                              ),
                              label: const Text(
                                'Keluar',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: Colors.redAccent,
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 36),

                          const Icon(
                            Icons.school,
                            color: Colors.grey,
                            size: 30,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '"Setiap catatan adalah langkah kecil\nmenuju perubahan besar."',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey,
                              fontStyle: FontStyle.italic,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '— DAMPING —',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildMenuItem(
    IconData icon,
    String title, {
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _primaryBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _primaryBlue, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: _deepBlue,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          color: Colors.grey,
          size: 15,
        ),
        onTap: onTap,
      ),
    );
  }

  // ==========================================
  // 1. DATA PRIBADI
  // ==========================================
  void _showDataPribadi() {
    final namaCtrl = TextEditingController(text: _nama == 'Guru' ? '' : _nama);
    final nipCtrl = TextEditingController(text: _nip == '-' ? '' : _nip);
    final emailCtrl = TextEditingController(text: _email == '-' ? '' : _email);
    final hpCtrl = TextEditingController(text: _noHp == '-' ? '' : _noHp);
    final alamatCtrl =
        TextEditingController(text: _alamat == '-' ? '' : _alamat);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetHeader('Data Pribadi', ctx),
                Text(
                  'Perbarui informasi identitas dan kontak aktif Anda.',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: namaCtrl,
                  decoration:
                      _inputDecoration('Nama Lengkap', Icons.person_outline),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nipCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      _inputDecoration('NIP / NUPTK', Icons.badge_outlined),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration(
                    'Email Sekolah / Aktif',
                    Icons.email_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: _inputDecoration(
                    'Nomor WhatsApp / HP',
                    Icons.phone_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: alamatCtrl,
                  maxLines: 2,
                  decoration: _inputDecoration(
                    'Alamat Domisili',
                    Icons.location_on_outlined,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      final newNama = namaCtrl.text.trim();
                      final newNip = nipCtrl.text.trim();
                      final newEmail = emailCtrl.text.trim();
                      final newHp = hpCtrl.text.trim();
                      final newAlamat = alamatCtrl.text.trim();

                      if (newNama.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Nama lengkap tidak boleh kosong'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      try {
                        if (_userId != null) {
                          await LocalDatabase.instance.updateById(
                            'users',
                            _userId!,
                            <String, Object?>{
                              'name': newNama,
                              'phone': newHp,
                              'identity_number': newNip.isEmpty ? null : newNip,
                            },
                          );
                        }

                        if (!mounted || !ctx.mounted) return;
                        setState(() {
                          _nama = newNama;
                          _nip = newNip.isEmpty ? '-' : newNip;
                          _email = newEmail.isEmpty ? '-' : newEmail;
                          _noHp = newHp.isEmpty ? '-' : newHp;
                          _alamat = newAlamat.isEmpty ? '-' : newAlamat;
                        });
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Data pribadi berhasil diperbarui'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal memperbarui profil: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Simpan Perubahan',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 2. INFORMASI GURU
  // ==========================================
  void _showInformasiGuru() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetHeader('Informasi Guru', ctx),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _softBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow(
                        Icons.person_outline,
                        'Nama Lengkap',
                        _nama,
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(
                        Icons.badge_outlined,
                        'NIP / NUPTK',
                        _nip,
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(Icons.work_outline, 'Jabatan', _jabatan),
                      const Divider(height: 20),
                      _buildDetailRow(
                        Icons.menu_book_outlined,
                        'Mata Pelajaran',
                        _mapel,
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(
                        Icons.verified_outlined,
                        'Status',
                        _statusKepegawaian,
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(Icons.email_outlined, 'Email', _email),
                      const Divider(height: 20),
                      _buildDetailRow(Icons.phone_outlined, 'No. HP', _noHp),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 3. KELAS YANG DIAMPU
  // ==========================================
  void _showKelasDiampu() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetHeader('Kelas yang Diampu', ctx),
                Text(
                  'Daftar kelas aktif yang berada di bawah tanggung jawab dan pengajaran Anda semester ini.',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                _buildClassCard(
                  kelas: 'X RPL 1',
                  peran: 'Wali Kelas',
                  keterangan:
                      'Pembinaan kedisiplinan, absensi & pemantauan poin SP',
                  badgeColor: _primaryBlue,
                ),
                const SizedBox(height: 12),
                _buildClassCard(
                  kelas: 'X RPL 2',
                  peran: 'Guru Mata Pelajaran',
                  keterangan:
                      'Rekayasa Perangkat Lunak • Pemantauan sikap di kelas',
                  badgeColor: const Color(0xFF27A9D6),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 4. UBAH PASSWORD
  // ==========================================
  void _showUbahPassword() {
    final lamaCtrl = TextEditingController();
    final baruCtrl = TextEditingController();
    final konfCtrl = TextEditingController();
    bool obscureLama = true;
    bool obscureBaru = true;
    bool obscureKonf = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSheetHeader('Ubah Password', ctx),
                  Text(
                    'Gunakan kombinasi huruf dan angka minimal 6 karakter agar akun tetap aman.',
                    style:
                        TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: lamaCtrl,
                    obscureText: obscureLama,
                    decoration: _inputDecoration(
                      'Password Lama',
                      Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureLama
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setModalState(() => obscureLama = !obscureLama),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: baruCtrl,
                    obscureText: obscureBaru,
                    decoration: _inputDecoration(
                      'Password Baru (min. 6 karakter)',
                      Icons.lock_reset_outlined,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureBaru
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setModalState(() => obscureBaru = !obscureBaru),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: konfCtrl,
                    obscureText: obscureKonf,
                    decoration: _inputDecoration(
                      'Konfirmasi Password Baru',
                      Icons.check_circle_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureKonf
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setModalState(() => obscureKonf = !obscureKonf),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (lamaCtrl.text.isEmpty ||
                            baruCtrl.text.length < 6 ||
                            baruCtrl.text != konfCtrl.text) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Periksa kembali isian password Anda'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                          return;
                        }

                        final hashedNewPassword =
                            AuthService.instance.hashPassword(baruCtrl.text);

                        if (_userId != null) {
                          await LocalDatabase.instance.updateById(
                            'users',
                            _userId!,
                            <String, Object?>{
                              'password_hash': hashedNewPassword,
                            },
                          );
                        } else {
                          final db = await LocalDatabase.instance.database;
                          final existing = await db.query(
                            'users',
                            columns: ['id'],
                            where: 'phone = ?',
                            whereArgs: [_noHp.trim()],
                            limit: 1,
                          );

                          if (existing.isNotEmpty) {
                            final existingId = existing.first['id'] as int;
                            await LocalDatabase.instance.updateById(
                              'users',
                              existingId,
                              <String, Object?>{
                                'password_hash': hashedNewPassword,
                              },
                            );
                            _userId = existingId;
                          } else {
                            final newId = await db.insert(
                              'users',
                              <String, Object?>{
                                'name': _nama,
                                'phone': _noHp.trim(),
                                'password_hash': hashedNewPassword,
                                'role': 'guru',
                                'identity_number': _nip == '-' ? null : _nip,
                                'position': _jabatan,
                                'is_active': 1,
                                'created_at': DateTime.now().toIso8601String(),
                              },
                            );
                            _userId = newId;
                          }
                        }

                        if (!mounted || !ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Password berhasil diubah'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Simpan Password',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

  // ==========================================
  // 5. PENGATURAN NOTIFIKASI
  // ==========================================
  void _showPengaturanNotifikasi() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSheetHeader('Pengaturan Notifikasi', ctx),
                  Text(
                    'Pilih jenis pemberitahuan yang ingin Anda terima selama memantau siswa.',
                    style:
                        TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: _primaryBlue,
                    title: const Text(
                      'Pelanggaran Baru',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _deepBlue,
                      ),
                    ),
                    subtitle: const Text(
                      'Notifikasi saat ada catatan pelanggaran siswa baru',
                    ),
                    value: _notifPelanggaran,
                    onChanged: (v) {
                      setModalState(() => _notifPelanggaran = v);
                      setState(() => _notifPelanggaran = v);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: _primaryBlue,
                    title: const Text(
                      'Peringatan Status SP',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _deepBlue,
                      ),
                    ),
                    subtitle: const Text(
                      'Pemberitahuan otomatis saat siswa mencapai batas SP',
                    ),
                    value: _notifSP,
                    onChanged: (v) {
                      setModalState(() => _notifSP = v);
                      setState(() => _notifSP = v);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: _primaryBlue,
                    title: const Text(
                      'Rekap Harian',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _deepBlue,
                      ),
                    ),
                    subtitle: const Text(
                      'Ringkasan pelanggaran kelas setiap sore hari',
                    ),
                    value: _notifRekap,
                    onChanged: (v) {
                      setModalState(() => _notifRekap = v);
                      setState(() => _notifRekap = v);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: _primaryBlue,
                    title: const Text(
                      'Pengumuman Sekolah',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _deepBlue,
                      ),
                    ),
                    subtitle: const Text(
                      'Info pembaruan sistem dan kebijakan tata tertib',
                    ),
                    value: _notifPengumuman,
                    onChanged: (v) {
                      setModalState(() => _notifPengumuman = v);
                      setState(() => _notifPengumuman = v);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 6. BANTUAN & PANDUAN
  // ==========================================
  void _showBantuan() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSheetHeader('Bantuan & Panduan', ctx),
                Text(
                  'Panduan operasional DAMPING untuk Guru dan Wali Kelas serta layanan dukungan teknis resmi sekolah.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                _buildGuideCard(
                  '1. Pencatatan Pelanggaran Siswa',
                  'Buka tab Pelanggaran, pilih siswa, jenis pelanggaran, dan tanggal kejadian. Sistem langsung menambahkan poin sesuai aturan sekolah.',
                ),
                const SizedBox(height: 10),
                _buildGuideCard(
                  '2. Pemantauan Poin & Status SP',
                  'Total poin dihitung otomatis. Siswa dengan poin 25–49 berstatus SP 1, 50–74 berstatus SP 2, dan ≥ 75 berstatus SP 3.',
                ),
                const SizedBox(height: 10),
                _buildGuideCard(
                  '3. Rekap & Pembinaan Siswa',
                  'Gunakan tab Rekap untuk melihat ringkasan pelanggaran per siswa/kelas sebagai dasar tindak lanjut dan komunikasi dengan orang tua.',
                ),
                const SizedBox(height: 10),
                _buildGuideCard(
                  '4. Koreksi Data atau Kendala Teknis',
                  'Apabila terdapat kesalahan input data siswa, poin, atau kendala login, segera laporkan ke Admin Sekolah pada jam layanan.',
                ),
                const SizedBox(height: 18),
                const Text(
                  'Hubungi Admin Sekolah',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _deepBlue,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _softBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _buildContactRow(
                        Icons.phone_outlined,
                        'WhatsApp / Telp',
                        '0812-3456-7890',
                      ),
                      const SizedBox(height: 10),
                      _buildContactRow(
                        Icons.email_outlined,
                        'Email Resmi',
                        'admin@damping.sch.id',
                      ),
                      const SizedBox(height: 10),
                      _buildContactRow(
                        Icons.camera_alt_outlined,
                        'Instagram',
                        '@damping.sekolah',
                      ),
                      const SizedBox(height: 10),
                      _buildContactRow(
                        Icons.schedule_outlined,
                        'Jam Layanan',
                        'Senin–Jumat, 07.30–15.00 WIB',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET BANTUAN
  // ==========================================
  Widget _buildSheetHeader(String title, BuildContext ctx) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _deepBlue,
          ),
        ),
        IconButton(
          onPressed: () => Navigator.pop(ctx),
          icon: const Icon(Icons.close_rounded, color: Colors.grey),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(
    String label,
    IconData icon, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _primaryBlue, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _softBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: _primaryBlue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _deepBlue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClassCard({
    required String kelas,
    required String peran,
    required String keterangan,
    required Color badgeColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _softBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                kelas,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _deepBlue,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  peran,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            keterangan,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideCard(String title, String desc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _softBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
              color: _deepBlue,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _primaryBlue),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: _deepBlue,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Konfirmasi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _deepBlue,
          ),
        ),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
