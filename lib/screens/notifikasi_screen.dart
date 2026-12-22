import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  String _selectedFilter = 'Semua';

  List<Map<String, Object?>> _notifications = [];

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  // Mengambil notifikasi dari database sesuai akun yang login.
  Future<void> _loadNotifications() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final data = await NotificationService.instance.getTeacherNotifications();

      if (!mounted) return;

      setState(() {
        _notifications = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Gagal memuat notifikasi.';
        _isLoading = false;
      });
    }
  }

  // Menandai notifikasi sebagai sudah dibaca.
  Future<void> _markAsRead(Map<String, Object?> notification) async {
    final id = (notification['id'] as num?)?.toInt();
    final isRead = (notification['is_read'] as num?)?.toInt() ?? 0;

    if (id == null || isRead == 1) return;

    try {
      await NotificationService.instance.markAsRead(id);

      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui status notifikasi.'),
        ),
      );
    }
  }

  List<Map<String, Object?>> get _filteredNotifications {
    if (_selectedFilter == 'Belum Dibaca') {
      return _notifications.where((item) {
        return (item['is_read'] as num?)?.toInt() == 0;
      }).toList();
    }

    return _notifications;
  }

  int get _unreadCount {
    return _notifications.where((item) {
      return (item['is_read'] as num?)?.toInt() == 0;
    }).length;
  }

  // Menyesuaikan ikon berdasarkan jenis notifikasi.
  IconData _getIcon(String type) {
    switch (type.toLowerCase()) {
      case 'pelanggaran':
      case 'verifikasi':
        return Icons.assignment_late_outlined;
      case 'orang_tua':
        return Icons.family_restroom;
      case 'sp':
        return Icons.warning_amber_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _getIconColor(String type) {
    switch (type.toLowerCase()) {
      case 'pelanggaran':
      case 'verifikasi':
        return Colors.redAccent;
      case 'orang_tua':
        return Colors.orange;
      case 'sp':
        return Colors.deepOrange;
      default:
        return const Color(0xFF2C7DEB);
    }
  }

  // Mengubah tanggal database menjadi format yang mudah dibaca.
  String _formatDate(Object? value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return value.toString();

    final now = DateTime.now();
    final localDate = date.toLocal();

    final time = '${localDate.hour.toString().padLeft(2, '0')}:'
        '${localDate.minute.toString().padLeft(2, '0')}';

    if (localDate.year == now.year &&
        localDate.month == now.month &&
        localDate.day == now.day) {
      return 'Hari ini, $time';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];

    return '${localDate.day.toString().padLeft(2, '0')} '
        '${months[localDate.month - 1]} ${localDate.year} • $time';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF163B75),
        elevation: 0,
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          if (_unreadCount > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 18),
                child: Text(
                  '$_unreadCount belum dibaca',
                  style: const TextStyle(
                    color: Color(0xFF2C7DEB),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                _buildFilterBtn('Semua'),
                const SizedBox(width: 12),
                _buildFilterBtn('Belum Dibaca'),
              ],
            ),
          ),
          Expanded(
            child: _buildNotificationList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF2C7DEB),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.redAccent,
                size: 42,
              ),
              const SizedBox(height: 12),
              Text(_errorMessage!),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _loadNotifications,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final items = _filteredNotifications;

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                _selectedFilter == 'Belum Dibaca'
                    ? 'Tidak ada notifikasi belum dibaca'
                    : 'Belum ada notifikasi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Notifikasi akan muncul di sini ketika ada aktivitas yang tercatat.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      color: const Color(0xFF2C7DEB),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        itemBuilder: (context, index) {
          return _buildNotifItem(items[index]);
        },
      ),
    );
  }

  Widget _buildFilterBtn(String label) {
    final isSelected = _selectedFilter == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2C7DEB) : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected ? const Color(0xFF2C7DEB) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade600,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildNotifItem(Map<String, Object?> notification) {
    final title = notification['title']?.toString() ?? 'Notifikasi';
    final message = notification['message']?.toString() ?? '';
    final type = notification['type']?.toString() ?? 'info';

    final isUnread = (notification['is_read'] as num?)?.toInt() == 0;

    final icon = _getIcon(type);
    final iconColor = _getIconColor(type);

    return InkWell(
      onTap: () => _markAsRead(notification),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isUnread ? const Color(0xFFF0F6FF) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isUnread
                ? const Color(0xFF2C7DEB).withValues(alpha: 0.3)
                : Colors.grey.shade200,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 23,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF163B75),
                          ),
                        ),
                      ),
                      if (isUnread)
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2C7DEB),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    message,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    _formatDate(notification['created_at']),
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 11,
                    ),
                  ),
                  if (isUnread) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Ketuk untuk menandai sudah dibaca',
                      style: TextStyle(
                        color: Color(0xFF2C7DEB),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
