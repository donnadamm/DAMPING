import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../data/dummy_data.dart';
import 'local_database.dart';
import 'session_service.dart';

class AuthResult {
  final bool success;
  final String? errorMessage;
  final String? role;
  final String? dashboardRoute;

  const AuthResult({
    required this.success,
    this.errorMessage,
    this.role,
    this.dashboardRoute,
  });
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  String hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  Future<List<Map<String, Object?>>> getRegisteredAccounts() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'users',
      columns: ['id', 'name', 'phone', 'role', 'position', 'avatar_path'],
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'id DESC',
    );
  }

  Future<AuthResult> login({
    required String phone,
    required String password,
  }) async {
    final trimmedPhone = phone.trim();

    if (trimmedPhone.isEmpty || password.isEmpty) {
      return const AuthResult(
        success: false,
        errorMessage: 'Nomor HP dan Password wajib diisi!',
      );
    }

    final db = await LocalDatabase.instance.database;

    final users = await db.query(
      'users',
      where: 'phone = ? AND is_active = ?',
      whereArgs: [trimmedPhone, 1],
      limit: 1,
    );

    if (users.isNotEmpty) {
      final user = users.first;
      final storedPassword = (user['password_hash'] ?? '').toString();
      final hashedInput = hashPassword(password);

      if (storedPassword == hashedInput || storedPassword == password) {
        final role = (user['role'] ?? '').toString();
        int? studentId = (user['student_id'] as num?)?.toInt();

        if (role == 'orang_tua' && studentId == null) {
          final students = await db.query(
            'students',
            columns: ['id'],
            orderBy: 'id ASC',
            limit: 1,
          );

          if (students.isNotEmpty) {
            studentId = (students.first['id'] as num?)?.toInt();

            if (studentId != null) {
              await db.update(
                'users',
                {'student_id': studentId},
                where: 'id = ?',
                whereArgs: [user['id']],
              );
            }
          }
        }

        SessionService.instance.setSession(
          UserSession(
            id: (user['id'] as num?)?.toInt(),
            name: (user['name'] ?? '').toString(),
            phone: (user['phone'] ?? '').toString(),
            role: role,
            identityNumber: user['identity_number']?.toString(),
            position: user['position']?.toString(),
            avatarPath: user['avatar_path']?.toString(),
            classId: (user['class_id'] as num?)?.toInt(),
            studentId: studentId,
            isLegacy: false,
          ),
        );

        await SessionService.instance.saveLastLoginPhone(trimmedPhone);

        return AuthResult(
          success: true,
          role: role,
          dashboardRoute: _routeForRole(role),
        );
      }

      return const AuthResult(
        success: false,
        errorMessage: 'Nomor HP atau Password salah!',
      );
    }

    final legacyAccounts = [
      ...DummyData.admin,
      ...DummyData.guru,
      ...DummyData.orangTua,
    ];

    for (final account in legacyAccounts) {
      if (account['hp'] == trimmedPhone && account['password'] == password) {
        final rawRole = (account['role'] ?? '').toString();

        final normalizedRole = rawRole == 'Admin'
            ? 'admin'
            : rawRole.startsWith('Guru')
                ? 'guru'
                : 'orang_tua';

        int? legacyStudentId;

        if (normalizedRole == 'orang_tua') {
          final students = await db.query(
            'students',
            columns: ['id'],
            orderBy: 'id ASC',
            limit: 1,
          );

          if (students.isNotEmpty) {
            legacyStudentId = (students.first['id'] as num?)?.toInt();
          }
        }

        final legacyAvatarPath =
            (account['avatar_path'] ?? account['avatarPath'])?.toString();

        SessionService.instance.setSession(
          UserSession(
            name: (account['nama'] ?? '').toString(),
            phone: trimmedPhone,
            role: normalizedRole,
            position: rawRole.startsWith('Guru') ? rawRole : null,
            avatarPath: legacyAvatarPath,
            studentId: legacyStudentId,
            isLegacy: true,
          ),
        );

        await SessionService.instance.saveLastLoginPhone(trimmedPhone);

        return AuthResult(
          success: true,
          role: normalizedRole,
          dashboardRoute: _routeForRole(normalizedRole),
        );
      }
    }

    return const AuthResult(
      success: false,
      errorMessage: 'Nomor HP atau Password salah / belum terdaftar!',
    );
  }

  String _routeForRole(String role) {
    switch (role) {
      case 'admin':
        return '/dashboard_admin';
      case 'guru':
        return '/dashboard_guru';
      case 'orang_tua':
        return '/dashboard_parent';
      default:
        return '/login';
    }
  }

  Future<bool> isPhoneRegistered(String phone) async {
    final clean = phone.trim();
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'users',
      columns: ['id'],
      where: 'phone = ?',
      whereArgs: [clean],
      limit: 1,
    );

    if (rows.isNotEmpty) return true;

    final legacyAccounts = [
      ...DummyData.admin,
      ...DummyData.guru,
      ...DummyData.orangTua,
    ];

    return legacyAccounts.any((acc) => acc['hp'] == clean);
  }

  Future<String?> resetPasswordByPhone({
    required String phone,
    required String newPassword,
  }) async {
    final clean = phone.trim();
    final db = await LocalDatabase.instance.database;

    final updated = await db.update(
      'users',
      {'password_hash': hashPassword(newPassword)},
      where: 'phone = ?',
      whereArgs: [clean],
    );

    if (updated == 0) {
      return 'Password berhasil disimulasikan untuk akun demo. '
          'Untuk akun tersimpan di database, silakan daftar ulang atau login menggunakan akun SQLite.';
    }

    return null;
  }

  Future<List<Map<String, Object?>>> getClasses() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'classes',
      orderBy: 'name ASC',
    );
  }

  Future<List<Map<String, Object?>>> getStudentsWithClass({
    int? classId,
  }) async {
    final db = await LocalDatabase.instance.database;

    if (classId != null) {
      return db.rawQuery('''
        SELECT s.id, s.nis, s.name, s.class_id, c.name AS class_name
        FROM students s
        LEFT JOIN classes c ON c.id = s.class_id
        WHERE s.class_id = ?
        ORDER BY s.name ASC
      ''', [classId]);
    }

    return db.rawQuery('''
      SELECT s.id, s.nis, s.name, s.class_id, c.name AS class_name
      FROM students s
      LEFT JOIN classes c ON c.id = s.class_id
      ORDER BY s.name ASC
    ''');
  }

  Future<Map<String, Object?>?> findStudentByNis(String nis) async {
    final db = await LocalDatabase.instance.database;

    final results = await db.rawQuery('''
      SELECT s.id, s.nis, s.name, s.class_id, c.name AS class_name
      FROM students s
      LEFT JOIN classes c ON c.id = s.class_id
      WHERE s.nis = ?
      LIMIT 1
    ''', [nis.trim()]);

    return results.isEmpty ? null : results.first;
  }

  Future<String?> registerGuru({
    required String name,
    required String nipOrNuptk,
    required String position,
    int? classId,
    required String phone,
    required String password,
  }) async {
    final cleanPhone = phone.trim();
    final db = await LocalDatabase.instance.database;

    final existing = await db.query(
      'users',
      columns: ['id'],
      where: 'phone = ?',
      whereArgs: [cleanPhone],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return 'Nomor HP sudah terdaftar.';
    }

    await db.insert('users', {
      'name': name.trim(),
      'phone': cleanPhone,
      'password_hash': hashPassword(password),
      'role': 'guru',
      'identity_number': nipOrNuptk.trim(),
      'position': position.trim(),
      'class_id': classId,
      'is_active': 1,
      'created_at': DateTime.now().toIso8601String(),
    });

    await SessionService.instance.saveLastLoginPhone(cleanPhone);

    return null;
  }

  Future<String?> registerParent({
    required String name,
    required String relation,
    required String phone,
    required String password,
    required int studentId,
  }) async {
    final cleanPhone = phone.trim();
    final db = await LocalDatabase.instance.database;

    final existing = await db.query(
      'users',
      columns: ['id'],
      where: 'phone = ?',
      whereArgs: [cleanPhone],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return 'Nomor HP sudah terdaftar.';
    }

    await db.insert('users', {
      'name': '${name.trim()} (${relation.trim()})',
      'phone': cleanPhone,
      'password_hash': hashPassword(password),
      'role': 'orang_tua',
      'student_id': studentId,
      'is_active': 1,
      'created_at': DateTime.now().toIso8601String(),
    });

    await SessionService.instance.saveLastLoginPhone(cleanPhone);

    return null;
  }
}
