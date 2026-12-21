import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/violation.dart';

class ReportGeneratorService {
  static const String _schoolName = 'SMK NEGERI 1 DAMPING';
  static const String _schoolAddress =
      'Jl. Pendidikan No. 123, Kota Harapan • Telp. (021) 555-0199';
  static const String _schoolEmail = 'info@smkn1damping.sch.id';

  /// 1. Laporan Rekapitulasi & Pemetaan Tren Pelanggaran (Bukti Dukung e-Kinerja)
  Future<void> generateRekapBulananPdf({
    required String periodeLabel,
    required List<Violation> violations,
    int? totalNormal,
    int? totalSp1,
    int? totalSp2,
    int? totalSp3,
    String namaGuruBk = 'Guru BK / Wali Kelas',
    String nipGuruBk = 'NIP. -',
  }) async {
    final doc = pw.Document();
    final nowFormatted =
        DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.now());

    final countTotal = violations.length;
    final countNormal = totalNormal ??
        violations
            .where((v) => !v.statusVerifikasi.toUpperCase().contains('SP'))
            .length;
    final countSp1 = totalSp1 ??
        violations
            .where((v) => v.statusVerifikasi.toUpperCase().contains('SP 1'))
            .length;
    final countSp2 = totalSp2 ??
        violations
            .where((v) => v.statusVerifikasi.toUpperCase().contains('SP 2'))
            .length;
    final countSp3 = totalSp3 ??
        violations
            .where((v) => v.statusVerifikasi.toUpperCase().contains('SP 3'))
            .length;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          _buildKopSurat(),
          pw.SizedBox(height: 14),
          pw.Center(
            child: pw.Text(
              'LAPORAN REKAPITULASI & PEMETAAN TREN PELANGGARAN SISWA',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'Periode: $periodeLabel • Dicetak: $nowFormatted',
              style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
            ),
          ),
          pw.SizedBox(height: 16),

          // Ringkasan Total Kasus
          pw.Row(
            children: [
              _summaryBox('Total Kasus', '$countTotal', PdfColors.blue700),
              pw.SizedBox(width: 8),
              _summaryBox('Normal', '$countNormal', PdfColors.green700),
              pw.SizedBox(width: 8),
              _summaryBox('SP 1', '$countSp1', PdfColors.orange700),
              pw.SizedBox(width: 8),
              _summaryBox('SP 2', '$countSp2', PdfColors.red700),
              pw.SizedBox(width: 8),
              _summaryBox('SP 3', '$countSp3', PdfColors.purple700),
            ],
          ),
          pw.SizedBox(height: 18),

          pw.Text(
            'Rincian Kasus & Tindak Lanjut Pembinaan',
            style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),

          violations.isEmpty
              ? pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      'Tidak ada data pelanggaran pada periode ini.',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                )
              : pw.TableHelper.fromTextArray(
                  headerStyle: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 8.5,
                    color: PdfColors.white,
                  ),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF246BCE),
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  cellAlignment: pw.Alignment.centerLeft,
                  headers: const [
                    'No',
                    'Tanggal',
                    'Nama Siswa / Kelas',
                    'Pelanggaran',
                    'Kategori',
                    'Poin',
                    'Tindak Lanjut Guru',
                    'Status SP',
                  ],
                  data: List.generate(violations.length, (i) {
                    final v = violations[i];
                    return [
                      '${i + 1}',
                      v.tanggal,
                      '${v.namaSiswa}\n(${v.kelas})',
                      v.jenisPelanggaran,
                      v.kategoriPelanggaran,
                      '+${v.poin}',
                      v.tindakLanjutGuru,
                      v.statusVerifikasi,
                    ];
                  }),
                ),

          pw.SizedBox(height: 28),

          // Blok Tanda Tangan e-Kinerja
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text('Mengetahui,', style: const pw.TextStyle(fontSize: 9.5)),
                  pw.Text(
                    'Kepala Sekolah',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                  pw.SizedBox(height: 48),
                  pw.Text(
                    '( __________________________ )',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'NIP. -',
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    'Dibuat pada $nowFormatted',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                  pw.Text(
                    'Guru BK / Wali Kelas',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                  pw.SizedBox(height: 48),
                  pw.Text(
                    namaGuruBk,
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    nipGuruBk,
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Rekap_Pelanggaran_DAMPING_${periodeLabel.replaceAll(' ', '_')}.pdf',
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }

  /// 2. Draf Resmi Surat Peringatan (SP 1 / SP 2 / SP 3)
  Future<void> generateSuratPeringatanPdf({
    required String namaSiswa,
    required String nis,
    required String kelas,
    required String jenisSp, // 'SP 1' | 'SP 2' | 'SP 3'
    required int totalPoin,
    required List<Violation> kronologi,
    DateTime? jadwalPanggilan,
    String tempatPanggilan = 'Ruang Bimbingan Konseling (BK)',
    String statusVerifikasiSp = 'Disetujui Admin',
    String nomorSurat = '421.5/001/DAMPING/2026',
  }) async {
    if (statusVerifikasiSp != 'Disetujui Admin') {
      throw StateError(
        'Surat Peringatan hanya dapat dicetak untuk status "Disetujui Admin".',
      );
    }

    final doc = pw.Document();
    final nowFormatted =
        DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.now());
    final summonDate = jadwalPanggilan ?? DateTime.now().add(const Duration(days: 3));
    final summonFormatted =
        DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(summonDate);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildKopSurat(),
            pw.SizedBox(height: 18),
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'SURAT PERINGATAN (${jenisSp.toUpperCase()})',
                    style: const pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      decoration: pw.TextDecoration.underline,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Nomor: $nomorSurat',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Text(
              'Kepada Yth.\nOrang Tua / Wali dari:\n',
              style: const pw.TextStyle(fontSize: 10.5),
            ),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _kvRow('Nama Siswa', namaSiswa),
                  _kvRow('NIS', nis),
                  _kvRow('Kelas', kelas),
                  _kvRow('Akumulasi Poin', '$totalPoin Poin'),
                  _kvRow('Status Peringatan', '$jenisSp (Disetujui Admin)'),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              'Dengan hormat,',
              style: const pw.TextStyle(fontSize: 10.5),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Berdasarkan catatan administrasi monitoring kedisiplinan siswa melalui aplikasi DAMPING, bersama ini kami sampaikan bahwa peserta didik yang bersangkutan telah mencapai akumulasi poin pelanggaran sebesar $totalPoin poin sehingga memperoleh status $jenisSp. Adapun kronologi pelanggaran yang tercatat adalah sebagai berikut:',
              textAlign: pw.TextAlign.justify,
              style: const pw.TextStyle(fontSize: 10, lineSpacing: 3),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headerStyle: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF0D2B5B),
              ),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['No', 'Tanggal', 'Pelanggaran', 'Kategori', 'Poin', 'Tindak Lanjut'],
              data: List.generate(kronologi.length, (i) {
                final v = kronologi[i];
                return [
                  '${i + 1}',
                  v.tanggal,
                  v.jenisPelanggaran,
                  v.kategoriPelanggaran,
                  '+${v.poin}',
                  v.tindakLanjutGuru,
                ];
              }),
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              'Sehubungan dengan hal tersebut, kami mengharap kehadiran Bapak/Ibu Orang Tua/Wali untuk mengikuti sesi koordinasi dan pendampingan siswa pada:',
              textAlign: pw.TextAlign.justify,
              style: const pw.TextStyle(fontSize: 10, lineSpacing: 3),
            ),
            pw.SizedBox(height: 8),
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: 16),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _kvRow('Hari / Tanggal', summonFormatted),
                  _kvRow('Waktu', '09:00 WIB s.d. selesai'),
                  _kvRow('Tempat', tempatPanggilan),
                ],
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              'Demikian surat peringatan ini disampaikan untuk menjadi perhatian dan kerja sama bersama demi pembinaan karakter peserta didik. Atas perhatian Bapak/Ibu, kami ucapkan terima kasih.',
              textAlign: pw.TextAlign.justify,
              style: const pw.TextStyle(fontSize: 10, lineSpacing: 3),
            ),
            pw.Spacer(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    pw.Text('Orang Tua / Wali Siswa,', style: const pw.TextStyle(fontSize: 9.5)),
                    pw.SizedBox(height: 46),
                    pw.Text('( ______________________ )', style: const pw.TextStyle(fontSize: 9.5)),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text('Kota Harapan, $nowFormatted', style: const pw.TextStyle(fontSize: 9.5)),
                    pw.Text('Kepala Sekolah / Kesiswaan,', style: const pw.TextStyle(fontSize: 9.5)),
                    pw.SizedBox(height: 46),
                    pw.Text('( ______________________ )', style: const pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      name: 'Surat_Peringatan_${jenisSp.replaceAll(' ', '_')}_${namaSiswa.replaceAll(' ', '_')}.pdf',
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }

  pw.Widget _buildKopSurat() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColor.fromInt(0xFF0D2B5B), width: 2),
        ),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            _schoolName,
            style: const pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromInt(0xFF0D2B5B),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            _schoolAddress,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.Text(
            'Email: $_schoolEmail • Sistem DAMPING (Digitalisasi Administrasi Monitoring & Pendampingan)',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  pw.Widget _summaryBox(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color, width: 1),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: color,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _kvRow(String key, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              key,
              style: const pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text(': ', style: const pw.TextStyle(fontSize: 9.5)),
          pw.Expanded(
            child: pw.Text(value, style: const pw.TextStyle(fontSize: 9.5)),
          ),
        ],
      ),
    );
  }
}
