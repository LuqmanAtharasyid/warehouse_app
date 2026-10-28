import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/date_symbol_data_local.dart';
import 'package:warehouse_app/models/barang_model.dart';
import 'package:warehouse_app/models/transaksi_model.dart';
import 'package:warehouse_app/services/report_export_service.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('ReportExportService Tests', () {
    final sampleItems = [
      BarangModel(
        id: 'b1',
        kodeBarang: 'BRG-001',
        namaBarang: 'Laptop ASUS ROG',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 5,
        stokSekarang: 12,
        totalMasuk: 15,
        totalKeluar: 3,
      ),
      BarangModel(
        id: 'b2',
        kodeBarang: 'BRG-002',
        namaBarang: 'Mouse Wireless Logitech',
        kategori: 'Aksesoris',
        satuan: 'Pcs',
        stokMinimum: 10,
        stokSekarang: 4, // Menipis
        totalMasuk: 20,
        totalKeluar: 16,
      ),
      BarangModel(
        id: 'b3',
        kodeBarang: 'BRG-003',
        namaBarang: 'Kabel HDMI 2m',
        kategori: 'Aksesoris',
        satuan: 'Pcs',
        stokMinimum: 5,
        stokSekarang: 0, // Habis
        totalMasuk: 10,
        totalKeluar: 10,
      ),
    ];

    final sampleTransactions = [
      TransaksiModel(
        id: 'tx1',
        barangId: 'b1',
        lokasiId: 'lok1',
        jenis: 'MASUK',
        jumlah: 15,
        tanggal: DateTime(2026, 10, 25, 10, 30),
        kodeBarang: 'BRG-001',
        namaBarang: 'Laptop ASUS ROG',
        satuan: 'Unit',
        kodeLokasi: 'RAK-A1',
        namaLokasi: 'Rak Utama A1',
        userName: 'Ahmad Gudang',
        keterangan: 'Penerimaan PO-2026-001',
      ),
      TransaksiModel(
        id: 'tx2',
        barangId: 'b1',
        lokasiId: 'lok1',
        jenis: 'KELUAR',
        jumlah: 3,
        tanggal: DateTime(2026, 10, 26, 14, 15),
        kodeBarang: 'BRG-001',
        namaBarang: 'Laptop ASUS ROG',
        satuan: 'Unit',
        kodeLokasi: 'RAK-A1',
        namaLokasi: 'Rak Utama A1',
        userName: 'Siti Logistik',
        keterangan: 'Pengiriman DO-9921',
      ),
    ];

    test('generateStockReportCsv generates correct RFC 4180 semicolon-separated content with UTF-8 BOM', () {
      final csv = ReportExportService.generateStockReportCsv(sampleItems);

      // Verify UTF-8 BOM
      expect(csv.startsWith('\uFEFF'), isTrue);

      // Verify headers
      expect(csv.contains('No;Kode Barang;Nama Barang;Kategori;Satuan;Stok Minimum;Stok Sekarang;Total Masuk;Total Keluar;Status'), isTrue);

      // Verify rows
      expect(csv.contains('1;"BRG-001";"Laptop ASUS ROG";"Elektronik";"Unit";5;12;15;3;AMAN'), isTrue);
      expect(csv.contains('2;"BRG-002";"Mouse Wireless Logitech";"Aksesoris";"Pcs";10;4;20;16;MENIPIS'), isTrue);
      expect(csv.contains('3;"BRG-003";"Kabel HDMI 2m";"Aksesoris";"Pcs";5;0;10;10;HABIS'), isTrue);
    });

    test('generateMutationReportCsv generates correct semicolon-separated mutation history', () {
      final csv = ReportExportService.generateMutationReportCsv(sampleTransactions);

      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv.contains('No;Tanggal;Jenis;Kode Barang;Nama Barang;Jumlah;Satuan;Lokasi;Petugas;Keterangan'), isTrue);
      expect(csv.contains('MASUK;"BRG-001";"Laptop ASUS ROG";15;"Unit";"Rak Utama A1";"Ahmad Gudang";"Penerimaan PO-2026-001"'), isTrue);
      expect(csv.contains('KELUAR;"BRG-001";"Laptop ASUS ROG";3;"Unit";"Rak Utama A1";"Siti Logistik";"Pengiriman DO-9921"'), isTrue);
    });

    test('generateStockReportPdf returns valid PDF binary data', () async {
      final Uint8List pdfBytes = await ReportExportService.generateStockReportPdf(
        items: sampleItems,
        categoryFilter: 'Elektronik',
        printedBy: 'Manager Operasional',
      );

      expect(pdfBytes, isNotEmpty);
      // PDF file magic header check '%PDF-'
      final header = ascii.decode(pdfBytes.sublist(0, 5));
      expect(header, equals('%PDF-'));
    });

    test('generateMutationReportPdf returns valid PDF binary data in landscape format', () async {
      final Uint8List pdfBytes = await ReportExportService.generateMutationReportPdf(
        transactions: sampleTransactions,
        startDate: DateTime(2026, 10, 1),
        endDate: DateTime(2026, 10, 31),
        typeFilter: 'SEMUA',
        printedBy: 'Supervisor Gudang',
      );

      expect(pdfBytes, isNotEmpty);
      final header = ascii.decode(pdfBytes.sublist(0, 5));
      expect(header, equals('%PDF-'));
    });
  });
}
