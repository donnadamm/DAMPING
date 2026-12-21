import '../core/constants/violation_rules.dart';

class Violation {
  final String id;
  final int? studentId;
  final String namaSiswa;
  final String nis;
  final String kelas;
  final String jenisPelanggaran;
  final int poin;
  final String tanggal;
  final String catatanGuru;
  final int poinSebelum;
  final String statusVerifikasi;

  // Atribut baru 2026: pembinaan & bukti komunikasi orang tua
  final String kategoriPelanggaran; // 'Ringan' | 'Sedang' | 'Berat'
  final String tindakLanjutGuru; // misal: 'Nasihat lisan', 'Konseling BK', 'Pemanggilan orang tua'
  final bool isReadByParent;
  final String? readAt;
  final String statusVerifikasiSp; // 'Normal' | 'Menunggu Verifikasi' | 'Disetujui Admin' | 'Ditolak'

  const Violation({
    required this.id,
    this.studentId,
    required this.namaSiswa,
    this.nis = '-',
    required this.kelas,
    required this.jenisPelanggaran,
    required this.poin,
    required this.tanggal,
    required this.catatanGuru,
    required this.poinSebelum,
    required this.statusVerifikasi,
    this.kategoriPelanggaran = 'Ringan',
    this.tindakLanjutGuru = 'Nasihat lisan',
    this.isReadByParent = false,
    this.readAt,
    this.statusVerifikasiSp = 'Normal',
  });

  int get totalPoinBaru => poinSebelum + poin;
  String get kategori => kategoriPelanggaran.isNotEmpty
      ? kategoriPelanggaran
      : ViolationRules.getCategory(poin);
  String get rekomendasiSp => ViolationRules.getSpStatus(totalPoinBaru);
  int get isReadByParentInt => isReadByParent ? 1 : 0;

  factory Violation.fromMap(Map<String, Object?> map) {
    final rawPoints = (map['points'] as num?)?.toInt() ?? 0;
    final rawRead = (map['is_read_by_parent'] as num?)?.toInt() ?? 0;

    return Violation(
      id: (map['id'] ?? '').toString(),
      studentId: (map['student_id'] as num?)?.toInt(),
      namaSiswa: (map['nama_siswa'] ?? map['student_name'] ?? 'Siswa').toString(),
      nis: (map['nis'] ?? '-').toString(),
      kelas: (map['nama_kelas'] ?? map['class_name'] ?? '-').toString(),
      jenisPelanggaran: (map['violation_name'] ?? '-').toString(),
      poin: rawPoints,
      tanggal: (map['occurred_at'] ?? '-').toString(),
      catatanGuru: (map['description'] ?? '-').toString(),
      poinSebelum: (map['points_before'] as num?)?.toInt() ?? 0,
      statusVerifikasi: (map['sp_status'] ?? 'Normal').toString(),
      kategoriPelanggaran: (map['kategori_pelanggaran'] ??
              map['category'] ??
              ViolationRules.getCategory(rawPoints))
          .toString(),
      tindakLanjutGuru:
          (map['tindak_lanjut_guru'] ?? 'Nasihat lisan').toString(),
      isReadByParent: rawRead == 1,
      readAt: map['read_at']?.toString(),
      statusVerifikasiSp: (map['status_verifikasi_sp'] ?? 'Normal').toString(),
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      if (studentId != null) 'student_id': studentId,
      'violation_name': jenisPelanggaran,
      'points': poin,
      'description': catatanGuru.isEmpty ? null : catatanGuru,
      'sp_status': statusVerifikasi,
      'occurred_at': tanggal,
      'kategori_pelanggaran': kategoriPelanggaran,
      'tindak_lanjut_guru': tindakLanjutGuru,
      'is_read_by_parent': isReadByParentInt,
      'read_at': readAt,
      'status_verifikasi_sp': statusVerifikasiSp,
    };
  }

  Violation copyWith({
    String? id,
    int? studentId,
    String? namaSiswa,
    String? nis,
    String? kelas,
    String? jenisPelanggaran,
    int? poin,
    String? tanggal,
    String? catatanGuru,
    int? poinSebelum,
    String? statusVerifikasi,
    String? kategoriPelanggaran,
    String? tindakLanjutGuru,
    bool? isReadByParent,
    String? readAt,
    String? statusVerifikasiSp,
  }) {
    return Violation(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      namaSiswa: namaSiswa ?? this.namaSiswa,
      nis: nis ?? this.nis,
      kelas: kelas ?? this.kelas,
      jenisPelanggaran: jenisPelanggaran ?? this.jenisPelanggaran,
      poin: poin ?? this.poin,
      tanggal: tanggal ?? this.tanggal,
      catatanGuru: catatanGuru ?? this.catatanGuru,
      poinSebelum: poinSebelum ?? this.poinSebelum,
      statusVerifikasi: statusVerifikasi ?? this.statusVerifikasi,
      kategoriPelanggaran: kategoriPelanggaran ?? this.kategoriPelanggaran,
      tindakLanjutGuru: tindakLanjutGuru ?? this.tindakLanjutGuru,
      isReadByParent: isReadByParent ?? this.isReadByParent,
      readAt: readAt ?? this.readAt,
      statusVerifikasiSp: statusVerifikasiSp ?? this.statusVerifikasiSp,
    );
  }
}
