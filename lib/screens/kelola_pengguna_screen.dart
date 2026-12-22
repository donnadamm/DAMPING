import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/material.dart';

import '../services/local_database.dart';
import 'tambah_pengguna_screen.dart';

class KelolaPenggunaScreen extends StatefulWidget {
  final String initialFilter;

  const KelolaPenggunaScreen({
    super.key,
    this.initialFilter = 'Semua',
  });

  @override
  State<KelolaPenggunaScreen> createState() => _KelolaPenggunaScreenState();
}

class _KelolaPenggunaScreenState extends State<KelolaPenggunaScreen> {
  static const Color primaryBlue = Color(0xFF2C7DEB);
  static const Color deepBlue = Color(0xFF0C356A);

  late String _selectedFilter;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, Object?>> _users = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _keyword = '';

  @override
  void initState() {
    super.initState();

    const filters = ['Semua', 'Guru', 'Orang Tua', 'Admin'];

    _selectedFilter =
        filters.contains(widget.initialFilter) ? widget.initialFilter : 'Semua';

    _searchController.addListener(() {
      if (!mounted) return;

      setState(() {
        _keyword = _searchController.text.trim().toLowerCase();
      });
    });

    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final users = await LocalDatabase.instance.getAll(
        'users',
        orderBy: 'name COLLATE NOCASE ASC',
      );

      if (!mounted) return;

      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat pengguna: $e';
      });
    }
  }

  String _roleLabel(Object? role) {
    switch (role?.toString()) {
      case 'guru':
        return 'Guru';
      case 'orang_tua':
        return 'Orang Tua';
      case 'admin':
        return 'Admin';
      default:
        return role?.toString() ?? '-';
    }
  }

  List<Map<String, Object?>> get _filteredUsers {
    return _users.where((user) {
      final role = _roleLabel(user['role']);

      if (_selectedFilter != 'Semua' && role != _selectedFilter) {
        return false;
      }

      final name = (user['name'] ?? '').toString().toLowerCase();
      final phone = (user['phone'] ?? '').toString().toLowerCase();
      final roleText = role.toLowerCase();

      return name.contains(_keyword) ||
          phone.contains(_keyword) ||
          roleText.contains(_keyword);
    }).toList();
  }

  int get _activeCount {
    return _filteredUsers.where((user) {
      return (user['is_active'] as int? ?? 1) == 1;
    }).length;
  }

  Future<void> _openAddUser() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TambahPenggunaScreen(),
      ),
    );

    if (result == true) {
      await _loadUsers();
    }
  }

  void _showAddOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const Text(
                'Tambah Pengguna',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: deepBlue,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pilih cara menambahkan data pengguna.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primaryBlue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_add_alt_1_rounded,
                    color: primaryBlue,
                  ),
                ),
                title: const Text(
                  'Tambah Manual',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: deepBlue,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  'Input satu pengguna (Guru, Orang Tua, atau Admin)',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Colors.grey,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _openAddUser();
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.upload_file_rounded,
                    color: Colors.green,
                  ),
                ),
                title: const Text(
                  'Import Guru (CSV)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: deepBlue,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  'Tambah banyak akun Guru sekaligus dari file .csv',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Colors.grey,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _importGuruCsv();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  Future<void> _importGuruCsv() async {
    try {
      // API file_picker versi 12 ke atas.
      final file = await fp.FilePicker.pickFile(
        type: fp.FileType.custom,
        allowedExtensions: ['csv'],
      );

      // Jika pengguna membatalkan pemilihan file.
      if (file == null) return;

      // Membaca isi file tanpa menggunakan dart:io.
      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes);
      final lines = const LineSplitter().convert(content);

      if (lines.isEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File CSV kosong.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      final db = await LocalDatabase.instance.database;

      int berhasil = 0;
      int dilewati = 0;

      for (int i = 0; i < lines.length; i++) {
        final rawLine = lines[i].trim();

        if (rawLine.isEmpty) continue;

        final parts = rawLine.split(',').map((e) => e.trim()).toList();

        if (parts.length < 2) {
          dilewati++;
          continue;
        }

        // Lewati baris header jika ada.
        final col0 = parts[0].toLowerCase();

        if (i == 0 && (col0 == 'nama' || col0 == 'name')) {
          continue;
        }

        final nama = parts[0];
        final hp = parts[1];

        final password =
            (parts.length >= 3 && parts[2].length >= 6) ? parts[2] : 'guru123';

        // Validasi nama dan nomor HP.
        if (nama.isEmpty ||
            hp.length < 8 ||
            !RegExp(r'^[0-9+]+$').hasMatch(hp)) {
          dilewati++;
          continue;
        }

        try {
          await db.insert('users', <String, Object?>{
            'name': nama,
            'phone': hp,
            'password_hash': _hashPassword(password),
            'role': 'guru',
            'student_id': null,
            'is_active': 1,
            'created_at': DateTime.now().toIso8601String(),
          });

          berhasil++;
        } catch (_) {
          // Lewati jika nomor HP sudah terdaftar.
          dilewati++;
        }
      }

      if (!mounted) return;

      await _loadUsers();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Import selesai: $berhasil guru ditambahkan, $dilewati dilewati.',
          ),
          backgroundColor: berhasil > 0 ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengimpor CSV: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = _filteredUsers;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Kelola Pengguna',
          style: TextStyle(
            color: deepBlue,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: deepBlue,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loadUsers,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama, nomor HP atau role...',
                hintStyle: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Colors.grey,
                ),
                suffixIcon: _keyword.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: _searchController.clear,
                        icon: const Icon(Icons.close),
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // FILTER ROLE
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: ['Semua', 'Guru', 'Orang Tua', 'Admin'].map((filter) {
                final isSelected = _selectedFilter == filter;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? primaryBlue : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color:
                              isSelected ? primaryBlue : Colors.grey.shade300,
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color:
                              isSelected ? Colors.white : Colors.grey.shade600,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // JUMLAH PENGGUNA
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$_selectedFilter • ${users.length} pengguna',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: deepBlue,
                    ),
                  ),
                ),
                Text(
                  '$_activeCount aktif',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ),

          // DAFTAR PENGGUNA
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadUsers,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : users.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.people_outline,
                                    size: 48,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _keyword.isNotEmpty
                                        ? 'Pengguna tidak ditemukan.'
                                        : 'Belum ada data pengguna.',
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadUsers,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              itemCount: users.length,
                              itemBuilder: (context, index) {
                                final user = users[index];

                                final name =
                                    (user['name'] ?? 'Tanpa Nama').toString();

                                final phone = (user['phone'] ?? '-').toString();

                                final role = _roleLabel(user['role']);

                                final isActive =
                                    (user['is_active'] as int? ?? 1) == 1;

                                return Column(
                                  children: [
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: CircleAvatar(
                                        radius: 22,
                                        backgroundColor:
                                            const Color(0xFFE8F1FF),
                                        child: Text(
                                          name.isNotEmpty
                                              ? name[0].toUpperCase()
                                              : '?',
                                          style: const TextStyle(
                                            color: primaryBlue,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: deepBlue,
                                          fontSize: 14,
                                        ),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          '$role • $phone\n'
                                          '${isActive ? 'Aktif' : 'Nonaktif'}',
                                          style: TextStyle(
                                            color: isActive
                                                ? Colors.grey.shade600
                                                : Colors.red.shade400,
                                            fontSize: 12,
                                            height: 1.5,
                                          ),
                                        ),
                                      ),
                                      isThreeLine: true,
                                    ),
                                    Divider(
                                      color: Colors.grey.shade200,
                                      height: 1,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddOptions,
        backgroundColor: primaryBlue,
        tooltip: 'Tambah pengguna',
        child: const Icon(
          Icons.add,
          color: Colors.white,
        ),
      ),
    );
  }
}
