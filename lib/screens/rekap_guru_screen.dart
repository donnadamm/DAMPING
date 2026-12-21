import 'package:flutter/material.dart';
import '../services/report_generator_service.dart';
import '../services/session_service.dart';
import '../services/violation_service.dart';

class RekapGuruScreen extends StatefulWidget {
  const RekapGuruScreen({super.key});

  @override
  State<RekapGuruScreen> createState() => _RekapGuruScreenState();
}

class _RekapGuruScreenState extends State<RekapGuruScreen> {
  static const List<String> _periods = ['Minggu Ini', 'Bulan Ini', 'Semester 1'];
  String _selectedPeriod = 'Bulan Ini';
  bool _isLoading = true;
  bool _isExporting = false;
  RekapSummary? _summary;

  @override
  void initState() {
    super.initState();
    _loadRekap();
  }

  Future<void> _loadRekap() async {
    setState(() => _isLoading = true);
    try {
      final data =
          await ViolationService.instance.getRekapByPeriod(_selectedPeriod);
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

  Future<void> _exportPdf() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final user = SessionService.instance.currentUser;
      final summary = _summary;
      await ReportGeneratorService().generateRekapBulananPdf(
        periodeLabel: _selectedPeriod,
        violations: summary?.violations ?? [],
        totalNormal: summary?.totalNormal,
        totalSp1: summary?.totalSp1,
        totalSp2: summary?.totalSp2,
        totalSp3: summary?.totalSp3,
        namaGuruBk: user?.name ?? 'Guru BK / Wali Kelas',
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

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final topClasses = summary?.topClasses ?? [];
    final topTypes = summary?.topTypes ?? [];
    final maxClassCount = topClasses.isEmpty
        ? 1
        : (topClasses.first['count'] as int).clamp(1, 9999);
    final maxTypeCount =
        topTypes.isEmpty ? 1 : (topTypes.first['count'] as int).clamp(1, 9999);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF163B75),
        automaticallyImplyLeading: false,
        title: const Text(
          'Rekapitulasi Pelanggaran',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Cetak / Unduh PDF',
            onPressed: _isExporting ? null : _exportPdf,
            icon: const Icon(Icons.print_outlined, color: Color(0xFF246BCE)),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadRekap,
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
                        children: _periods.map((period) {
                          final selected = _selectedPeriod == period;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(period),
                              selected: selected,
                              selectedColor: const Color(0xFF246BCE),
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : Colors.grey.shade700,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                              onSelected: (_) {
                                setState(() => _selectedPeriod = period);
                                _loadRekap();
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
                          child: _buildSummaryBox(
                            'Total\nKasus',
                            '${summary?.totalKasus ?? 0}',
                            const Color(0xFF246BCE),
                            Colors.blue.shade50,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSummaryBox(
                            'SP 1',
                            '${summary?.totalSp1 ?? 0}',
                            const Color(0xFFE88A00),
                            const Color(0xFFFFE8C7),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSummaryBox(
                            'SP 2/3',
                            '${(summary?.totalSp2 ?? 0) + (summary?.totalSp3 ?? 0)}',
                            const Color(0xFFE5394F),
                            const Color(0xFFFFE1E5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSummaryBox(
                            'Normal',
                            '${summary?.totalNormal ?? 0}',
                            const Color(0xFF42A85F),
                            const Color(0xFFDDF5E3),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    const Text(
                      'Jenis Pelanggaran Terbanyak',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF163B75),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildCardContainer(
                      topTypes.isEmpty
                          ? const Text(
                              'Belum ada data pelanggaran pada periode ini.',
                              style: TextStyle(color: Colors.grey),
                            )
                          : Column(
                              children: topTypes.take(5).map((item) {
                                final count = item['count'] as int;
                                return _buildBarItem(
                                  item['name'].toString(),
                                  count,
                                  maxTypeCount,
                                  const Color(0xFF246BCE),
                                );
                              }).toList(),
                            ),
                    ),
                    const SizedBox(height: 24),

                    const Text(
                      'Kelas Pelanggaran Terbanyak',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF163B75),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildCardContainer(
                      topClasses.isEmpty
                          ? const Text(
                              'Belum ada statistik kelas pada periode ini.',
                              style: TextStyle(color: Colors.grey),
                            )
                          : Column(
                              children: List.generate(topClasses.length, (i) {
                                final cls = topClasses[i];
                                final count = cls['count'] as int;
                                final color = i == 0
                                    ? const Color(0xFFE5394F)
                                    : i == 1
                                        ? const Color(0xFFE88A00)
                                        : const Color(0xFF27A9D6);
                                return _buildBarItem(
                                  cls['name'].toString(),
                                  count,
                                  maxClassCount,
                                  color,
                                  suffix: '$count kasus',
                                );
                              }),
                            ),
                    ),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isExporting ? null : _exportPdf,
                        icon: _isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.picture_as_pdf_outlined),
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

  Widget _buildCardContainer(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSummaryBox(
    String title,
    String value,
    Color textColor,
    Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: textColor.withValues(alpha: 0.9),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarItem(
    String title,
    int value,
    int max,
    Color color, {
    String? suffix,
  }) {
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
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF163B75),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                suffix ?? '$value',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (value / max).clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
