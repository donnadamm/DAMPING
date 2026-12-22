import 'package:flutter/material.dart';
import '../services/local_database.dart';
import '../services/session_service.dart';
import '../widgets/exit_confirm_wrapper.dart';
import 'notifikasi_screen.dart';
import 'pelanggaran_screen.dart';
import 'profil_guru_screen.dart';
import 'rekap_guru_screen.dart';

class DashboardGuruScreen extends StatefulWidget {
  const DashboardGuruScreen({super.key});

  @override
  State<DashboardGuruScreen> createState() => _DashboardGuruScreenState();
}

class _DashboardGuruScreenState extends State<DashboardGuruScreen> {
  int _selectedIndex = 0;
  final GlobalKey<_BerandaGuruContentState> _berandaKey =
      GlobalKey<_BerandaGuruContentState>();

  void _navigateTo(int index) {
    setState(() => _selectedIndex = index);
    if (index == 0) {
      _berandaKey.currentState?.loadDashboardData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _BerandaGuruContent(
        key: _berandaKey,
        onNavigate: _navigateTo,
      ),
      const PelanggaranScreen(),
      const RekapGuruScreen(),
      const NotifikasiScreen(),
      const ProfilGuruScreen(),
    ];

    return ExitConfirmWrapper(
      selectedIndex: _selectedIndex,
      onBackToHome: () => _navigateTo(0),
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8FC),
        body: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _navigateTo,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: const Color(0xFF246BCE),
            unselectedItemColor: Colors.grey.shade400,
            showUnselectedLabels: true,
            selectedFontSize: 11,
            unselectedFontSize: 11,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_filled),
                label: 'Beranda',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.rule_folder_outlined),
                label: 'Pelanggaran',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.pie_chart_outline),
                label: 'Rekap',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.notifications_none_rounded),
                label: 'Notifikasi',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BerandaGuruContent extends StatefulWidget {
  final Function(int) onNavigate;

  const _BerandaGuruContent({super.key, required this.onNavigate});

  @override
  State<_BerandaGuruContent> createState() => _BerandaGuruContentState();
}

class _BerandaGuruContentState extends State<_BerandaGuruContent> {
  static const Color _primaryBlue = Color(0xFF246BCE);
  static const Color _deepBlue = Color(0xFF163B75);

  bool _isLoading = true;
  int _totalSiswa = 0;
  int _totalPelanggaran = 0;
  int _pelanggaranBulanIni = 0;
  int _siswaSP = 0;
  List<Map<String, dynamic>> _pelanggaranTerbaru = [];

  @override
  void initState() {
    super.initState();
    loadDashboardData();
  }

  Future<void> loadDashboardData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final db = await LocalDatabase.instance.database;

      // 1. Total Siswa (tabel students)
      final siswaResult =
          await db.rawQuery('SELECT COUNT(*) as total FROM students');
      final totalSiswa = (siswaResult.first['total'] as num?)?.toInt() ?? 0;

      // 2. Total Pelanggaran (tabel violations)
      final pelanggaranResult =
          await db.rawQuery('SELECT COUNT(*) as total FROM violations');
      final totalPelanggaran =
          (pelanggaranResult.first['total'] as num?)?.toInt() ?? 0;

      // 3. Pelanggaran Bulan Ini (kolom occurred_at format YYYY-MM...)
      final now = DateTime.now();
      final bulanIni = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final bulanResult = await db.rawQuery(
        'SELECT COUNT(*) as total FROM violations WHERE occurred_at LIKE ?',
        ['$bulanIni%'],
      );
      final pelanggaranBulanIni =
          (bulanResult.first['total'] as num?)?.toInt() ?? 0;

      // 4. Siswa SP (jumlah siswa yang memiliki total poin >= 21 sesuai sp_rules)
      final spResult = await db.rawQuery('''
        SELECT COUNT(*) as total FROM (
          SELECT student_id, SUM(points) as total_poin
          FROM violations
          GROUP BY student_id
          HAVING total_poin >= 21
        )
      ''');
      final siswaSP = (spResult.first['total'] as num?)?.toInt() ?? 0;

      // 5. Pelanggaran Terbaru (maks. 5 data)
      final terbaruResult = await db.rawQuery('''
        SELECT 
          v.id,
          COALESCE(s.name, 'Siswa') as nama,
          v.violation_name as jenis_pelanggaran,
          v.occurred_at as tanggal,
          v.points as poin,
          (
            SELECT COALESCE(SUM(v2.points), 0)
            FROM violations v2
            WHERE v2.student_id = v.student_id
          ) as total_poin
        FROM violations v
        LEFT JOIN students s ON v.student_id = s.id
        ORDER BY v.occurred_at DESC, v.id DESC
        LIMIT 5
      ''');

      if (!mounted) return;
      setState(() {
        _totalSiswa = totalSiswa;
        _totalPelanggaran = totalPelanggaran;
        _pelanggaranBulanIni = pelanggaranBulanIni;
        _siswaSP = siswaSP;
        _pelanggaranTerbaru = List<Map<String, dynamic>>.from(terbaruResult);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      debugPrint('Error memuat Dashboard Guru: $e');
    }
  }

  Map<String, dynamic> _getStatusFromPoin(int totalPoin) {
    if (totalPoin >= 71) {
      return {
        'label': 'SP 3',
        'bg': const Color(0xFFFFE1E5),
        'text': const Color(0xFFE5394F),
      };
    } else if (totalPoin >= 41) {
      return {
        'label': 'SP 2',
        'bg': const Color(0xFFFFE8C7),
        'text': const Color(0xFFE88A00),
      };
    } else if (totalPoin >= 21) {
      return {
        'label': 'SP 1',
        'bg': const Color(0xFFFFE1E5),
        'text': const Color(0xFFE5394F),
      };
    }
    return {
      'label': 'Normal',
      'bg': const Color(0xFFDDF5E3),
      'text': const Color(0xFF42A85F),
    };
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final teacherName = SessionService.instance.currentUser?.name ?? 'Guru';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      body: RefreshIndicator(
        onRefresh: loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header biru melengkung + 4 Card overlapping ala Dashboard Admin
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    height: topPadding + 165,
                    padding: EdgeInsets.fromLTRB(20, topPadding + 18, 20, 0),
                    decoration: const BoxDecoration(
                      color: _primaryBlue,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(30),
                        bottomRight: Radius.circular(30),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.person_rounded,
                            size: 30,
                            color: _primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Halo, $teacherName 👋',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Selamat datang di DAMPING',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                            onPressed: () => widget.onNavigate(3),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 4 Card Statistik yang sedikit menumpuk ke atas header biru
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, topPadding + 100, 20, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                icon: Icons.people_outline_rounded,
                                title: 'Total Siswa',
                                value: _isLoading ? '-' : '$_totalSiswa',
                                iconColor: _primaryBlue,
                                onTap: () => widget.onNavigate(2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                icon: Icons.warning_amber_rounded,
                                title: 'Pelanggaran',
                                value: _isLoading ? '-' : '$_totalPelanggaran',
                                iconColor: const Color(0xFFE88A00),
                                onTap: () => widget.onNavigate(1),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                icon: Icons.calendar_month_outlined,
                                title: 'Bulan Ini',
                                value:
                                    _isLoading ? '-' : '$_pelanggaranBulanIni',
                                iconColor: const Color(0xFF27A9D6),
                                onTap: () => widget.onNavigate(2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                icon: Icons.report_problem_outlined,
                                title: 'Siswa SP',
                                value: _isLoading ? '-' : '$_siswaSP',
                                iconColor: const Color(0xFFE5394F),
                                onTap: () => widget.onNavigate(1),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Konten bawah (Pelanggaran Terbaru & Tombol Kelola Pelanggaran)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pelanggaran Terbaru',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _deepBlue,
                          ),
                        ),
                        TextButton(
                          onPressed: () => widget.onNavigate(1),
                          child: const Text(
                            'Lihat Semua >',
                            style: TextStyle(
                              color: _primaryBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_pelanggaranTerbaru.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Center(
                          child: Text(
                            'Belum ada data pelanggaran tercatat.',
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                      )
                    else
                      ..._pelanggaranTerbaru.map((item) {
                        final nama = (item['nama'] ?? 'Siswa').toString();
                        final jenis =
                            (item['jenis_pelanggaran'] ?? 'Pelanggaran')
                                .toString();
                        final tanggal = (item['tanggal'] ?? '-').toString();
                        final poin = (item['poin'] ?? 0).toString();
                        final totalPoin =
                            (item['total_poin'] as num?)?.toInt() ?? 0;
                        final status = _getStatusFromPoin(totalPoin);

                        return _buildViolationCard(
                          nama: nama,
                          pelanggaran: jenis,
                          tanggal: tanggal,
                          poin: '$poin poin',
                          status: status['label'] as String,
                          statusColor: status['bg'] as Color,
                          statusTextColor: status['text'] as Color,
                          onTap: () => widget.onNavigate(1),
                        );
                      }),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () => widget.onNavigate(1),
                        icon: const Icon(Icons.warning_amber_rounded),
                        label: const Text(
                          'Kelola Pelanggaran',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(icon, color: iconColor, size: 22),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: _deepBlue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildViolationCard({
    required String nama,
    required String pelanggaran,
    required String tanggal,
    required String poin,
    required String status,
    required Color statusColor,
    required Color statusTextColor,
    required VoidCallback onTap,
  }) {
    final initial = nama.isNotEmpty ? nama[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE5F0FF),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _primaryBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _deepBlue,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        pelanggaran,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$tanggal • $poin',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusTextColor,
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
}
