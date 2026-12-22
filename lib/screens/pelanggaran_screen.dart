import 'package:flutter/material.dart';
import '../models/violation.dart';
import '../services/report_generator_service.dart';
import '../services/session_service.dart';
import '../services/violation_service.dart';
import 'catat_pelanggaran_screen.dart';

class PelanggaranScreen extends StatefulWidget {
  const PelanggaranScreen({super.key});

  @override
  State<PelanggaranScreen> createState() => _PelanggaranScreenState();
}

class _PelanggaranScreenState extends State<PelanggaranScreen> {
  String selectedFilter = 'Semua';
  String searchQuery = '';
  bool isLoading = true;
  List<Map<String, Object?>> pelanggaran = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPelanggaran();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPelanggaran() async {
    try {
      final data = await ViolationService.instance.getAllViolationsRaw();
      if (!mounted) return;
      setState(() {
        pelanggaran = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat pelanggaran: $e')),
      );
    }
  }

  List<Map<String, Object?>> get filteredPelanggaran {
    return pelanggaran.where((item) {
      final status = (item['sp_status'] ?? 'Normal').toString();
      final nama = (item['nama_siswa'] ?? '').toString().toLowerCase();
      final jenis = (item['violation_name'] ?? '').toString().toLowerCase();
      final query = searchQuery.toLowerCase();
      return (selectedFilter == 'Semua' || status == selectedFilter) &&
          (nama.contains(query) || jenis.contains(query));
    }).toList();
  }

  Color _statusBg(String status) {
    if (status.contains('SP 3')) return const Color(0xFFFFD8D8);
    if (status.contains('SP 2')) return const Color(0xFFFFE8C7);
    if (status.contains('SP 1')) return const Color(0xFFFFE1E5);
    return const Color(0xFFDDF5E3);
  }

  Color _statusFg(String status) {
    if (status.contains('SP 3')) return const Color(0xFFC62828);
    if (status.contains('SP 2')) return const Color(0xFFE88A00);
    if (status.contains('SP 1')) return const Color(0xFFE5394F);
    return const Color(0xFF42A85F);
  }

  Future<void> _bukaForm() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CatatPelanggaranScreen()),
    );
    if (result == true) await _loadPelanggaran();
  }

  Future<void> _konfirmasiHapus({
    required int violationId,
    required String namaSiswa,
    required String jenisPelanggaran,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hapus Pelanggaran?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Pelanggaran "$jenisPelanggaran" milik $namaSiswa akan dihapus permanen beserta notifikasi terkait.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(confirmContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              minimumSize: Size.zero,
            ),
            onPressed: () => Navigator.pop(confirmContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await ViolationService.instance.deleteViolation(violationId);
      if (!mounted) return;
      await _loadPelanggaran();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pelanggaran berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus pelanggaran: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _lihatDetail(Map<String, Object?> item) async {
    final studentId = (item['student_id'] as num).toInt();
    final violationId = (item['id'] as num).toInt();
    final isAdmin = SessionService.instance.currentUser?.role == 'admin';
    final spStatus = (item['sp_status'] ?? 'Normal').toString();
    final verifSp = (item['status_verifikasi_sp'] ?? 'Normal').toString();
    final riwayatRaw =
        await ViolationService.instance.getStudentHistory(studentId);
    final totalPoin =
        await ViolationService.instance.getStudentTotalPoints(studentId);
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text((item['nama_siswa'] ?? 'Detail Siswa').toString()),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('NIS: ${item['nis'] ?? '-'}'),
              Text('Kelas: ${item['nama_kelas'] ?? '-'}'),
              Text('Kategori: ${item['kategori_pelanggaran'] ?? 'Ringan'}'),
              Text(
                  'Tindak Lanjut: ${item['tindak_lanjut_guru'] ?? 'Nasihat lisan'}'),
              Text('Status SP: $spStatus ($verifSp)'),
              Text(
                'Dibaca Orang Tua: ${(item['is_read_by_parent'] as num?)?.toInt() == 1 ? "Ya (${item['read_at'] ?? '-'})" : "Belum"}',
              ),
              const SizedBox(height: 8),
              Text(
                'Total poin tercatat: $totalPoin',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Riwayat terbaru:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...riwayatRaw.take(5).map(
                    (row) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          '• ${row['violation_name']} (+${row['points']} poin)'),
                    ),
                  ),
            ],
          ),
        ),
        actions: [
          if (isAdmin &&
              spStatus != 'Normal' &&
              verifSp == 'Menunggu Verifikasi') ...[
            TextButton(
              onPressed: () async {
                await ViolationService.instance.updateSpVerification(
                  violationId: violationId,
                  statusVerifikasiSp: 'Ditolak',
                  verifiedBy: SessionService.instance.currentUser?.id,
                );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                await _loadPelanggaran();
              },
              child: const Text('Tolak SP',
                  style: TextStyle(color: Colors.redAccent)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: Size.zero),
              onPressed: () async {
                await ViolationService.instance.updateSpVerification(
                  violationId: violationId,
                  statusVerifikasiSp: 'Disetujui Admin',
                  verifiedBy: SessionService.instance.currentUser?.id,
                );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                await _loadPelanggaran();
              },
              child: const Text('Setujui SP'),
            ),
          ],
          if (verifSp == 'Disetujui Admin' && spStatus != 'Normal')
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(minimumSize: Size.zero),
              icon: const Icon(Icons.print, size: 16),
              label: const Text('Cetak Draf SP'),
              onPressed: () async {
                final kronologi = riwayatRaw
                    .map((row) => Violation.fromMap({
                          ...row,
                          'nama_siswa': item['nama_siswa'],
                          'nis': item['nis'],
                          'nama_kelas': item['nama_kelas'],
                        }))
                    .toList();
                await ReportGeneratorService().generateSuratPeringatanPdf(
                  namaSiswa: (item['nama_siswa'] ?? '-').toString(),
                  nis: (item['nis'] ?? '-').toString(),
                  kelas: (item['nama_kelas'] ?? '-').toString(),
                  jenisSp: spStatus,
                  totalPoin: totalPoin,
                  kronologi: kronologi,
                  statusVerifikasiSp: verifSp,
                );
              },
            ),
          TextButton.icon(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _konfirmasiHapus(
                violationId: violationId,
                namaSiswa: (item['nama_siswa'] ?? 'Siswa').toString(),
                jenisPelanggaran: (item['violation_name'] ?? '-').toString(),
              );
            },
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.redAccent,
              size: 18,
            ),
            label: const Text(
              'Hapus',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = filteredPelanggaran;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF246BCE),
        foregroundColor: Colors.white,
        title: const Text(
          'Pelanggaran',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Cari nama siswa atau pelanggaran...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF246BCE)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: ['Semua', 'SP 1', 'SP 2', 'SP 3', 'Normal'].map((f) {
                final selected = selectedFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: selected,
                    selectedColor: const Color(0xFF246BCE),
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : const Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => selectedFilter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                Text(
                  '${data.length} Pelanggaran',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF163B75),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: _loadPelanggaran,
                  icon: const Icon(Icons.refresh, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : data.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada data pelanggaran.\nTekan tombol + untuk mencatat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
                        itemCount: data.length,
                        itemBuilder: (_, i) {
                          final item = data[i];
                          final nama =
                              (item['nama_siswa'] ?? 'Siswa').toString();
                          final sp = (item['sp_status'] ?? 'Normal').toString();
                          final verif =
                              (item['status_verifikasi_sp'] ?? 'Normal')
                                  .toString();

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _lihatDetail(item),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: const Color(0xFFE5F0FF),
                                      child: Text(
                                        nama.isNotEmpty
                                            ? nama[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          color: Color(0xFF246BCE),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            nama,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: Color(0xFF163B75),
                                            ),
                                          ),
                                          Text(
                                            '${item['nama_kelas'] ?? '-'} • ${item['kategori_pelanggaran'] ?? 'Ringan'}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            (item['violation_name'] ?? '-')
                                                .toString(),
                                            style:
                                                const TextStyle(fontSize: 13.5),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${item['occurred_at'] ?? '-'} • +${item['points'] ?? 0} poin • $verif',
                                            style: const TextStyle(
                                              fontSize: 11.5,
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
                                        color: _statusBg(sp),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        sp,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                          color: _statusFg(sp),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF246BCE),
        foregroundColor: Colors.white,
        onPressed: _bukaForm,
        child: const Icon(Icons.add),
      ),
    );
  }
}
