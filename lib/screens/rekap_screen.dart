import 'package:flutter/material.dart';
import '../models/violation.dart';
import '../services/report_generator_service.dart';
import '../services/session_service.dart';
import '../services/violation_service.dart';

class RekapScreen extends StatefulWidget {
  const RekapScreen({super.key});

  @override
  State<RekapScreen> createState() => _RekapScreenState();
}

class _RekapScreenState extends State<RekapScreen> {
  static const List<String> _filters = [
    'Minggu Ini',
    'Bulan Ini',
    'Semester 1',
    'Tahun 2026',
  ];

  String _selectedFilter = 'Bulan Ini';
  bool _isLoading = true;
  bool _isExporting = false;
  RekapSummary? _summary;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final data =
          await ViolationService.instance.getRekapByPeriod(_selectedFilter);
      if (!mounted) return;
      setState(() {
        _summary = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat rekap: $e')),
      );
    }
  }

  Future<void> _downloadPdf() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final user = SessionService.instance.currentUser;
      final summary = _summary;
      await ReportGeneratorService().generateRekapBulananPdf(
        periodeLabel: _selectedFilter,
        violations: summary?.violations ?? [],
        totalNormal: summary?.totalNormal,
        totalSp1: summary?.totalSp1,
        totalSp2: summary?.totalSp2,
        totalSp3: summary?.totalSp3,
        namaGuruBk: user?.name ?? 'Administrator Sekolah',
        nipGuruBk: user?.identityNumber?.isNotEmpty == true
            ? 'NIP. ${user!.identityNumber}'
            : 'NIP. -',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat PDF: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _cetakDrafSp(Violation v) async {
    try {
      final historyRaw =
          await ViolationService.instance.getStudentHistory(v.studentId!);
      final totalPoin =
          await ViolationService.instance.getStudentTotalPoints(v.studentId!);
      final kronologi = historyRaw
          .map((row) => Violation.fromMap({
                ...row,
                'nama_siswa': v.namaSiswa,
                'nis': v.nis,
                'nama_kelas': v.kelas,
              }))
          .toList();

      await ReportGeneratorService().generateSuratPeringatanPdf(
        namaSiswa: v.namaSiswa,
        nis: v.nis,
        kelas: v.kelas,
        jenisSp: v.statusVerifikasi,
        totalPoin: totalPoin,
        kronologi: kronologi,
        statusVerifikasiSp: v.statusVerifikasiSp,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mencetak SP: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final topTypes = summary?.topTypes ?? [];
    final topClasses = summary?.topClasses ?? [];
    final maxType =
        topTypes.isEmpty ? 1 : (topTypes.first['count'] as int).clamp(1, 9999);
    final maxClass = topClasses.isEmpty
        ? 1
        : (topClasses.first['count'] as int).clamp(1, 9999);
    final approvedSpList = (summary?.violations ?? [])
        .where((v) =>
            v.statusVerifikasiSp == 'Disetujui Admin' && v.studentId != null)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Rekap Laporan',
          style: TextStyle(
            color: Color(0xFF0C356A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
        actions: [
          IconButton(
            tooltip: 'Cetak / Unduh PDF',
            onPressed: _isExporting ? null : _downloadPdf,
            icon: const Icon(Icons.print_outlined, color: Color(0xFF246BCE)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _filters.map((filter) {
                          final isSelected = _selectedFilter == filter;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(filter),
                              selected: isSelected,
                              selectedColor: const Color(0xFF246BCE),
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade700,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              onSelected: (_) {
                                setState(() => _selectedFilter = filter);
                                _loadData();
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: _buildSummaryCard(
                            'Total Kasus',
                            '${summary?.totalKasus ?? 0}',
                            Icons.assignment_late_outlined,
                            Colors.redAccent,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _buildSummaryCard(
                            'Siswa di-SP',
                            '${summary?.totalSiswaSp ?? 0}',
                            Icons.warning_amber_rounded,
                            Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kasus Sering Terjadi',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0C356A),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (topTypes.isEmpty)
                            const Text(
                              'Belum ada kasus tercatat pada periode ini.',
                              style: TextStyle(color: Colors.grey),
                            )
                          else
                            ...topTypes.take(5).map((item) {
                              final count = item['count'] as int;
                              return _buildStatBar(
                                item['name'].toString(),
                                count,
                                maxType,
                                const Color(0xFF246BCE),
                              );
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'Kelas Pelanggaran Terbanyak',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0C356A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (topClasses.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: const Text(
                          'Belum ada data kelas pada periode ini.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    else
                      ...List.generate(topClasses.length, (i) {
                        final cls = topClasses[i];
                        final count = cls['count'] as int;
                        return _buildRankItem(
                          rank: '${i + 1}',
                          title: cls['name'].toString(),
                          wali: 'Wali: ${cls['wali']}',
                          count: count,
                          maxCount: maxClass,
                        );
                      }),

                    if (approvedSpList.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      const Text(
                        'SP Terverifikasi Siap Cetak',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0C356A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...approvedSpList.map(
                        (v) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          child: ListTile(
                            title: Text(
                              v.namaSiswa,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0C356A),
                              ),
                            ),
                            subtitle:
                                Text('${v.kelas} • ${v.statusVerifikasi}'),
                            trailing: ElevatedButton.icon(
                              onPressed: () => _cetakDrafSp(v),
                              style: ElevatedButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              icon: const Icon(Icons.print, size: 16),
                              label: const Text(
                                'Cetak Draf SP',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isExporting ? null : _downloadPdf,
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Unduh Laporan PDF'),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    String count,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            count,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _buildStatBar(String title, int value, int maxValue, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C356A),
                  ),
                ),
              ),
              Text(
                '$value Kasus',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (value / maxValue).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankItem({
    required String rank,
    required String title,
    required String wali,
    required int count,
    required int maxCount,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F1FF),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  rank,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF246BCE),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF0C356A),
                      ),
                    ),
                    Text(
                      wali,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                '$count kasus',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.redAccent,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (count / maxCount).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}
