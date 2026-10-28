import 'package:flutter_test/flutter_test.dart';
import 'package:warehouse_app/models/barang_model.dart';
import 'package:warehouse_app/models/transaksi_model.dart';
import 'package:warehouse_app/repositories/warehouse_repository.dart';

void main() {
  group('Warehouse Business Logic & Stock Calculation Tests', () {
    test('Barang stock calculation rule: stock = masuk - keluar', () {
      final item = BarangModel(
        id: 'test-1',
        kodeBarang: 'TST-01',
        namaBarang: 'Test Item',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 10,
        stokSekarang: 25,
        totalMasuk: 50,
        totalKeluar: 25,
      );

      expect(item.stokSekarang, 25);
      expect(item.totalMasuk - item.totalKeluar, 25);
      expect(item.isSafeStock, true);
      expect(item.isLowStock, false);
      expect(item.isOutOfStock, false);
    });

    test('Barang low stock and out of stock indicators', () {
      final lowItem = BarangModel(
        id: 'test-2',
        kodeBarang: 'TST-02',
        namaBarang: 'Low Item',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 10,
        stokSekarang: 8,
      );
      expect(lowItem.isLowStock, true);
      expect(lowItem.isSafeStock, false);

      final emptyItem = BarangModel(
        id: 'test-3',
        kodeBarang: 'TST-03',
        namaBarang: 'Empty Item',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 5,
        stokSekarang: 0,
      );
      expect(emptyItem.isOutOfStock, true);
    });

    test('Repository validates stock on KELUAR transactions (cannot exceed available stock)', () async {
      final repo = WarehouseRepository();
      final items = await repo.getBarangList();
      final targetItem = items.first;

      // Attempt to withdraw an amount larger than available stock
      final excessAmount = targetItem.stokSekarang + 999;
      final invalidTx = TransaksiModel(
        id: '',
        barangId: targetItem.id,
        lokasiId: '11111111-1111-1111-1111-111111111001',
        jenis: 'KELUAR',
        jumlah: excessAmount,
        tanggal: DateTime.now(),
      );

      expect(
        () async => await repo.createTransaksi(invalidTx),
        throwsA(isA<Exception>()),
      );
    });

    test('Valid KELUAR transaction decreases stock correctly', () async {
      final repo = WarehouseRepository();
      final itemsBefore = await repo.getBarangList();
      final item = itemsBefore.first;
      final stockBefore = item.stokSekarang;

      final validTx = TransaksiModel(
        id: '',
        barangId: item.id,
        lokasiId: '11111111-1111-1111-1111-111111111001',
        jenis: 'KELUAR',
        jumlah: 2,
        tanggal: DateTime.now(),
      );

      await repo.createTransaksi(validTx);
      final itemsAfter = await repo.getBarangList();
      final itemAfter = itemsAfter.firstWhere((b) => b.id == item.id);

      expect(itemAfter.stokSekarang, stockBefore - 2);
    });

    test('Valid MASUK transaction increases stock correctly', () async {
      final repo = WarehouseRepository();
      final itemsBefore = await repo.getBarangList();
      final item = itemsBefore.first;
      final stockBefore = item.stokSekarang;

      final validTx = TransaksiModel(
        id: '',
        barangId: item.id,
        lokasiId: '11111111-1111-1111-1111-111111111001',
        jenis: 'MASUK',
        jumlah: 15,
        tanggal: DateTime.now(),
      );

      await repo.createTransaksi(validTx);
      final itemsAfter = await repo.getBarangList();
      final itemAfter = itemsAfter.firstWhere((b) => b.id == item.id);

      expect(itemAfter.stokSekarang, stockBefore + 15);
    });
  });
}
