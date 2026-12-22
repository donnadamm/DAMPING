import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/local_database.dart';
import '../services/session_service.dart';
import '../services/violation_service.dart';
import 'detail_parent_alert_screen.dart';

class RiwayatParentScreen extends StatefulWidget {
  const RiwayatParentScreen({super.key});

  @override
  State<RiwayatParentScreen> createState() => _RiwayatParentScreenState();
}

class _RiwayatParentScreenState extends State<RiwayatParentScreen> {
  String _selectedCategory = 'Semua Kategori';
  bool _isLoading = true;
  String _studentName = 'Belum Terhubung';
  String _className = '-';
  int _totalPoints = 0;

  List<Map<String, Object?>> _history = [];

  final List<String> _categories = const [
    'Semua Kategori',
    'Ringan',
    'Sedang',
    'Berat',
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final user = SessionService.instance.currentUser;
      final db = await LocalDatabase.instance.database;

      int? studentId = user?.studentId;

      if (studentId == null && user?.id != null) {
        final userRows = await db.query(
          'users',
          columns: ['student_id'],
          where: 'id = ?',
          whereArgs: [user!.id],
          limit: 1,
        );

        if (userRows.isNotEmpty) {
          studentId = (userRows.first['student_id'] as num?)?.toInt();
        }
      }

      if (studentId == null) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _history = [];
        });
        return;
      }

      final studentRows = await db.rawQuery('''
        SELECT s.name, c.name AS class_name
        FROM students s
        LEFT JOIN classes c ON c.id = s.class_id
        WHERE s.id = ?
        LIMIT 1
      ''', [studentId]);

      final history =
          await ViolationService.instance.getStudentHistory(studentId);

      final totalPoints =
          await ViolationService.instance.getStudentTotalPoints(studentId);

      if (!mounted) return;

      setState(() {
        if (studentRows.isNotEmpty) {
          _studentName = (studentRows.first['name'] ?? 'Siswa').toString();
          _className = (studentRows.first['class_name'] ?? '-').toString();
        }

        _history = history;
        _totalPoints = totalPoints;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, Object?>> get _filteredHistory {
    if (_selectedCategory == 'Semua Kategori') {
      return _history;
    }

    return _history.where((item) {
      final cat = (item['kategori_pelanggaran'] ?? '').toString();
      return cat == _selectedCategory;
    }).toList();
  }

  String _formatDate(Object? value) {
    if (value == null) return '-';

    final parsed = DateTime.tryParse(value.toString());

    if (parsed == null) return value.toString();

    return DateFormat('dd MMM yyyy', 'id_ID').format(parsed.toLocal());
  }

  Color _statusBg(String status) {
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

  Color _statusText(String status) {
    if (status.contains('SP 3') || status.contains('SP-3')) {
      return const Color(0xFFE5394F);
    }

    if (status.contains('SP 2') ||
        status.contains('SP-2') ||
        status.contains('SP 1') ||
        status.contains('SP-1')) {
      return const Color(0xFFE88A00);
    }

    return const Color(0xFF42A85F);
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredHistory;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF163B75),
        elevation: 0,
        title: const Text(
          'Riwayat Pelanggaran',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: Colors.grey.shade200,
            height: 1,
          ),
        ),
      ),
      body: Column(
        children: [
          // Header Identitas Anak
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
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
                        color: Color(0xFF2C7DEB),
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
                          color: Color(0xFF163B75),
                        ),
                      ),
                      const SizedBox(height: 4),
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
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Filter Kategori
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCategory,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.grey,
                    size: 20,
                  ),
                  items: _categories.map((cat) {
                    return DropdownMenuItem<String>(
                      value: cat,
                      child: Text(
                        cat,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedCategory = val);
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // List Riwayat
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF2C7DEB),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadHistory,
                    color: const Color(0xFF2C7DEB),
                    child: items.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 100),
                              Icon(
                                Icons.history_rounded,
                                size: 60,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: Text(
                                  'Belum ada riwayat pelanggaran',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              return _buildRiwayatItem(items[index]);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiwayatItem(Map<String, Object?> item) {
    final violationId = (item['id'] as num?)?.toInt();
    final date = _formatDate(
      item['occurred_at'] ?? item['created_at'],
    );

    final title = (item['violation_name'] ?? 'Pelanggaran').toString();
    final points = (item['points'] as num?)?.toInt() ?? 0;
    final status = (item['sp_status'] ?? 'Normal').toString();
    final category = (item['kategori_pelanggaran'] ?? 'Ringan').toString();

    final tindakLanjut =
        (item['tindak_lanjut_guru'] ?? 'Pembinaan lisan').toString();

    final description =
        (item['description'] ?? 'Tidak ada catatan tambahan.').toString();

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailParentAlertScreen(
              violationId: violationId,
              namaSiswa: _studentName,
              kelasSiswa: _className,
              jenisPelanggaran: title,
              kategoriPelanggaran: category,
              tindakLanjutGuru: tindakLanjut,
              tanggal: date,
              poin: '+$points poin',
              totalSkor: '$_totalPoints Poin',
              statusSp: status,
              catatanGuru: description,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF163B75),
                    ),
                  ),
                  const SizedBox(height: 6),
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
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: _statusBg(status),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: _statusText(status),
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
