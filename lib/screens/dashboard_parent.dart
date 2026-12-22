import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/local_database.dart';
import '../services/notification_service.dart';
import '../services/session_service.dart';
import '../services/violation_service.dart';
import '../widgets/exit_confirm_wrapper.dart';
import 'detail_parent_alert_screen.dart';
import 'notifikasi_parent_screen.dart';
import 'profil_parent_screen.dart';
import 'riwayat_parent_screen.dart';

class DashboardParentScreen extends StatefulWidget {
  const DashboardParentScreen({super.key});

  @override
  State<DashboardParentScreen> createState() => _DashboardParentScreenState();
}

class _DashboardParentScreenState extends State<DashboardParentScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _BerandaParentContent(
        onNavigate: (index) => setState(() => _selectedIndex = index),
      ),
      const NotifikasiParentScreen(),
      const RiwayatParentScreen(),
      const ProfilParentScreen(),
    ];

    return ExitConfirmWrapper(
      selectedIndex: _selectedIndex,
      onBackToHome: () => setState(() => _selectedIndex = 0),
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
            onTap: (index) => setState(() => _selectedIndex = index),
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
                icon: Icon(Icons.notifications_none_rounded),
                label: 'Notifikasi',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history_rounded),
                label: 'Riwayat',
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

class _BerandaParentContent extends StatefulWidget {
  final Function(int) onNavigate;

  const _BerandaParentContent({required this.onNavigate});

  @override
  State<_BerandaParentContent> createState() => _BerandaParentContentState();
}

class _BerandaParentContentState extends State<_BerandaParentContent> {
  static const Color _primaryBlue = Color(0xFF246BCE);
  static const Color _deepBlue = Color(0xFF163B75);

  bool _isLoading = true;
  String _parentName = 'Orang Tua';
  String _studentName = 'Belum Terhubung';
  String _className = '-';
  int _totalPoints = 0;
  String _spStatus = 'Normal';
  String _nextSpLabel = 'Batas SP berikutnya';
  int _nextSpTarget = 50;
  int _unreadCount = 0;
  Map<String, Object?>? _latestViolation;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final user = SessionService.instance.currentUser;
      final db = await LocalDatabase.instance.database;

      String parentName = user?.name ?? 'Orang Tua';
      int? studentId = user?.studentId;

      if (studentId == null && user?.id != null) {
        final userRows = await db.query(
          'users',
          columns: ['name', 'student_id'],
          where: 'id = ?',
          whereArgs: [user!.id],
          limit: 1,
        );
        if (userRows.isNotEmpty) {
          parentName = (userRows.first['name'] ?? parentName).toString();
          studentId = (userRows.first['student_id'] as num?)?.toInt();
        }
      }

      String studentName = 'Belum Terhubung';
      String className = '-';
      int totalPoints = 0;
      String spStatus = 'Normal';
      String nextSpLabel = 'Belum ada batas SP berikutnya';
      int nextSpTarget = 50;
      Map<String, Object?>? latestViolation;

      if (studentId != null) {
        final studentRows = await db.rawQuery('''
          SELECT s.id, s.name, c.name AS class_name
          FROM students s
          LEFT JOIN classes c ON c.id = s.class_id
          WHERE s.id = ?
          LIMIT 1
        ''', [studentId]);

        if (studentRows.isNotEmpty) {
          studentName = (studentRows.first['name'] ?? 'Siswa').toString();
          className = (studentRows.first['class_name'] ?? '-').toString();
        }

        totalPoints =
            await ViolationService.instance.getStudentTotalPoints(studentId);
        spStatus =
            await ViolationService.instance.determineSpStatus(totalPoints);

        final rules = await ViolationService.instance.getSpRules();
        for (final rule in rules) {
          final minPts = (rule['min_points'] as num?)?.toInt() ?? 0;
          if (minPts > totalPoints) {
            final ruleName = (rule['name'] ?? 'SP').toString();
            nextSpTarget = minPts;
            nextSpLabel = 'Menuju $ruleName ($minPts poin)';
            break;
          }
        }
        if (nextSpLabel == 'Belum ada batas SP berikutnya' &&
            rules.isNotEmpty) {
          final lastMin = (rules.last['min_points'] as num?)?.toInt() ?? 100;
          nextSpTarget = lastMin > 0 ? lastMin : 100;
          nextSpLabel = 'Batas tertinggi tercapai ($spStatus)';
        }

        final history =
            await ViolationService.instance.getStudentHistory(studentId);
        if (history.isNotEmpty) {
          latestViolation = history.first;
        }
      }

      final unreadCount =
          await NotificationService.instance.getCurrentUserUnreadCount();

      if (!mounted) return;
      setState(() {
        _parentName = parentName;
        _studentName = studentName;
        _className = className;
        _totalPoints = totalPoints;
        _spStatus = spStatus;
        _nextSpLabel = nextSpLabel;
        _nextSpTarget = nextSpTarget;
        _unreadCount = unreadCount;
        _latestViolation = latestViolation;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(Object? value) {
    if (value == null) return '-';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return DateFormat('dd MMM yyyy • HH:mm', 'id_ID').format(parsed.toLocal());
  }

  Color _spColor(String status) {
    if (status.contains('SP 3') || status.contains('SP-3')) {
      return const Color(0xFFE5394F);
    }
    if (status.contains('SP 2') || status.contains('SP-2')) {
      return const Color(0xFFE88A00);
    }
    if (status.contains('SP 1') || status.contains('SP-1')) {
      return const Color(0xFFE88A00);
    }
    return const Color(0xFF42A85F);
  }

  Color _spBgColor(String status) {
    if (status.contains('SP 3') || status.contains('SP-3')) {
      return const Color(0xFFFFE1E5);
    }
    if (status.contains('SP 2') ||
        status.contains('SP-2') ||
        status.contains('SP 1') ||
        status.contains('SP-1')) {
      return const Color(0xFFFFE8C7);
    }
    return const Color(0xFFDDF5E3);
  }

  @override
  Widget build(BuildContext context) {
    final progressValue = _nextSpTarget > 0
        ? (_totalPoints / _nextSpTarget).clamp(0.0, 1.0)
        : 0.0;
    final spTextColor = _spColor(_spStatus);
    final spBgColor = _spBgColor(_spStatus);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(104),
        child: Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 16,
            left: 20,
            right: 20,
            bottom: 18,
          ),
          decoration: const BoxDecoration(
            color: _primaryBlue,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white,
                child: Icon(
                  Icons.family_restroom_rounded,
                  color: _primaryBlue,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Halo, ${_parentName.replaceAll(RegExp(r'\s*\([^)]*\)'), '')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Monitoring Kedisiplinan Siswa',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () => widget.onNavigate(1),
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (_unreadCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          _unreadCount > 9 ? '9+' : '$_unreadCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: _primaryBlue,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: _primaryBlue),
              )
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kartu Identitas Anak
                    InkWell(
                      onTap: () => widget.onNavigate(2),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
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
                                  _studentName.isNotEmpty
                                      ? _studentName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: _primaryBlue,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _studentName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: _deepBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _className,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: Colors.grey,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Kartu Total Skor & Status SP
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: spBgColor, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Total Skor',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$_totalPoints Poin',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: _deepBlue,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: spBgColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Status: ',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: spTextColor,
                                      ),
                                    ),
                                    Text(
                                      _spStatus,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: spTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _nextSpLabel,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                              Text(
                                '$_totalPoints / $_nextSpTarget',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _deepBlue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progressValue,
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade200,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(spTextColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Header Notifikasi Terbaru
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Notifikasi Terbaru',
                          style: TextStyle(
                            fontSize: 16,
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
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildLatestViolationCard(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildLatestViolationCard() {
    final v = _latestViolation;
    if (v == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: Color(0xFF42A85F),
              size: 40,
            ),
            SizedBox(height: 10),
            Text(
              'Belum ada catatan pelanggaran',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: _deepBlue,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Semua laporan terbaru akan langsung muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    final violationId = (v['id'] as num?)?.toInt();
    final violationName = (v['violation_name'] ?? 'Pelanggaran').toString();
    final points = (v['points'] as num?)?.toInt() ?? 0;
    final category = (v['kategori_pelanggaran'] ?? 'Ringan').toString();
    final tindakLanjut =
        (v['tindak_lanjut_guru'] ?? 'Pembinaan lisan').toString();
    final description =
        (v['description'] ?? 'Tidak ada catatan tambahan.').toString();
    final spStatus = (v['sp_status'] ?? 'Normal').toString();
    final createdAt = _formatDate(v['created_at'] ?? v['occurred_at']);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryBlue.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F1FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: _primaryBlue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pelanggaran Baru',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _deepBlue,
                          ),
                        ),
                        Text(
                          '+$points poin',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$_studentName melakukan pelanggaran "$violationName".',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      createdAt,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailParentAlertScreen(
                      violationId: violationId,
                      namaSiswa: _studentName,
                      kelasSiswa: _className,
                      jenisPelanggaran: violationName,
                      kategoriPelanggaran: category,
                      tindakLanjutGuru: tindakLanjut,
                      tanggal: createdAt,
                      poin: '+$points poin',
                      totalSkor: '$_totalPoints Poin',
                      statusSp: spStatus,
                      catatanGuru: description,
                    ),
                  ),
                );
                _loadData();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Lihat Detail',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}