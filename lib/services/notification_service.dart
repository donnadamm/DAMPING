import 'dart:async';
import 'local_database.dart';
import 'session_service.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  /// Kirim notifikasi ke satu user tertentu (misal ke guru pelapor atau orang tua)
  Future<void> sendToUser({
    required int userId,
    int? violationId,
    required String title,
    required String message,
    String type = 'info', // 'info' | 'verifikasi' | 'sp' | 'orang_tua'
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.insert('notifications', <String, Object?>{
      'user_id': userId,
      'violation_id': violationId,
      'title': title,
      'message': message,
      'type': type,
      'is_read': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Kirim notifikasi ke semua guru aktif
  Future<void> sendToAllTeachers({
    int? violationId,
    required String title,
    required String message,
    String type = 'info',
  }) async {
    final db = await LocalDatabase.instance.database;
    final teachers = await db.query(
      'users',
      columns: ['id'],
      where: 'role = ? AND is_active = 1',
      whereArgs: ['guru'],
    );

    final now = DateTime.now().toIso8601String();
    final batch = db.batch();
    for (final t in teachers) {
      final id = (t['id'] as num?)?.toInt();
      if (id == null) continue;
      batch.insert('notifications', <String, Object?>{
        'user_id': id,
        'violation_id': violationId,
        'title': title,
        'message': message,
        'type': type,
        'is_read': 0,
        'created_at': now,
      });
    }
    await batch.commit(noResult: true);
  }

  /// Ambil ID guru yang sedang login (pakai currentUser sesuai SessionService kamu)
  Future<int?> resolveCurrentTeacherId() async {
    final sessionId = SessionService.instance.currentUser?.id;
    if (sessionId != null) return sessionId;

    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'users',
      columns: ['id'],
      where: 'role = ?',
      whereArgs: ['guru'],
      orderBy: 'id ASC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return (rows.first['id'] as num?)?.toInt();
  }

  Future<List<Map<String, dynamic>>> getTeacherNotifications() async {
    final teacherId = await resolveCurrentTeacherId();
    if (teacherId == null) return [];

    final db = await LocalDatabase.instance.database;

    return await db.query(
      'notifications',
      where: 'user_id = ?',
      whereArgs: [teacherId],
      orderBy: 'created_at DESC',
    );
  }

  /// Hitung jumlah notifikasi belum dibaca (untuk badge lonceng)
  Future<int> getUnreadCountForCurrentTeacher() async {
    final teacherId = await resolveCurrentTeacherId();
    if (teacherId == null) return 0;

    final db = await LocalDatabase.instance.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM notifications WHERE user_id = ? AND is_read = 0',
      [teacherId],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  /// Tandai satu notifikasi sudah dibaca
  Future<void> markAsRead(int notificationId) async {
    await LocalDatabase.instance.updateById(
      'notifications',
      notificationId,
      <String, Object?>{'is_read': 1},
    );
  }

  /// Tandai semua notifikasi guru sudah dibaca
  Future<void> markAllAsReadForCurrentTeacher() async {
    final teacherId = await resolveCurrentTeacherId();
    if (teacherId == null) return;

    final db = await LocalDatabase.instance.database;
    await db.update(
      'notifications',
      <String, Object?>{'is_read': 1},
      where: 'user_id = ? AND is_read = 0',
      whereArgs: [teacherId],
    );
  }


  /// Mengambil notifikasi khusus pengguna yang sedang login.
  Future<List<Map<String, Object?>>> getCurrentUserNotifications() async {
    final userId = SessionService.instance.currentUser?.id;
    if (userId == null) return [];

    final db = await LocalDatabase.instance.database;

    return db.query(
      'notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  /// Menghitung notifikasi yang belum dibaca oleh pengguna saat ini.
  Future<int> getCurrentUserUnreadCount() async {
    final userId = SessionService.instance.currentUser?.id;
    if (userId == null) return 0;

    final db = await LocalDatabase.instance.database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM notifications '
      'WHERE user_id = ? AND is_read = 0',
      [userId],
    );

    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  /// Menandai notifikasi milik pengguna saat ini sebagai sudah dibaca.
  Future<void> markCurrentUserNotificationAsRead(
    int notificationId,
  ) async {
    final userId = SessionService.instance.currentUser?.id;
    if (userId == null) return;

    final db = await LocalDatabase.instance.database;

    await db.update(
      'notifications',
      {'is_read': 1},
      where: 'id = ? AND user_id = ? AND is_read = 0',
      whereArgs: [notificationId, userId],
    );
  }

  Future<void> sendToParentsOfStudent({
    required int studentId,
    int? violationId,
    required String title,
    required String message,
    String type = 'pelanggaran', // 'pelanggaran' | 'sp' | 'info'
  }) async {
    final db = await LocalDatabase.instance.database;
    final parents = await db.query(
      'users',
      columns: ['id'],
      where: 'role = ? AND student_id = ? AND is_active = 1',
      whereArgs: ['orang_tua', studentId],
    );

    if (parents.isEmpty) return;

    final now = DateTime.now().toIso8601String();
    final batch = db.batch();
    for (final parent in parents) {
      final parentId = (parent['id'] as num?)?.toInt();
      if (parentId == null) continue;
      batch.insert('notifications', <String, Object?>{
        'user_id': parentId,
        'violation_id': violationId,
        'title': title,
        'message': message,
        'type': type,
        'is_read': 0,
        'created_at': now,
      });
    }
    await batch.commit(noResult: true);
  }
}
