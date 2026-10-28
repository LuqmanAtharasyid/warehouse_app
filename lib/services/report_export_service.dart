import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/barang_model.dart';
import '../models/transaksi_model.dart';

class ReportExportService {
  static final _currencyFormat = NumberFormat('#,###', 'id_ID');
  static final _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'id_ID');
  static final _dateOnlyFormat = DateFormat('dd/MM/yyyy', 'id_ID');

  static String _formatNum(num val) {
    try {
      return _currencyFormat.format(val).replaceAll(',', '.');
    } catch (_) {
      return val.toString();
    }
  }

  // ===========================================================================
  // 1. PDF: LAPORAN SALDO STOK BARANG
  // ===========================================================================
  static Future<Uint8List> generateStockReportPdf({
    required List<BarangModel> items,
    String? categoryFilter,
    String? printedBy,
  }) async {
    final pdf = pw.Document();

    final totalJenis = items.length;
    final totalStokFisik = items.fold<int>(0, (sum, item) => sum + item.stokSekarang);
    final totalMenipis = items.where((i) => i.isLowStock).length;
    final totalHabis = items.where((i) => i.isOutOfStock).length;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildPdfHeader(
          title: 'LAPORAN SALDO STOK GUDANG',
          subtitle: 'Rekapitulasi data master barang dan kuantitas stok fisik',
          printedBy: printedBy ?? 'Petugas Gudang',
          filterInfo: categoryFilter != null && categoryFilter.isNotEmpty
              ? 'Kategori: $categoryFilter'
              : 'Semua Kategori',
        ),
        footer: (context) => _buildPdfFooter(context),
        build: (context) => [
          pw.SizedBox(height: 12),
          // Ringkasan Cepat
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F1F5F9'),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              border: pw.Border.all(color: PdfColor.fromHex('#CBD5E1')),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryBox('Total Jenis Barang', '$totalJenis SKU'),
                _buildSummaryBox('Total Stok Fisik', '${_formatNum(totalStokFisik)} Unit'),
                _buildSummaryBox('Stok Menipis', '$totalMenipis Item', color: PdfColor.fromHex('#D97706')),
                _buildSummaryBox('Stok Habis (0)', '$totalHabis Item', color: PdfColor.fromHex('#DC2626')),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Tabel Data Barang
          pw.TableHelper.fromTextArray(
            headers: [
              'No',
              'Kode',
              'Nama Barang',
              'Kategori',
              'Min',
              'Stok',
              'Satuan',
              'Status',
            ],
            data: List.generate(items.length, (index) {
              final item = items[index];
              String status = 'AMAN';
              if (item.isOutOfStock) {
                status = 'HABIS';
              } else if (item.isLowStock) {
                status = 'MENIPIS';
              }

              return [
                '${index + 1}',
                item.kodeBarang,
                item.namaBarang,
                item.kategori,
                '${item.stokMinimum}',
                _formatNum(item.stokSekarang),
                item.satuan,
                status,
              ];
            }),
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#E2E8F0'),
              width: 0.5,
            ),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1E3A8A'),
            ),
            rowDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#FFFFFF'),
            ),
            cellAlignment: pw.Alignment.centerLeft,
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.centerLeft,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
              6: pw.Alignment.center,
              7: pw.Alignment.center,
            },
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
          ),

          pw.SizedBox(height: 24),
          // Lembar Tanda Tangan
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Catatan Operasional:', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                  pw.Text('- Dokumen ini sah dikeluarkan oleh Sistem Manajemen Gudang.', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                  pw.Text('- Segera lakukan reorder untuk barang dengan status MENIPIS/HABIS.', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text('Penanggung Jawab Gudang,', style: const pw.TextStyle(fontSize: 8.5)),
                  pw.SizedBox(height: 40),
                  pw.Container(
                    width: 130,
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 0.8)),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(printedBy ?? '( .............................. )', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  // ===========================================================================
  // 2. PDF: LAPORAN REKAPITULASI MUTASI TRANSAKSI
  // ===========================================================================
  static Future<Uint8List> generateMutationReportPdf({
    required List<TransaksiModel> transactions,
    DateTime? startDate,
    DateTime? endDate,
    String? typeFilter,
    String? printedBy,
  }) async {
    final pdf = pw.Document();

    final totalTrx = transactions.length;
    final totalMasuk = transactions
        .where((t) => t.isMasuk)
        .fold<int>(0, (sum, t) => sum + t.jumlah);
    final totalKeluar = transactions
        .where((t) => t.isKeluar)
        .fold<int>(0, (sum, t) => sum + t.jumlah);

    String periodeStr = 'Semua Periode';
    if (startDate != null && endDate != null) {
      periodeStr = '${_dateOnlyFormat.format(startDate)} s/d ${_dateOnlyFormat.format(endDate)}';
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => _buildPdfHeader(
          title: 'LAPORAN MUTASI STOK TRANSAKSI GUDANG',
          subtitle: 'Catatan terperinci riwayat pergerakan stok barang masuk & keluar',
          printedBy: printedBy ?? 'Petugas Gudang',
          filterInfo: 'Periode: $periodeStr | Jenis: ${typeFilter ?? 'Semua'}',
        ),
        footer: (context) => _buildPdfFooter(context),
        build: (context) => [
          pw.SizedBox(height: 10),
          // Ringkasan Mutasi
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F1F5F9'),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              border: pw.Border.all(color: PdfColor.fromHex('#CBD5E1')),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryBox('Total Transaksi', '$totalTrx Aktivitas'),
                _buildSummaryBox('Total Stok Masuk', '+${_formatNum(totalMasuk)} Unit', color: PdfColor.fromHex('#16A34A')),
                _buildSummaryBox('Total Stok Keluar', '-${_formatNum(totalKeluar)} Unit', color: PdfColor.fromHex('#DC2626')),
                _buildSummaryBox('Net Mutasi', '${_formatNum(totalMasuk - totalKeluar)} Unit'),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // Tabel Mutasi
          pw.TableHelper.fromTextArray(
            headers: [
              'No',
              'Tanggal & Waktu',
              'Tipe',
              'Kode Barang',
              'Nama Barang',
              'Jumlah',
              'Lokasi Rak',
              'Petugas',
              'Keterangan',
            ],
            data: List.generate(transactions.length, (index) {
              final trx = transactions[index];
              return [
                '${index + 1}',
                _dateFormat.format(trx.tanggal),
                trx.jenis,
                trx.kodeBarang ?? '-',
                trx.namaBarang ?? '-',
                (trx.isMasuk ? '+' : '-') + _formatNum(trx.jumlah),
                trx.namaLokasi ?? (trx.kodeLokasi ?? '-'),
                trx.userName ?? 'Petugas',
                trx.keterangan != null && trx.keterangan!.isNotEmpty
                    ? trx.keterangan!
                    : '-',
              ];
            }),
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#E2E8F0'),
              width: 0.5,
            ),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 8.5,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1E3A8A'),
            ),
            cellAlignment: pw.Alignment.centerLeft,
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.center,
              2: pw.Alignment.center,
              3: pw.Alignment.centerLeft,
              4: pw.Alignment.centerLeft,
              5: pw.Alignment.centerRight,
              6: pw.Alignment.centerLeft,
              7: pw.Alignment.centerLeft,
              8: pw.Alignment.centerLeft,
            },
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4.5),
            cellStyle: const pw.TextStyle(fontSize: 8),
          ),

          pw.SizedBox(height: 20),
          // Lembar Tanda Tangan
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Catatan Validasi:', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                  pw.Text('- Seluruh data mutasi tercatat otomatis dan terikat dengan nomor referensi sistem.', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text('Disetujui / Diperiksa Oleh,', style: const pw.TextStyle(fontSize: 8.5)),
                  pw.SizedBox(height: 36),
                  pw.Container(
                    width: 140,
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 0.8)),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(printedBy ?? '( .............................. )', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  // ===========================================================================
  // 3. EXPORT CSV: SALDO STOK BARANG
  // ===========================================================================
  static String generateStockReportCsv(List<BarangModel> items) {
    final buffer = StringBuffer();
    // BOM for Excel UTF-8 recognition
    buffer.write('\uFEFF');
    buffer.writeln('No;Kode Barang;Nama Barang;Kategori;Satuan;Stok Minimum;Stok Sekarang;Total Masuk;Total Keluar;Status');

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      String status = 'AMAN';
      if (item.isOutOfStock) {
        status = 'HABIS';
      } else if (item.isLowStock) {
        status = 'MENIPIS';
      }

      final row = [
        i + 1,
        '"${item.kodeBarang.replaceAll('"', '""')}"',
        '"${item.namaBarang.replaceAll('"', '""')}"',
        '"${item.kategori.replaceAll('"', '""')}"',
        '"${item.satuan.replaceAll('"', '""')}"',
        item.stokMinimum,
        item.stokSekarang,
        item.totalMasuk,
        item.totalKeluar,
        status,
      ];
      buffer.writeln(row.join(';'));
    }

    return buffer.toString();
  }

  // ===========================================================================
  // 4. EXPORT CSV: MUTASI TRANSAKSI
  // ===========================================================================
  static String generateMutationReportCsv(List<TransaksiModel> transactions) {
    final buffer = StringBuffer();
    // BOM for Excel UTF-8 recognition
    buffer.write('\uFEFF');
    buffer.writeln('No;Tanggal;Jenis;Kode Barang;Nama Barang;Jumlah;Satuan;Lokasi;Petugas;Keterangan');

    for (int i = 0; i < transactions.length; i++) {
      final trx = transactions[i];
      final row = [
        i + 1,
        '"${_dateFormat.format(trx.tanggal)}"',
        trx.jenis,
        '"${(trx.kodeBarang ?? '').replaceAll('"', '""')}"',
        '"${(trx.namaBarang ?? '').replaceAll('"', '""')}"',
        trx.jumlah,
        '"${(trx.satuan ?? 'Unit').replaceAll('"', '""')}"',
        '"${(trx.namaLokasi ?? trx.kodeLokasi ?? '').replaceAll('"', '""')}"',
        '"${(trx.userName ?? '').replaceAll('"', '""')}"',
        '"${(trx.keterangan ?? '').replaceAll('"', '""')}"',
      ];
      buffer.writeln(row.join(';'));
    }

    return buffer.toString();
  }

  // ===========================================================================
  // 5. PRINTING & SHARING ACTIONS
  // ===========================================================================
  static Future<void> printOrPreviewPdf({
    required Uint8List pdfBytes,
    required String title,
  }) async {
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: title,
    );
  }

  static Future<void> sharePdfFile({
    required Uint8List pdfBytes,
    required String filename,
  }) async {
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: filename.endsWith('.pdf') ? filename : '$filename.pdf',
    );
  }

  static Future<void> shareCsvFile({
    required String csvContent,
    required String fileName,
  }) async {
    if (kIsWeb) {
      // In Web, download via Printing or byte conversion
      final bytes = Uint8List.fromList(csvContent.codeUnits);
      await Printing.sharePdf(bytes: bytes, filename: '$fileName.csv');
      return;
    }

    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName.csv');
      await file.writeAsString(csvContent);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'Ekspor Laporan Gudang CSV'));
    } catch (e) {
      debugPrint('[ReportExportService] CSV share error: $e');
    }
  }

  // ===========================================================================
  // PRIVATE PDF WIDGET HELPERS
  // ===========================================================================
  static pw.Widget _buildPdfHeader({
    required String title,
    required String subtitle,
    required String printedBy,
    required String filterInfo,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.blue900, width: 2),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'SISTEM MANAJEMEN GUDANG',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#1E3A8A'),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                subtitle,
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Waktu Cetak: ${_dateFormat.format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
              ),
              pw.Text(
                'Petugas: $printedBy',
                style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 2),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#E0E7FF'),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Text(
                  filterInfo,
                  style: pw.TextStyle(
                    fontSize: 7.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#1E3A8A'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPdfFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Dokumen internal - Rahasia & Terbatas',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
          ),
          pw.Text(
            'Halaman ${context.pageNumber} dari ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSummaryBox(String label, String value, {PdfColor? color}) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: color ?? PdfColor.fromHex('#0F172A'),
          ),
        ),
      ],
    );
  }
}
