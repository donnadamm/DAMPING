import 'dart:async';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase._internal();

  static final LocalDatabase instance = LocalDatabase._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'damping.db');

    final db = await openDatabase(
      path,
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
        CREATE TABLE users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          phone TEXT NOT NULL UNIQUE,
          password_hash TEXT,
          role TEXT NOT NULL
            CHECK(role IN ('admin', 'guru', 'orang_tua')),
          identity_number TEXT,
          position TEXT,
          avatar_path TEXT,
          class_id INTEGER,
          student_id INTEGER,
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL
        )
      ''');

        await db.execute('''
        CREATE TABLE classes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          homeroom_teacher_id INTEGER,
          created_at TEXT NOT NULL,
          FOREIGN KEY (homeroom_teacher_id)
            REFERENCES users(id) ON DELETE SET NULL
        )
      ''');

        await db.execute('''
        CREATE TABLE students (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nis TEXT NOT NULL UNIQUE,
          name TEXT NOT NULL,
          class_id INTEGER,
          created_at TEXT NOT NULL,
          FOREIGN KEY (class_id)
            REFERENCES classes(id) ON DELETE SET NULL
        )
      ''');

        await db.execute('''
        CREATE TABLE violation_types (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          category TEXT NOT NULL,
          points INTEGER NOT NULL,
          direct_sp TEXT,
          description TEXT,
          is_active INTEGER NOT NULL DEFAULT 1
        )
      ''');

        await db.execute('''
        CREATE TABLE sp_rules (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          min_points INTEGER NOT NULL,
          max_points INTEGER,
          description TEXT,
          created_at TEXT NOT NULL
        )
      ''');

        await db.execute('''
        CREATE TABLE violations (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          student_id INTEGER NOT NULL,
          teacher_id INTEGER,
          violation_type_id INTEGER,
          violation_name TEXT NOT NULL,
          points INTEGER NOT NULL,
          direct_sp TEXT,
          description TEXT,
          evidence_path TEXT,
          status TEXT NOT NULL DEFAULT 'Menunggu Verifikasi Admin',
          sp_status TEXT NOT NULL DEFAULT 'Normal',
          kategori_pelanggaran TEXT NOT NULL DEFAULT 'Ringan',
          tindak_lanjut_guru TEXT NOT NULL DEFAULT 'Nasihat lisan',
          is_read_by_parent INTEGER NOT NULL DEFAULT 0,
          read_at TEXT,
          status_verifikasi_sp TEXT NOT NULL DEFAULT 'Normal',
          parent_alert_sent INTEGER NOT NULL DEFAULT 0,
          sp_document_issued INTEGER NOT NULL DEFAULT 0,
          verified_by INTEGER,
          verification_note TEXT,
          occurred_at TEXT NOT NULL,
          created_at TEXT NOT NULL,
          FOREIGN KEY (student_id)
            REFERENCES students(id),
          FOREIGN KEY (teacher_id)
            REFERENCES users(id) ON DELETE SET NULL,
          FOREIGN KEY (violation_type_id)
            REFERENCES violation_types(id) ON DELETE SET NULL,
          FOREIGN KEY (verified_by)
            REFERENCES users(id) ON DELETE SET NULL
        )
      ''');

        await db.execute('''
        CREATE TABLE notifications (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          violation_id INTEGER,
          title TEXT NOT NULL,
          message TEXT NOT NULL,
          type TEXT NOT NULL,
          is_read INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL,
          FOREIGN KEY (user_id)
            REFERENCES users(id) ON DELETE CASCADE,
          FOREIGN KEY (violation_id)
            REFERENCES violations(id) ON DELETE CASCADE
        )
      ''');

        await db.execute('''
        CREATE TABLE notification_preferences (
          user_key TEXT PRIMARY KEY,
          new_violation_alert INTEGER NOT NULL DEFAULT 1,
          sp_status_alert INTEGER NOT NULL DEFAULT 1,
          daily_reminder INTEGER NOT NULL DEFAULT 0,
          updated_at TEXT NOT NULL
        )
      ''');

        await db.execute(
          'CREATE INDEX idx_students_class ON students(class_id)',
        );
        await db.execute(
          'CREATE INDEX idx_users_student_id ON users(student_id)',
        );
        await db.execute(
          'CREATE INDEX idx_violations_student ON violations(student_id)',
        );
        await db.execute(
          'CREATE INDEX idx_violations_status ON violations(status)',
        );
        await db.execute(
          'CREATE INDEX idx_violations_sp_verif ON violations(status_verifikasi_sp)',
        );
        await db.execute(
          'CREATE INDEX idx_notifications_user ON notifications(user_id, is_read)',
        );

        await _seedDefaultClasses(db);
        await _seedDefaultSpRules(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _seedDefaultClasses(db);
        }

        if (oldVersion < 3) {
          await db.execute('''
          CREATE INDEX IF NOT EXISTS idx_users_student_id
          ON users(student_id)
        ''');
        }

        if (oldVersion < 4) {
          await _ensureColumnExists(
            db,
            table: 'users',
            column: 'position',
            definition: 'TEXT',
          );
          await _ensureColumnExists(
            db,
            table: 'sp_rules',
            column: 'description',
            definition: 'TEXT',
          );
          await _ensureColumnExists(
            db,
            table: 'violations',
            column: 'kategori_pelanggaran',
            definition: "TEXT NOT NULL DEFAULT 'Ringan'",
          );
          await _ensureColumnExists(
            db,
            table: 'violations',
            column: 'tindak_lanjut_guru',
            definition: "TEXT NOT NULL DEFAULT 'Nasihat lisan'",
          );
          await _ensureColumnExists(
            db,
            table: 'violations',
            column: 'is_read_by_parent',
            definition: 'INTEGER NOT NULL DEFAULT 0',
          );
          await _ensureColumnExists(
            db,
            table: 'violations',
            column: 'read_at',
            definition: 'TEXT',
          );
          await _ensureColumnExists(
            db,
            table: 'violations',
            column: 'status_verifikasi_sp',
            definition: "TEXT NOT NULL DEFAULT 'Normal'",
          );

          await db.execute('''
            CREATE TABLE IF NOT EXISTS notification_preferences (
              user_key TEXT PRIMARY KEY,
              new_violation_alert INTEGER NOT NULL DEFAULT 1,
              sp_status_alert INTEGER NOT NULL DEFAULT 1,
              daily_reminder INTEGER NOT NULL DEFAULT 0,
              updated_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE INDEX IF NOT EXISTS idx_violations_sp_verif
            ON violations(status_verifikasi_sp)
          ''');
        }

        if (oldVersion < 5) {
          await _ensureColumnExists(
            db,
            table: 'users',
            column: 'avatar_path',
            definition: 'TEXT',
          );
        }
      },
    );

    await _seedDefaultViolationTypes(db);
    await _seedDefaultSpRules(db);

    return db;
  }

  Future<void> _ensureColumnExists(
    Database db, {
    required String table,
    required String column,
    required String definition,
  }) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final exists = columns.any((col) => col['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  Future<void> _seedDefaultViolationTypes(Database db) async {
    final existing = await db.query(
      'violation_types',
      columns: ['id'],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    final defaultTypes = <Map<String, Object?>>[
      {
        'name': 'Terlambat masuk sekolah',
        'category': 'Ringan',
        'points': 5,
        'direct_sp': null,
        'description': 'Siswa datang melewati waktu masuk sekolah.',
        'is_active': 1,
      },
      {
        'name': 'Tidak memakai atribut lengkap',
        'category': 'Ringan',
        'points': 5,
        'direct_sp': null,
        'description': 'Siswa tidak menggunakan atribut seragam lengkap.',
        'is_active': 1,
      },
      {
        'name': 'Tidak mengerjakan tugas',
        'category': 'Ringan',
        'points': 10,
        'direct_sp': null,
        'description': 'Siswa tidak menyelesaikan tugas yang diberikan.',
        'is_active': 1,
      },
      {
        'name': 'Membolos pelajaran',
        'category': 'Sedang',
        'points': 20,
        'direct_sp': null,
        'description': 'Siswa tidak mengikuti pelajaran tanpa izin.',
        'is_active': 1,
      },
      {
        'name': 'Berkelahi',
        'category': 'Berat',
        'points': 50,
        'direct_sp': 'SP 2',
        'description': 'Siswa terlibat perkelahian di lingkungan sekolah.',
        'is_active': 1,
      },
    ];

    final batch = db.batch();
    for (final item in defaultTypes) {
      batch.insert('violation_types', item);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _seedDefaultSpRules(Database db) async {
    final existing = await db.query(
      'sp_rules',
      columns: ['id'],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    final now = DateTime.now().toIso8601String();
    final defaultRules = <Map<String, Object?>>[
      {
        'name': 'Normal',
        'min_points': 0,
        'max_points': 20,
        'description':
            'Pembinaan rutin oleh wali kelas berupa nasihat lisan dan pemantauan harian.',
        'created_at': now,
      },
      {
        'name': 'SP 1',
        'min_points': 21,
        'max_points': 40,
        'description':
            'Surat Peringatan Pertama disertai konseling BK dan pemberitahuan resmi kepada orang tua.',
        'created_at': now,
      },
      {
        'name': 'SP 2',
        'min_points': 41,
        'max_points': 70,
        'description':
            'Surat Peringatan Kedua disertai pemanggilan orang tua/wali dan perjanjian tertulis.',
        'created_at': now,
      },
      {
        'name': 'SP 3',
        'min_points': 71,
        'max_points': null,
        'description':
            'Surat Peringatan Terakhir dan evaluasi akhir bersama Kepala Sekolah, Guru BK, serta orang tua.',
        'created_at': now,
      },
    ];

    final batch = db.batch();
    for (final item in defaultRules) {
      batch.insert('sp_rules', item);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _seedDefaultClasses(Database db) async {
    final existing = await db.query('classes', columns: ['id'], limit: 1);
    if (existing.isNotEmpty) return;

    final now = DateTime.now().toIso8601String();
    const classNames = <String>[
      'X RPL 1',
      'X RPL 2',
      'XI RPL 1',
      'XI RPL 2',
      'XII RPL 1',
      'XII RPL 2',
    ];

    for (final className in classNames) {
      await db.insert('classes', <String, Object?>{
        'name': className,
        'created_at': now,
      });
    }
  }

  Future<int> insert(String table, Map<String, Object?> values) async {
    final db = await database;
    return db.insert(table, values);
  }

  Future<List<Map<String, Object?>>> getAll(
    String table, {
    String? orderBy,
  }) async {
    final db = await database;
    return db.query(table, orderBy: orderBy);
  }

  Future<int> updateById(
    String table,
    int id,
    Map<String, Object?> values,
  ) async {
    final db = await database;
    return db.update(table, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteById(String table, int id) async {
    final db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
