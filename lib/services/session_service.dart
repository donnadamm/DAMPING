import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'local_database.dart';

class UserSession {
  final int? id;
  final String name;
  final String phone;
  final String role; // 'admin' | 'guru' | 'orang_tua'
  final String? identityNumber;
  final String? position;
  final int? classId;
  final int? studentId;
  final bool isLegacy;

  const UserSession({
    this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.identityNumber,
    this.position,
    this.classId,
    this.studentId,
    this.isLegacy = false,
  });

  String get roleLabel {
    switch (role) {
      case 'admin':
        return 'Administrator Sekolah';
      case 'guru':
        return position?.isNotEmpty == true ? position! : 'Guru / Staf';
      case 'orang_tua':
        return 'Orang Tua / Wali';
      default:
        return role;
    }
  }

  String get userKey => id != null ? 'db_$id' : 'legacy_${role}_$phone';

  UserSession copyWith({
    String? name,
    String? phone,
    String? identityNumber,
    String? position,
  }) {
    return UserSession(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role,
      identityNumber: identityNumber ?? this.identityNumber,
      position: position ?? this.position,
      classId: classId,
      studentId: studentId,
      isLegacy: isLegacy,
    );
  }
}

class NotificationPreferences {
  final bool newViolationAlert;
  final bool spStatusAlert;
  final bool dailyReminder;

  const NotificationPreferences({
    this.newViolationAlert = true,
    this.spStatusAlert = true,
    this.dailyReminder = false,
  });
}

class SessionService {
  SessionService._();

  static final SessionService instance = SessionService._();

  static const String _lastPhoneKey = 'last_login_phone';

  static const String _persistentSessionKey = 'persistent_user_session';

  UserSession? _currentUser;

  UserSession? get currentUser => _currentUser;

  void setSession(UserSession session) {
    _currentUser = session;

    if (session.phone.trim().isNotEmpty) {
      unawaited(saveLastLoginPhone(session.phone.trim()));
    }

    unawaited(_savePersistentSession(session));
  }

  Future<void> clearSession() async {
    _currentUser = null;
    await _deletePersistentSession();
  }

  Future<void> _savePersistentSession(UserSession session) async {
    try {
      final db = await LocalDatabase.instance.database;
      await _ensureSettingsTable(db);

      final data = session.isLegacy
          ? {
              'isLegacy': true,
              'name': session.name,
              'phone': session.phone,
              'role': session.role,
              'identityNumber': session.identityNumber,
              'position': session.position,
              'classId': session.classId,
              'studentId': session.studentId,
            }
          : {
              'isLegacy': false,
              'id': session.id,
            };

      await db.insert(
        'app_settings',
        {
          'key': _persistentSessionKey,
          'value': jsonEncode(data),
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {}
  }

  Future<void> _deletePersistentSession() async {
    try {
      final db = await LocalDatabase.instance.database;
      await _ensureSettingsTable(db);

      await db.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: [_persistentSessionKey],
      );
    } catch (_) {}
  }

  Future<UserSession?> restoreSession() async {
    try {
      final db = await LocalDatabase.instance.database;
      await _ensureSettingsTable(db);

      final rows = await db.query(
        'app_settings',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [_persistentSessionKey],
        limit: 1,
      );

      if (rows.isEmpty) return null;

      final rawData = jsonDecode(
        (rows.first['value'] ?? '').toString(),
      );

      if (rawData is! Map<String, dynamic>) {
        await _deletePersistentSession();
        return null;
      }

      if (rawData['isLegacy'] == true) {
        final user = UserSession(
          name: (rawData['name'] ?? '').toString(),
          phone: (rawData['phone'] ?? '').toString(),
          role: (rawData['role'] ?? '').toString(),
          identityNumber: rawData['identityNumber']?.toString(),
          position: rawData['position']?.toString(),
          classId: (rawData['classId'] as num?)?.toInt(),
          studentId: (rawData['studentId'] as num?)?.toInt(),
          isLegacy: true,
        );

        _currentUser = user;
        return user;
      }

      final userId = (rawData['id'] as num?)?.toInt();

      if (userId == null) {
        await _deletePersistentSession();
        return null;
      }

      final users = await db.query(
        'users',
        where: 'id = ? AND is_active = ?',
        whereArgs: [userId, 1],
        limit: 1,
      );

      if (users.isEmpty) {
        await _deletePersistentSession();
        return null;
      }

      final row = users.first;

      final user = UserSession(
        id: (row['id'] as num?)?.toInt(),
        name: (row['name'] ?? '').toString(),
        phone: (row['phone'] ?? '').toString(),
        role: (row['role'] ?? '').toString(),
        identityNumber: row['identity_number']?.toString(),
        position: row['position']?.toString(),
        classId: (row['class_id'] as num?)?.toInt(),
        studentId: (row['student_id'] as num?)?.toInt(),
        isLegacy: false,
      );

      _currentUser = user;
      return user;
    } catch (_) {
      await _deletePersistentSession();
      _currentUser = null;
      return null;
    }
  }

  Future<void> _ensureSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> saveLastLoginPhone(String phone) async {
    final clean = phone.trim();
    if (clean.isEmpty) return;
    try {
      final db = await LocalDatabase.instance.database;
      await _ensureSettingsTable(db);
      await db.insert(
        'app_settings',
        {
          'key': _lastPhoneKey,
          'value': clean,
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {}
  }

  Future<String?> getLastLoginPhone() async {
    try {
      final db = await LocalDatabase.instance.database;
      await _ensureSettingsTable(db);
      final rows = await db.query(
        'app_settings',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [_lastPhoneKey],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      final value = (rows.first['value'] ?? '').toString().trim();
      return value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  String hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  Future<String?> updateProfile({
    required String name,
    required String phone,
    String? identityNumber,
    String? position,
  }) async {
    final user = _currentUser;
    if (user == null) return 'Sesi pengguna tidak ditemukan.';

    if (name.trim().isEmpty || phone.trim().isEmpty) {
      return 'Nama lengkap dan nomor HP wajib diisi.';
    }

    if (!user.isLegacy && user.id != null) {
      final db = await LocalDatabase.instance.database;

      final duplicate = await db.query(
        'users',
        columns: ['id'],
        where: 'phone = ? AND id != ?',
        whereArgs: [phone.trim(), user.id],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        return 'Nomor HP sudah digunakan oleh akun lain.';
      }

      await db.update(
        'users',
        {
          'name': name.trim(),
          'phone': phone.trim(),
          'identity_number': identityNumber?.trim().isEmpty == true
              ? null
              : identityNumber?.trim(),
          'position':
              position?.trim().isEmpty == true ? null : position?.trim(),
        },
        where: 'id = ?',
        whereArgs: [user.id],
      );
    }

    _currentUser = user.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      identityNumber: identityNumber?.trim(),
      position: position?.trim(),
    );

    await saveLastLoginPhone(phone.trim());
    await _savePersistentSession(_currentUser!);
    return null;
  }

  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final user = _currentUser;
    if (user == null) return 'Sesi pengguna tidak ditemukan.';

    if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      return 'Semua kolom password wajib diisi.';
    }
    if (newPassword.length < 6) {
      return 'Password baru minimal 6 karakter.';
    }
    if (newPassword != confirmPassword) {
      return 'Konfirmasi password baru tidak cocok.';
    }

    if (user.isLegacy || user.id == null) {
      return 'Akun demo bawaan tidak disimpan di database lokal. '
          'Daftarkan akun melalui menu Daftar untuk mengubah password permanen.';
    }

    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'users',
      columns: ['password_hash'],
      where: 'id = ?',
      whereArgs: [user.id],
      limit: 1,
    );
    if (rows.isEmpty) return 'Akun tidak ditemukan di database.';

    final stored = (rows.first['password_hash'] ?? '').toString();
    final oldHash = hashPassword(oldPassword);
    if (stored != oldHash && stored != oldPassword) {
      return 'Password lama tidak sesuai.';
    }

    await db.update(
      'users',
      {'password_hash': hashPassword(newPassword)},
      where: 'id = ?',
      whereArgs: [user.id],
    );
    return null;
  }

  Future<NotificationPreferences> getNotificationPreferences() async {
    final user = _currentUser;
    if (user == null) return const NotificationPreferences();

    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'notification_preferences',
      where: 'user_key = ?',
      whereArgs: [user.userKey],
      limit: 1,
    );
    if (rows.isEmpty) return const NotificationPreferences();

    final row = rows.first;
    return NotificationPreferences(
      newViolationAlert:
          ((row['new_violation_alert'] as num?)?.toInt() ?? 1) == 1,
      spStatusAlert: ((row['sp_status_alert'] as num?)?.toInt() ?? 1) == 1,
      dailyReminder: ((row['daily_reminder'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  Future<void> saveNotificationPreferences(
      NotificationPreferences prefs) async {
    final user = _currentUser;
    if (user == null) return;

    final db = await LocalDatabase.instance.database;
    await db.insert(
      'notification_preferences',
      {
        'user_key': user.userKey,
        'new_violation_alert': prefs.newViolationAlert ? 1 : 0,
        'sp_status_alert': prefs.spStatusAlert ? 1 : 0,
        'daily_reminder': prefs.dailyReminder ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
