import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'local_database.dart';

class UserSession {
  final int? id;
  final String name;
  final String phone;
  final String role; // 'admin' | 'guru' | 'orang_tua'
  final String? identityNumber;
  final String? position;
  final String? avatarPath;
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
    this.avatarPath,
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
    String? avatarPath,
    bool clearAvatarPath = false,
  }) {
    return UserSession(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role,
      identityNumber: identityNumber ?? this.identityNumber,
      position: position ?? this.position,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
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

class AvatarUploadResult {
  final bool success;
  final String? errorMessage;
  final String? avatarPath;

  const AvatarUploadResult({
    required this.success,
    this.errorMessage,
    this.avatarPath,
  });
}

class SessionService {
  SessionService._();

  static final SessionService instance = SessionService._();

  static const String _lastPhoneKey = 'last_login_phone';
  static const String _persistentSessionKey = 'persistent_user_session';

  final ValueNotifier<UserSession?> sessionNotifier =
      ValueNotifier<UserSession?>(null);

  final ImagePicker _imagePicker = ImagePicker();

  UserSession? _currentUser;

  UserSession? get currentUser => _currentUser;

  void setSession(UserSession session) {
    _currentUser = session;
    sessionNotifier.value = session;
    if (session.phone.trim().isNotEmpty) {
      unawaited(saveLastLoginPhone(session.phone.trim()));
    }
    unawaited(_savePersistentSession(session));
  }

  Future<void> clearSession() async {
    _currentUser = null;
    sessionNotifier.value = null;
    await _deletePersistentSession();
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

  Future<void> _savePersistentSession(UserSession session) async {
    try {
      final db = await LocalDatabase.instance.database;
      await _ensureSettingsTable(db);
      final payload = jsonEncode({
        'id': session.id,
        'name': session.name,
        'phone': session.phone,
        'role': session.role,
        'identity_number': session.identityNumber,
        'position': session.position,
        'avatar_path': session.avatarPath,
        'class_id': session.classId,
        'student_id': session.studentId,
        'is_legacy': session.isLegacy,
      });
      await db.insert(
        'app_settings',
        {
          'key': _persistentSessionKey,
          'value': payload,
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

      final raw = (rows.first['value'] ?? '').toString();
      if (raw.isEmpty) return null;

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final id = (map['id'] as num?)?.toInt();
      final isLegacy = map['is_legacy'] == true;
      String? avatarPath = map['avatar_path']?.toString();

      if (!isLegacy && id != null) {
        final users = await db.query(
          'users',
          columns: [
            'id',
            'name',
            'phone',
            'role',
            'identity_number',
            'position',
            'avatar_path',
            'class_id',
            'student_id',
            'is_active',
          ],
          where: 'id = ? AND is_active = ?',
          whereArgs: [id, 1],
          limit: 1,
        );
        if (users.isEmpty) {
          await _deletePersistentSession();
          return null;
        }
        final user = users.first;
        avatarPath = user['avatar_path']?.toString() ?? avatarPath;
        final restored = UserSession(
          id: (user['id'] as num?)?.toInt(),
          name: (user['name'] ?? '').toString(),
          phone: (user['phone'] ?? '').toString(),
          role: (user['role'] ?? '').toString(),
          identityNumber: user['identity_number']?.toString(),
          position: user['position']?.toString(),
          avatarPath: avatarPath,
          classId: (user['class_id'] as num?)?.toInt(),
          studentId: (user['student_id'] as num?)?.toInt(),
          isLegacy: false,
        );
        _currentUser = restored;
        sessionNotifier.value = restored;
        return restored;
      }

      final restored = UserSession(
        id: id,
        name: (map['name'] ?? '').toString(),
        phone: (map['phone'] ?? '').toString(),
        role: (map['role'] ?? '').toString(),
        identityNumber: map['identity_number']?.toString(),
        position: map['position']?.toString(),
        avatarPath: avatarPath,
        classId: (map['class_id'] as num?)?.toInt(),
        studentId: (map['student_id'] as num?)?.toInt(),
        isLegacy: isLegacy,
      );
      _currentUser = restored;
      sessionNotifier.value = restored;
      return restored;
    } catch (_) {
      return null;
    }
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

  Future<AvatarUploadResult> pickAndSaveAvatar({
    ImageSource source = ImageSource.gallery,
  }) async {
    final user = _currentUser;
    if (user == null) {
      return const AvatarUploadResult(
        success: false,
        errorMessage: 'Sesi pengguna tidak ditemukan.',
      );
    }

    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 900,
    );
    if (picked == null) {
      return const AvatarUploadResult(
        success: false,
        errorMessage: 'Pemilihan foto dibatalkan.',
      );
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final avatarDir = Directory(p.join(docsDir.path, 'avatars'));
    if (!await avatarDir.exists()) {
      await avatarDir.create(recursive: true);
    }

    final targetPath = p.join(avatarDir.path, '${user.userKey}.jpg');
    final sourceFile = File(picked.path);
    final savedFile = await sourceFile.copy(targetPath);

    // Bersihkan cache Image.file lama bila path sama dipakai ulang
    await FileImage(savedFile).evict();

    if (!user.isLegacy && user.id != null) {
      final db = await LocalDatabase.instance.database;
      await db.update(
        'users',
        {'avatar_path': savedFile.path},
        where: 'id = ?',
        whereArgs: [user.id],
      );
    }

    final updated = user.copyWith(avatarPath: savedFile.path);
    _currentUser = updated;
    sessionNotifier.value = updated;
    await _savePersistentSession(updated);

    return AvatarUploadResult(
      success: true,
      avatarPath: savedFile.path,
    );
  }

  Future<void> removeAvatar() async {
    final user = _currentUser;
    if (user == null) return;

    final currentPath = user.avatarPath;
    if (currentPath != null && currentPath.isNotEmpty) {
      final file = File(currentPath);
      if (await file.exists()) {
        await FileImage(file).evict();
        try {
          await file.delete();
        } catch (_) {}
      }
    }

    if (!user.isLegacy && user.id != null) {
      final db = await LocalDatabase.instance.database;
      await db.update(
        'users',
        {'avatar_path': null},
        where: 'id = ?',
        whereArgs: [user.id],
      );
    }

    final updated = user.copyWith(clearAvatarPath: true);
    _currentUser = updated;
    sessionNotifier.value = updated;
    await _savePersistentSession(updated);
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

    final updated = user.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      identityNumber: identityNumber?.trim(),
      position: position?.trim(),
    );
    _currentUser = updated;
    sessionNotifier.value = updated;
    await saveLastLoginPhone(phone.trim());
    await _savePersistentSession(updated);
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
