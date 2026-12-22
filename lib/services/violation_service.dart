import 'dart:async';
import 'package:intl/intl.dart';
import '../models/violation.dart';
import 'local_database.dart';
import 'notification_service.dart';

class RekapSummary {
  final int totalKasus;
  final int totalNormal;
  final int totalSp1;
  final int totalSp2;
  final int totalSp3;
  final List<Map<String, Object?>> topTypes;
  final List<Map<String, Object?>> topClasses;
  final List<Violation> violations;

  const RekapSummary({
    required this.totalKasus,
    required this.totalNormal,
    required this.totalSp1,
    required this.totalSp2,
    required this.totalSp3,
    required this.topTypes,
    required this.topClasses,
    required this.violations,
  });

  int get totalSiswaSp => totalSp1 + totalSp2 + totalSp3;
}

class ViolationService {
  ViolationService._();

  static final ViolationService instance = ViolationService._();

  // ---- Pelanggaran ----

  Future<List<Map<String, Object?>>> getAllViolationsRaw() async {
    final db = await LocalDatabase.instance.database;
    return db.rawQuery('''
      SELECT
        v.id,
        v.student_id,
        v.violation_name,
        v.points,
        v.sp_status,
        v.status,
        v.description,
        v.occurred_at,
        v.kategori_pelanggaran,
        v.tindak_lanjut_guru,
        v.is_read_by_parent,
        v.read_at,
        v.status_verifikasi_sp,
        s.name AS nama_siswa,
        s.nis,
        c.name AS nama_kelas
      FROM violations v
      INNER JOIN students s ON s.id = v.student_id
      LEFT JOIN classes c ON c.id = s.class_id
      ORDER BY v.occurred_at DESC, v.id DESC
    ''');
  }

  Future<List<Map<String, Object?>>> getStudentHistory(int studentId) async {
    final db = await LocalDatabase.instance.database;
    return db.query(
      'violations',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'occurred_at DESC, id DESC',
    );
  }

  Future<int> getStudentTotalPoints(int studentId) async {
    final db = await LocalDatabase.instance.database;
    final res = await db.rawQuery(
      'SELECT COALESCE(SUM(points), 0) AS total FROM violations WHERE student_id = ?',
      [studentId],
    );
    return (res.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<String> determineSpStatus(int totalPoints) async {
    final rules = await getSpRules();
    for (final rule in rules) {
      final minPts = (rule['min_points'] as num?)?.toInt() ?? 0;
      final maxPts = (rule['max_points'] as num?)?.toInt();
      if (totalPoints >= minPts && (maxPts == null || totalPoints <= maxPts)) {
        return (rule['name'] ?? 'Normal').toString();
      }
    }
    return 'Normal';
  }

  Future<void> addViolation({
    required int studentId,
    required int? teacherId,
    required int violationTypeId,
    required String violationName,
    required int points,
    required String kategoriPelanggaran,
    required String tindakLanjutGuru,
    String? directSp,
    String? description,
    required DateTime occurredAt,
  }) async {
    final db = await LocalDatabase.instance.database;
    final prevPoints = await getStudentTotalPoints(studentId);
    final newTotal = prevPoints + points;

    final spStatus = (directSp != null && directSp.isNotEmpty)
        ? directSp
        : await determineSpStatus(newTotal);

    final statusVerifikasiSp =
        spStatus == 'Normal' ? 'Normal' : 'Menunggu Verifikasi';

    final violationId = await db.insert('violations', {
      'student_id': studentId,
      'teacher_id': teacherId,
      'violation_type_id': violationTypeId,
      'violation_name': violationName,
      'points': points,
      'direct_sp': directSp,
      'description': (description == null || description.trim().isEmpty)
          ? null
          : description.trim(),
      'status': spStatus == 'Normal' ? 'Tercatat' : 'Menunggu Verifikasi Admin',
      'sp_status': spStatus,
      'kategori_pelanggaran': kategoriPelanggaran,
      'tindak_lanjut_guru': tindakLanjutGuru,
      'is_read_by_parent': 0,
      'read_at': null,
      'status_verifikasi_sp': statusVerifikasiSp,
      'parent_alert_sent': 0,
      'sp_document_issued': 0,
      'occurred_at': DateFormat('yyyy-MM-dd').format(occurredAt),
      'created_at': DateTime.now().toIso8601String(),
    });

    // Ambil nama siswa untuk pesan notifikasi
    final studentRows = await db.query(
      'students',
      columns: ['name'],
      where: 'id = ?',
      whereArgs: [studentId],
      limit: 1,
    );
    final studentName = studentRows.isNotEmpty
        ? (studentRows.first['name'] ?? 'Siswa').toString()
        : 'Siswa';

    final notifTitle = spStatus == 'Normal'
        ? 'Pelanggaran Baru Tercatat'
        : 'Pelanggaran Baru ($spStatus)';
    final notifMessage =
        '$studentName tercatat melakukan "$violationName" (+$points poin).';
    final notifType = spStatus == 'Normal' ? 'info' : 'sp';

    if (teacherId != null) {
      await NotificationService.instance.sendToUser(
        userId: teacherId,
        violationId: violationId,
        title: notifTitle,
        message: notifMessage,
        type: notifType,
      );
    } else {
      await NotificationService.instance.sendToAllTeachers(
        violationId: violationId,
        title: notifTitle,
        message: notifMessage,
        type: notifType,
      );
    }

    // Kirim notifikasi langsung ke Orang Tua siswa yang bersangkutan
    await NotificationService.instance.sendToParentsOfStudent(
      studentId: studentId,
      violationId: violationId,
      title: spStatus == 'Normal'
          ? 'Pelanggaran Baru'
          : 'Status Berubah ($spStatus)',
      message: '$studentName - $violationName (+$points poin).',
      type: spStatus == 'Normal' ? 'pelanggaran' : 'sp',
    );
  }

  Future<void> updateSpVerification({
    required int violationId,
    required String statusVerifikasiSp,
    String? note,
    int? verifiedBy,
  }) async {
    final db = await LocalDatabase.instance.database;
    await db.update(
      'violations',
      {
        'status_verifikasi_sp': statusVerifikasiSp,
        'status': statusVerifikasiSp == 'Disetujui Admin'
            ? 'Terverifikasi Admin'
            : statusVerifikasiSp == 'Ditolak'
                ? 'Ditolak Admin'
                : 'Menunggu Verifikasi Admin',
        'verified_by': verifiedBy,
        'verification_note': note,
      },
      where: 'id = ?',
      whereArgs: [violationId],
    );

    // Kirim notifikasi ke guru pelapor & orang tua dari hasil verifikasi Admin
    final detailRows = await db.rawQuery('''
      SELECT v.teacher_id, v.student_id, v.violation_name, s.name AS student_name
      FROM violations v
      INNER JOIN students s ON s.id = v.student_id
      WHERE v.id = ?
      LIMIT 1
    ''', [violationId]);

    if (detailRows.isNotEmpty) {
      final row = detailRows.first;
      final teacherId = (row['teacher_id'] as num?)?.toInt();
      final studentId = (row['student_id'] as num?)?.toInt();
      final violationName = (row['violation_name'] ?? 'Pelanggaran').toString();
      final studentName = (row['student_name'] ?? 'Siswa').toString();

      if (teacherId != null) {
        await NotificationService.instance.sendToUser(
          userId: teacherId,
          violationId: violationId,
          title: statusVerifikasiSp == 'Disetujui Admin'
              ? 'SP Disetujui Admin'
              : statusVerifikasiSp == 'Ditolak'
                  ? 'SP Ditolak Admin'
                  : 'Status Verifikasi SP Diperbarui',
          message:
              'Laporan "$violationName" untuk $studentName telah diubah menjadi "$statusVerifikasiSp".',
          type: 'sp',
        );
      }

      if (studentId != null) {
        await NotificationService.instance.sendToParentsOfStudent(
          studentId: studentId,
          violationId: violationId,
          title: 'Status SP Diperbarui',
          message:
              'Status laporan "$violationName" untuk $studentName kini: $statusVerifikasiSp.',
          type: 'sp',
        );
      }
    }
  }

  Future<void> deleteViolation(int violationId) async {
    final db = await LocalDatabase.instance.database;

    await db.transaction((txn) async {
      // Hapus notifikasi terkait pelanggaran yang dibatalkan
      await txn.delete(
        'notifications',
        where: 'violation_id = ?',
        whereArgs: [violationId],
      );

      // Hapus data pelanggaran utama
      await txn.delete(
        'violations',
        where: 'id = ?',
        whereArgs: [violationId],
      );
    });
  }

  Future<String> markParentAlertRead(int violationId) async {
    final nowIso = DateTime.now().toIso8601String();
    final db = await LocalDatabase.instance.database;

    await db.update(
      'violations',
      <String, Object?>{
        'is_read_by_parent': 1,
        'read_at': nowIso,
      },
      where: 'id = ?',
      whereArgs: [violationId],
    );

    // Kirim notifikasi ke guru pelapor saat Orang Tua membaca laporan
    final detailRows = await db.rawQuery('''
      SELECT v.teacher_id, v.violation_name, s.name AS student_name
      FROM violations v
      INNER JOIN students s ON s.id = v.student_id
      WHERE v.id = ?
      LIMIT 1
    ''', [violationId]);

    if (detailRows.isNotEmpty) {
      final row = detailRows.first;
      final teacherId = (row['teacher_id'] as num?)?.toInt();
      final violationName = (row['violation_name'] ?? 'Pelanggaran').toString();
      final studentName = (row['student_name'] ?? 'Siswa').toString();

      if (teacherId != null) {
        await NotificationService.instance.sendToUser(
          userId: teacherId,
          violationId: violationId,
          title: 'Laporan Dibaca Orang Tua',
          message:
              'Orang tua dari $studentName telah membaca laporan "$violationName".',
          type: 'orang_tua',
        );
      }

      // Kirim juga salinan notifikasi ke semua Admin yang aktif
      final admins = await db.query(
        'users',
        columns: ['id'],
        where: 'role = ? AND is_active = 1',
        whereArgs: ['admin'],
      );
      for (final admin in admins) {
        final adminId = (admin['id'] as num?)?.toInt();
        if (adminId == null || adminId == teacherId) continue;
        await NotificationService.instance.sendToUser(
          userId: adminId,
          violationId: violationId,
          title: 'Laporan Dibaca Orang Tua',
          message:
              'Orang tua dari $studentName telah membaca laporan "$violationName".',
          type: 'orang_tua',
        );
      }
    }

    return nowIso;
  }

  // ---- Rekap Statistik Dinamis ----

  Future<RekapSummary> getRekapByPeriod(
    String period, {
    String? className,
    String? category,
  }) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now();

    DateTime startDate;
    switch (period) {
      case 'Minggu Ini':
        startDate = now.subtract(Duration(days: now.weekday - 1));
        break;
      case 'Bulan Ini':
        startDate = DateTime(now.year, now.month, 1);
        break;
      case 'Semester 1':
        startDate = DateTime(now.year, 7, 1);
        if (now.month < 7) startDate = DateTime(now.year - 1, 7, 1);
        break;
      default:
        startDate = DateTime(2026, 1, 1);
        break;
    }
    final startStr = DateFormat('yyyy-MM-dd').format(startDate);

    final whereParts = <String>['v.occurred_at >= ?'];
    final args = <Object?>[startStr];

    if (className != null && className != 'Semua Kelas') {
      whereParts.add('c.name = ?');
      args.add(className);
    }
    if (category != null && category != 'Semua Jenis') {
      whereParts.add('v.kategori_pelanggaran = ?');
      args.add(category);
    }

    final rows = await db.rawQuery('''
      SELECT
        v.*,
        s.name AS nama_siswa,
        s.nis,
        c.name AS nama_kelas,
        u.name AS wali_kelas
      FROM violations v
      INNER JOIN students s ON s.id = v.student_id
      LEFT JOIN classes c ON c.id = s.class_id
      LEFT JOIN users u ON u.id = c.homeroom_teacher_id
      WHERE ${whereParts.join(' AND ')}
      ORDER BY v.occurred_at DESC, v.id DESC
    ''', args);

    int totalNormal = 0;
    int totalSp1 = 0;
    int totalSp2 = 0;
    int totalSp3 = 0;

    final typeCounts = <String, int>{};
    final classCounts = <String, int>{};
    final classWali = <String, String>{};
    final violations = <Violation>[];

    for (final row in rows) {
      final sp = (row['sp_status'] ?? 'Normal').toString();
      if (sp.contains('SP 1') || sp.contains('SP-1')) {
        totalSp1++;
      } else if (sp.contains('SP 2') || sp.contains('SP-2')) {
        totalSp2++;
      } else if (sp.contains('SP 3') || sp.contains('SP-3')) {
        totalSp3++;
      } else {
        totalNormal++;
      }

      final typeName = (row['violation_name'] ?? 'Lainnya').toString();
      typeCounts[typeName] = (typeCounts[typeName] ?? 0) + 1;

      final cls = (row['nama_kelas'] ?? 'Tanpa Kelas').toString();
      classCounts[cls] = (classCounts[cls] ?? 0) + 1;
      classWali[cls] = (row['wali_kelas'] ?? 'Belum ditentukan').toString();

      violations.add(Violation.fromMap(row));
    }

    final topTypes = typeCounts.entries
        .map((e) => <String, Object?>{'name': e.key, 'count': e.value})
        .toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    final topClasses = classCounts.entries
        .map((e) => <String, Object?>{
              'name': e.key,
              'count': e.value,
              'wali': classWali[e.key] ?? '-',
            })
        .toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    return RekapSummary(
      totalKasus: rows.length,
      totalNormal: totalNormal,
      totalSp1: totalSp1,
      totalSp2: totalSp2,
      totalSp3: totalSp3,
      topTypes: topTypes,
      topClasses: topClasses,
      violations: violations,
    );
  }

  // ---- CRUD Jenis Pelanggaran ----

  Future<List<Map<String, Object?>>> getViolationTypes({
    bool onlyActive = false,
  }) async {
    final db = await LocalDatabase.instance.database;
    return db.query(
      'violation_types',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'category ASC, name ASC',
    );
  }

  Future<int> saveViolationType({
    int? id,
    required String name,
    required String category,
    required int points,
    String? directSp,
    String? description,
  }) async {
    final values = <String, Object?>{
      'name': name.trim(),
      'category': category,
      'points': points,
      'direct_sp': directSp,
      'description': (description == null || description.trim().isEmpty)
          ? null
          : description.trim(),
    };
    if (id == null) {
      values['is_active'] = 1;
      return LocalDatabase.instance.insert('violation_types', values);
    }
    return LocalDatabase.instance.updateById('violation_types', id, values);
  }

  Future<int> toggleViolationTypeStatus(int id, bool newActive) async {
    return LocalDatabase.instance.updateById(
      'violation_types',
      id,
      {'is_active': newActive ? 1 : 0},
    );
  }

  Future<int> deleteViolationType(int id) async {
    return LocalDatabase.instance.deleteById('violation_types', id);
  }

  // ---- CRUD Rentang Skor & Status SP ----

  Future<List<Map<String, Object?>>> getSpRules() async {
    final db = await LocalDatabase.instance.database;
    return db.query('sp_rules', orderBy: 'min_points ASC');
  }

  Future<String?> updateSpRules(List<Map<String, Object?>> rules) async {
    final sorted = [...rules]..sort(
        (a, b) => ((a['min_points'] as num).toInt())
            .compareTo((b['min_points'] as num).toInt()),
      );

    for (var i = 0; i < sorted.length; i++) {
      final minPts = (sorted[i]['min_points'] as num).toInt();
      final maxPts = (sorted[i]['max_points'] as num?)?.toInt();

      if (minPts < 0) return 'Batas minimal tidak boleh negatif.';
      if (maxPts != null && maxPts < minPts) {
        return 'Batas maksimal pada ${sorted[i]['name']} harus ≥ batas minimal.';
      }
      if (i > 0) {
        final prevMax = (sorted[i - 1]['max_points'] as num?)?.toInt();
        if (prevMax == null) {
          return 'Status ${sorted[i - 1]['name']} tanpa batas atas harus berada di urutan terakhir.';
        }
        if (minPts <= prevMax) {
          return 'Rentang poin ${sorted[i - 1]['name']} dan ${sorted[i]['name']} tumpang tindih.';
        }
      }
    }

    final db = await LocalDatabase.instance.database;
    await db.transaction((txn) async {
      for (final rule in sorted) {
        await txn.update(
          'sp_rules',
          {
            'min_points': (rule['min_points'] as num).toInt(),
            'max_points': (rule['max_points'] as num?)?.toInt(),
            'description': rule['description'],
          },
          where: 'id = ?',
          whereArgs: [rule['id']],
        );
      }
    });
    return null;
  }

  Future<List<Map<String, Object?>>> getClasses() async {
    final db = await LocalDatabase.instance.database;
    return db.query('classes', orderBy: 'name ASC');
  }

  Future<List<Map<String, Object?>>> getStudents() async {
    final db = await LocalDatabase.instance.database;
    return db.rawQuery('''
      SELECT s.id, s.nis, s.name, s.class_id, c.name AS class_name
      FROM students s
      LEFT JOIN classes c ON c.id = s.class_id
      ORDER BY s.name COLLATE NOCASE ASC
    ''');
  }
}
