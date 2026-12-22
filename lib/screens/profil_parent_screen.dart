import 'package:flutter/material.dart';
import '../services/local_database.dart';
import '../services/session_service.dart';
import '../services/violation_service.dart';
import 'login_screen.dart';
import 'notifikasi_parent_screen.dart';
import '../widgets/exit_confirm_wrapper.dart';

class ProfilParentScreen extends StatefulWidget {
  const ProfilParentScreen({super.key});

  @override
  State<ProfilParentScreen> createState() => _ProfilParentScreenState();
}

class _ProfilParentScreenState extends State<ProfilParentScreen> {
  String _nama = 'Orang Tua';
  String _noHp = '-';
  String _studentName = 'Belum terhubung';
  String _studentNis = '-';
  String _className = '-';
  int _totalPoints = 0;
  String _spStatus = 'Normal';
  bool _notifAlert = true;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  String _cleanName(String raw) {
    return raw.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
  }

  Future<void> _loadProfileData() async {
    try {
      final user = SessionService.instance.currentUser;
      final db = await LocalDatabase.instance.database;

      String nama = user?.name ?? 'Orang Tua';
      String noHp = user?.phone ?? '-';
      int? studentId = user?.studentId;

      if (user?.id != null) {
        final userRows = await db.query(
          'users',
          columns: ['name', 'phone', 'student_id'],
          where: 'id = ?',
          whereArgs: [user!.id],
          limit: 1,
        );

        if (userRows.isNotEmpty) {
          nama = (userRows.first['name'] ?? nama).toString();
          noHp = (userRows.first['phone'] ?? noHp).toString();
          studentId ??= (userRows.first['student_id'] as num?)?.toInt();
        }
      }

      String studentName = 'Belum terhubung';
      String studentNis = '-';
      String className = '-';
      int totalPoints = 0;
      String spStatus = 'Normal';

      if (studentId != null) {
        final studentRows = await db.rawQuery('''
          SELECT s.name, s.nis, c.name AS class_name
          FROM students s
          LEFT JOIN classes c ON c.id = s.class_id
          WHERE s.id = ?
          LIMIT 1
        ''', [studentId]);

        if (studentRows.isNotEmpty) {
          studentName = (studentRows.first['name'] ?? 'Siswa').toString();
          studentNis = (studentRows.first['nis'] ?? '-').toString();
          className = (studentRows.first['class_name'] ?? '-').toString();
        }

        totalPoints =
            await ViolationService.instance.getStudentTotalPoints(studentId);
        spStatus =
            await ViolationService.instance.determineSpStatus(totalPoints);
      }

      if (!mounted) return;
      setState(() {
        _nama = _cleanName(nama);
        _noHp = noHp;
        _studentName = studentName;
        _studentNis = studentNis;
        _className = className;
        _totalPoints = totalPoints;
        _spStatus = spStatus;
      });
    } catch (_) {
      // Abaikan jika gagal memuat agar layar tetap bisa dibuka
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF163B75),
        elevation: 0,
        title: const Text(
          'Profil',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Header Profil
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2C7DEB), Color(0xFF1E56A0)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.family_restroom_rounded,
                      size: 36,
                      color: Color(0xFF2C7DEB),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nama,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Orang Tua/Wali',
                          style: TextStyle(fontSize: 13, color: Colors.white70),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _showEditProfil,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.2),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                          ),
                          child: const Text(
                            'Edit Profil',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Menu Options
            _buildMenuItem(
              Icons.person_outline,
              'Data Anak',
              onTap: () => _showInfoDialog(
                'Data Anak',
                'Nama: $_studentName\nNIS: $_studentNis\nKelas: $_className\nTotal Skor: $_totalPoints Poin\nStatus: $_spStatus',
              ),
            ),

            _buildMenuItem(
              Icons.notifications_outlined,
              'Riwayat Notifikasi',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotifikasiParentScreen(),
                  ),
                );
              },
            ),
            _buildMenuItem(
              Icons.settings_outlined,
              'Pengaturan Aplikasi',
              onTap: _showPengaturanAplikasi,
            ),
            _buildMenuItem(
              Icons.help_outline,
              'Bantuan & Panduan',
              onTap: _showBantuan,
            ),
            _buildMenuItem(
              Icons.info_outline,
              'Tentang DAMPING',
              onTap: () => _showInfoDialog(
                'Tentang DAMPING',
                'DAMPING v1.0.0\n\nDigitalisasi Administrasi Monitoring dan Pendampingan untuk orang tua/wali siswa.',
              ),
            ),

            const SizedBox(height: 30),

            // Tombol Keluar
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => _showLogoutDialog(context),
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                label: const Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent, width: 1.5),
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
    );
  }

  Widget _buildMenuItem(
    IconData icon,
    String title, {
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
        leading: Icon(icon, color: const Color(0xFF2C7DEB)),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: Color(0xFF163B75),
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          color: Colors.grey,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  void _showEditProfil() {
    final namaCtrl = TextEditingController(text: _nama);
    final hpCtrl = TextEditingController(text: _noHp);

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
                const Text(
                  'Edit Profil',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF163B75),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: namaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Nomor HP'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      final newName = namaCtrl.text.trim();
                      final newPhone = hpCtrl.text.trim();
                      final user = SessionService.instance.currentUser;

                      if (newName.isEmpty || newPhone.isEmpty) {
                        return;
                      }

                      if (user?.id != null) {
                        final db = await LocalDatabase.instance.database;
                        await db.update(
                          'users',
                          {
                            'name': newName,
                            'phone': newPhone,
                          },
                          where: 'id = ?',
                          whereArgs: [user!.id],
                        );

                        SessionService.instance.setSession(
                          UserSession(
                            id: user.id,
                            name: newName,
                            phone: newPhone,
                            role: user.role,
                            identityNumber: user.identityNumber,
                            position: user.position,
                            classId: user.classId,
                            studentId: user.studentId,
                            isLegacy: user.isLegacy,
                          ),
                        );
                      }

                      if (!mounted) return;
                      setState(() {
                        _nama = _cleanName(newName);
                        _noHp = newPhone;
                      });
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profil berhasil diperbarui'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2C7DEB),
                    ),
                    child: const Text(
                      'Simpan',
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

  void _showPengaturanAplikasi() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pengaturan Aplikasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF163B75),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Notifikasi Alert Pelanggaran'),
                  value: _notifAlert,
                  onChanged: (v) {
                    setModalState(() => _notifAlert = v);
                    setState(() => _notifAlert = v);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
                const Text(
                  'Bantuan & Panduan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF163B75),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Panduan pemantauan kedisiplinan anak di aplikasi DAMPING serta kontak resmi layanan sekolah.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                _buildGuideCard(
                  '1. Pemantauan Poin & Status SP',
                  'Periksa Beranda secara berkala untuk melihat total poin pelanggaran anak dan status Surat Peringatan (SP).',
                ),
                const SizedBox(height: 10),
                _buildGuideCard(
                  '2. Notifikasi & Riwayat Pelanggaran',
                  'Buka tab Notifikasi atau Riwayat untuk membaca rincian pelanggaran, waktu kejadian, serta poin yang diberikan.',
                ),
                const SizedBox(height: 10),
                _buildGuideCard(
                  '3. Koordinasi dengan Pihak Sekolah',
                  'Jika terdapat ketidaksesuaian data anak atau Anda memerlukan pendampingan lebih lanjut, silakan hubungi admin atau wali kelas.',
                ),
                const SizedBox(height: 18),
                const Text(
                  'Hubungi Layanan Sekolah',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF163B75),
                  ),
                ),
                const SizedBox(height: 10),
                _buildContactRow(
                  Icons.phone_outlined,
                  'WhatsApp / Telp Admin',
                  '0812-3456-7890',
                ),
                const SizedBox(height: 8),
                _buildContactRow(
                  Icons.email_outlined,
                  'Email Resmi',
                  'admin@damping.sch.id',
                ),
                const SizedBox(height: 8),
                _buildContactRow(
                  Icons.camera_alt_outlined,
                  'Instagram',
                  '@damping.sekolah',
                ),
                const SizedBox(height: 8),
                _buildContactRow(
                  Icons.schedule_outlined,
                  'Jam Layanan',
                  'Senin–Jumat, 07.30–15.00 WIB',
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2C7DEB),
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

  Widget _buildGuideCard(String title, String desc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FC),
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
              color: Color(0xFF163B75),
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
        Icon(icon, size: 18, color: const Color(0xFF2C7DEB)),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF163B75),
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

  void _showInfoDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF163B75),
          ),
        ),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final confirm = await showLogoutConfirmDialog(context);
    if (confirm && context.mounted) {
      SessionService.instance.clearSession();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}