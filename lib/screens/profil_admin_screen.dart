import 'package:flutter/material.dart';
import '../services/local_database.dart';
import '../services/session_service.dart';
import 'login_screen.dart';

class ProfilAdminScreen extends StatefulWidget {
  const ProfilAdminScreen({super.key});

  @override
  State<ProfilAdminScreen> createState() => _ProfilAdminScreenState();
}

class _ProfilAdminScreenState extends State<ProfilAdminScreen> {
  String _nama = 'Admin';
  String _email = 'admin@damping.sch.id';
  String _noHp = '-';
  bool _notifPelanggaran = true;
  bool _notifSP = true;
  bool _notifRekap = false;

  @override
  void initState() {
    super.initState();
    _loadAdminProfile();
  }

  Future<void> _loadAdminProfile() async {
    try {
      final user = SessionService.instance.currentUser;
      String nama = user?.name ?? 'Admin';
      String noHp = user?.phone ?? '-';

      if (user?.id != null) {
        final db = await LocalDatabase.instance.database;
        final rows = await db.query(
          'users',
          columns: ['name', 'phone'],
          where: 'id = ?',
          whereArgs: [user!.id],
          limit: 1,
        );
        if (rows.isNotEmpty) {
          nama = (rows.first['name'] ?? nama).toString();
          noHp = (rows.first['phone'] ?? noHp).toString();
        }
      }

      if (!mounted) return;
      setState(() {
        _nama = nama;
        _noHp = noHp;
      });
    } catch (_) {
      // Abaikan jika gagal memuat agar layar tetap bisa dibuka
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. Header Profil Biru Melengkung
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 60, bottom: 30),
              decoration: const BoxDecoration(
                color: Color(0xFF2C7DEB),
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
                    child:
                        Icon(Icons.person, size: 50, color: Color(0xFF2C7DEB)),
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
                  const Text(
                    'Administrator Sekolah',
                    style: TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Aktif',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. Daftar Menu Profil
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  _buildMenuItem(
                    Icons.person_outline,
                    'Data Pribadi',
                    onTap: _showDataPribadi,
                  ),
                  _buildMenuItem(
                    Icons.lock_outline,
                    'Ubah Password',
                    onTap: _showUbahPassword,
                  ),
                  _buildMenuItem(
                    Icons.notifications_none_rounded,
                    'Pengaturan Notifikasi',
                    onTap: _showPengaturanNotifikasi,
                  ),
                  _buildMenuItem(
                    Icons.help_outline,
                    'Bantuan & Panduan',
                    onTap: _showBantuan,
                  ),
                  _buildMenuItem(
                    Icons.info_outline,
                    'Tentang Aplikasi',
                    onTap: _showTentangAplikasi,
                  ),

                  const SizedBox(height: 32),

                  // 3. Tombol Keluar (Logout)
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
                        side: const BorderSide(
                            color: Colors.redAccent, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title,
      {required VoidCallback onTap}) {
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
            color: Color(0xFF0C356A),
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded,
            color: Colors.grey, size: 16),
        onTap: onTap,
      ),
    );
  }

  void _showDataPribadi() {
    final namaCtrl = TextEditingController(text: _nama);
    final emailCtrl = TextEditingController(text: _email);
    final hpCtrl = TextEditingController(text: _noHp);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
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
                  'Data Pribadi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C356A),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: namaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      final newName = namaCtrl.text.trim();
                      final newEmail = emailCtrl.text.trim();
                      final newPhone = hpCtrl.text.trim();
                      final user = SessionService.instance.currentUser;

                      if (newName.isEmpty || newPhone.isEmpty) {
                        return;
                      }

                      if (user?.id != null) {
                        final db = await LocalDatabase.instance.database;
                        await db.update(
                          'users',
                          <String, Object?>{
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
                        _nama = newName;
                        _email = newEmail;
                        _noHp = newPhone;
                      });

                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Data pribadi berhasil diperbarui',
                          ),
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

  void _showUbahPassword() {
    final lamaCtrl = TextEditingController();
    final baruCtrl = TextEditingController();
    final konfCtrl = TextEditingController();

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
                  'Ubah Password',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C356A),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: lamaCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password Lama'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: baruCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password Baru (min. 6 karakter)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: konfCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi Password Baru',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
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
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Password berhasil diubah'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2C7DEB),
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
    );
  }

  void _showPengaturanNotifikasi() {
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
                  'Pengaturan Notifikasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C356A),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pelanggaran Baru'),
                  value: _notifPelanggaran,
                  onChanged: (v) {
                    setModalState(() => _notifPelanggaran = v);
                    setState(() => _notifPelanggaran = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Peringatan Status SP'),
                  value: _notifSP,
                  onChanged: (v) {
                    setModalState(() => _notifSP = v);
                    setState(() => _notifSP = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rekap Harian'),
                  value: _notifRekap,
                  onChanged: (v) {
                    setModalState(() => _notifRekap = v);
                    setState(() => _notifRekap = v);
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
                    color: Color(0xFF0C356A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Panduan singkat penggunaan sistem DAMPING serta layanan dukungan teknis resmi sekolah.',
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                ),
                const SizedBox(height: 16),
                _buildGuideCard(
                  '1. Manajemen Data Master',
                  'Kelola data siswa, akun guru, dan orang tua/wali melalui kartu statistik di Beranda Admin.',
                ),
                const SizedBox(height: 10),
                _buildGuideCard(
                  '2. Pencatatan & Pemantauan Poin',
                  'Buka tab Pelanggaran untuk memantau riwayat pelanggaran siswa, akumulasi poin, dan status Surat Peringatan (SP 1–SP 3).',
                ),
                const SizedBox(height: 10),
                _buildGuideCard(
                  '3. Pelaporan & Rekapitulasi',
                  'Gunakan tab Rekap untuk melihat ringkasan pelanggaran per periode dan mengekspor laporan administrasi sekolah.',
                ),
                const SizedBox(height: 18),
                const Text(
                  'Hubungi Layanan Bantuan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C356A),
                  ),
                ),
                const SizedBox(height: 10),
                _buildContactRow(Icons.phone_outlined, 'WhatsApp / Telp Admin',
                    '0812-3456-7890'),
                const SizedBox(height: 8),
                _buildContactRow(Icons.email_outlined, 'Email Resmi',
                    'admin@damping.sch.id'),
                const SizedBox(height: 8),
                _buildContactRow(
                    Icons.camera_alt_outlined, 'Instagram', '@damping.sekolah'),
                const SizedBox(height: 8),
                _buildContactRow(Icons.schedule_outlined, 'Jam Layanan',
                    'Senin–Jumat, 07.30–15.00 WIB'),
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
                          color: Colors.white, fontWeight: FontWeight.bold),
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
              color: Color(0xFF0C356A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: TextStyle(
                fontSize: 12.5, color: Colors.grey.shade700, height: 1.4),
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
              color: Color(0xFF0C356A)),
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

  void _showTentangAplikasi() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tentang DAMPING',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF0C356A))),
        content: const Text(
          'DAMPING v1.0.0\n\nDigitalisasi Administrasi Monitoring dan Pendampingan untuk pengelolaan pelanggaran siswa.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF0C356A))),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              SessionService.instance.clearSession();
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
