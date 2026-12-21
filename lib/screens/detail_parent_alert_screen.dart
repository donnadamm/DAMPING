import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/violation_service.dart';

class DetailParentAlertScreen extends StatefulWidget {
  final int? violationId;
  final String namaSiswa;
  final String kelasSiswa;
  final String jenisPelanggaran;
  final String kategoriPelanggaran;
  final String tindakLanjutGuru;
  final String tanggal;
  final String poin;
  final String totalSkor;
  final String statusSp;
  final String catatanGuru;

  const DetailParentAlertScreen({
    super.key,
    this.violationId,
    this.namaSiswa = 'Andi Pratama',
    this.kelasSiswa = 'X RPL 1',
    this.jenisPelanggaran = 'Terlambat masuk sekolah',
    this.kategoriPelanggaran = 'Ringan',
    this.tindakLanjutGuru = 'Nasihat lisan',
    this.tanggal = '12 Sep 2026 • 08:15',
    this.poin = '+5 poin',
    this.totalSkor = '35 Poin',
    this.statusSp = 'SP 1',
    this.catatanGuru =
        'Andi datang terlambat 15 menit setelah bel masuk berbunyi. Mohon Bapak/Ibu mengingatkan agar anak berangkat lebih awal.',
  });

  @override
  State<DetailParentAlertScreen> createState() =>
      _DetailParentAlertScreenState();
}

class _DetailParentAlertScreenState extends State<DetailParentAlertScreen> {
  String? _readAtDisplay;

  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    final id = widget.violationId;
    if (id == null) return;
    try {
      final readIso = await ViolationService.instance.markParentAlertRead(id);
      final parsed = DateTime.tryParse(readIso);
      if (!mounted) return;
      setState(() {
        _readAtDisplay = parsed != null
            ? DateFormat('dd MMM yyyy • HH:mm', 'id_ID').format(parsed)
            : readIso;
      });
    } catch (_) {
      // Abaikan jika gagal update timestamp saat demo offline
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF163B75),
        title: const Text(
          'Detail Parent Alert',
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF246BCE), Color(0xFF1E56A0)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pelanggaran Baru',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _readAtDisplay != null
                              ? 'Telah dibaca pada $_readAtDisplay'
                              : 'Informasi resmi untuk orang tua/wali',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFFE5F0FF),
                    child: Text(
                      widget.namaSiswa.isNotEmpty
                          ? widget.namaSiswa[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF246BCE),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.namaSiswa,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF163B75),
                          ),
                        ),
                        Text(
                          widget.kelasSiswa,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(widget.kategoriPelanggaran),
                    backgroundColor: const Color(0xFFE8F1FF),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.jenisPelanggaran,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF163B75),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.poin,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.redAccent,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.tanggal,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                  const Divider(height: 24),
                  Text(
                    'Tindak Lanjut Guru: ${widget.tindakLanjutGuru}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF163B75),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Catatan Guru:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.catatanGuru,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFE8C7), width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total skor saat ini',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.totalSkor,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF163B75),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE8C7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.statusSp,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE88A00),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                side: const BorderSide(color: Color(0xFF246BCE), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Tutup Detail',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF246BCE),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
