import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/session_service.dart';
import '../services/violation_service.dart';

class CatatPelanggaranScreen extends StatefulWidget {
  const CatatPelanggaranScreen({super.key});

  @override
  State<CatatPelanggaranScreen> createState() => _CatatPelanggaranScreenState();
}

class _CatatPelanggaranScreenState extends State<CatatPelanggaranScreen> {
  final TextEditingController _poinController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();

  static const List<String> _tindakLanjutOptions = [
    'Nasihat lisan',
    'Teguran tertulis',
    'Konseling BK',
    'Pemanggilan orang tua',
    'Pembinaan khusus',
  ];

  List<Map<String, Object?>> _students = [];
  List<Map<String, Object?>> _jenisPelanggaran = [];

  int? _selectedStudentId;
  int? _selectedViolationTypeId;
  String _selectedTindakLanjut = _tindakLanjutOptions.first;
  DateTime _selectedDate = DateTime.now();

  bool _isLoading = true;
  bool _isSaving = false;

  Map<String, Object?>? get _selectedViolation {
    for (final item in _jenisPelanggaran) {
      if ((item['id'] as num?)?.toInt() == _selectedViolationTypeId) {
        return item;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    _poinController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _loadFormData() async {
    try {
      final students = await ViolationService.instance.getStudents();
      final types =
          await ViolationService.instance.getViolationTypes(onlyActive: true);
      if (!mounted) return;
      setState(() {
        _students = students;
        _jenisPelanggaran = types;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Gagal memuat data formulir: $e', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  Future<void> _pilihTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _simpanPelanggaran() async {
    if (_selectedStudentId == null) {
      _showMessage('Pilih siswa terlebih dahulu.', isError: true);
      return;
    }
    final jenis = _selectedViolation;
    if (jenis == null) {
      _showMessage('Pilih jenis pelanggaran terlebih dahulu.', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final user = SessionService.instance.currentUser;
      await ViolationService.instance.addViolation(
        studentId: _selectedStudentId!,
        teacherId: user?.id,
        violationTypeId: (jenis['id'] as num).toInt(),
        violationName: (jenis['name'] ?? '-').toString(),
        points: (jenis['points'] as num).toInt(),
        kategoriPelanggaran: (jenis['category'] ?? 'Ringan').toString(),
        tindakLanjutGuru: _selectedTindakLanjut,
        directSp: jenis['direct_sp']?.toString(),
        description: _catatanController.text,
        occurredAt: _selectedDate,
      );
      if (!mounted) return;
      _showMessage('Pelanggaran berhasil disimpan.');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _showMessage('Gagal menyimpan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('dd MMM yyyy', 'id_ID').format(_selectedDate);
    final selectedType = _selectedViolation;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Catat Pelanggaran',
          style: TextStyle(
            color: Color(0xFF0C356A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0C356A),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Pilih Siswa *'),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedStudentId,
                    isExpanded: true,
                    hint: const Text('Pilih siswa'),
                    items: _students.map((s) {
                      final cls = (s['class_name'] ?? '-').toString();
                      return DropdownMenuItem<int>(
                        value: (s['id'] as num).toInt(),
                        child: Text(
                          '${s['name']} ($cls • ${s['nis']})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _selectedStudentId = v),
                  ),
                  const SizedBox(height: 18),
                  _label('Jenis Pelanggaran *'),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedViolationTypeId,
                    isExpanded: true,
                    hint: const Text('Pilih jenis pelanggaran'),
                    items: _jenisPelanggaran.map((item) {
                      return DropdownMenuItem<int>(
                        value: (item['id'] as num).toInt(),
                        child: Text(
                          '${item['name']} (${item['category']} • ${item['points']} poin)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedViolationTypeId = v;
                        final sel = _selectedViolation;
                        _poinController.text =
                            sel == null ? '' : '${sel['points']}';
                      });
                    },
                  ),
                  if (selectedType != null) ...[
                    const SizedBox(height: 10),
                    Chip(
                      label: Text('Kategori: ${selectedType['category']}'),
                      backgroundColor: const Color(0xFFE8F1FF),
                    ),
                  ],
                  const SizedBox(height: 18),
                  _label('Tindak Lanjut Guru *'),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTindakLanjut,
                    isExpanded: true,
                    items: _tindakLanjutOptions
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedTindakLanjut = v);
                    },
                  ),
                  const SizedBox(height: 18),
                  _label('Tanggal Kejadian *'),
                  InkWell(
                    onTap: _pilihTanggal,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        suffixIcon: Icon(
                          Icons.calendar_today_outlined,
                          color: Color(0xFF246BCE),
                        ),
                      ),
                      child: Text(formattedDate),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _label('Poin Pelanggaran'),
                  TextField(
                    controller: _poinController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      fillColor: Color(0xFFF8FAFC),
                      hintText: 'Otomatis sesuai jenis pelanggaran',
                    ),
                  ),
                  const SizedBox(height: 18),
                  _label('Catatan Guru (Opsional)'),
                  TextField(
                    controller: _catatanController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'Tambahkan kronologi singkat atau catatan pembinaan...',
                    ),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _isSaving ||
                            _students.isEmpty ||
                            _jenisPelanggaran.isEmpty
                        ? null
                        : _simpanPelanggaran,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan Pelanggaran'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Color(0xFF0C356A),
          ),
        ),
      );
}
