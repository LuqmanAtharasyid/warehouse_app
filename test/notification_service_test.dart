import 'package:flutter_test/flutter_test.dart';
import 'package:warehouse_app/models/barang_model.dart';
import 'package:warehouse_app/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NotificationService & Critical Stock Alert Tests', () {
    test('Notification channel constants are correctly configured', () {
      expect(NotificationService.channelId, equals('warehouse_stock_alerts'));
      expect(NotificationService.channelName, contains('Peringatan Stok'));
      expect(NotificationService.channelDescription.isNotEmpty, isTrue);
    });

    test('showStockAlertNotification runs safely in headless environment without throw', () async {
      // Test that calling showStockAlertNotification completes without uncaught exception
      await expectLater(
        NotificationService.showStockAlertNotification(
          namaBarang: 'Baut Hex M8',
          stokSekarang: 3,
          stokMinimum: 10,
          satuan: 'PCS',
          barangId: 'b-001',
          kodeBarang: 'BRG-001',
        ),
        completes,
      );
    });

    test('showStockAlertNotification handles out of stock (0) without throw', () async {
      await expectLater(
        NotificationService.showStockAlertNotification(
          namaBarang: 'Kabel UTP Cat6',
          stokSekarang: 0,
          stokMinimum: 5,
          satuan: 'ROLL',
          barangId: 'b-002',
          kodeBarang: 'BRG-002',
        ),
        completes,
      );
    });

    test('checkAndTriggerStockAlerts counts correctly for low and out of stock items', () async {
      final items = [
        BarangModel(
          id: '1',
          kodeBarang: 'BRG-01',
          namaBarang: 'Karton Box A4',
          kategori: 'Packaging',
          stokMinimum: 20,
          satuan: 'DUS',
          stokSekarang: 50, // Normal (> 20)
        ),
        BarangModel(
          id: '2',
          kodeBarang: 'BRG-02',
          namaBarang: 'Lakban Bening 2 Inch',
          kategori: 'Packaging',
          stokMinimum: 15,
          satuan: 'ROLL',
          stokSekarang: 8, // Menipis (<= 15)
        ),
        BarangModel(
          id: '3',
          kodeBarang: 'BRG-03',
          namaBarang: 'Bubble Wrap 50m',
          kategori: 'Packaging',
          stokMinimum: 5,
          satuan: 'ROLL',
          stokSekarang: 0, // Habis (<= 5 and == 0)
        ),
      ];

      final triggeredCount =
          await NotificationService.checkAndTriggerStockAlerts(items);

      // Items 2 and 3 should trigger an alert
      expect(triggeredCount, equals(2));
    });

    test('BarangModel helper flags correctly identify critical and low stock', () {
      final aman = BarangModel(
        id: '1',
        kodeBarang: 'B1',
        namaBarang: 'Aman',
        kategori: 'Umum',
        stokMinimum: 10,
        satuan: 'PCS',
        stokSekarang: 15,
      );
      expect(aman.isLowStock, isFalse);
      expect(aman.isOutOfStock, isFalse);

      final menipis = BarangModel(
        id: '2',
        kodeBarang: 'B2',
        namaBarang: 'Menipis',
        kategori: 'Umum',
        stokMinimum: 10,
        satuan: 'PCS',
        stokSekarang: 10,
      );
      expect(menipis.isLowStock, isTrue);
      expect(menipis.isOutOfStock, isFalse);

      final habis = BarangModel(
        id: '3',
        kodeBarang: 'B3',
        namaBarang: 'Habis',
        kategori: 'Umum',
        stokMinimum: 10,
        satuan: 'PCS',
        stokSekarang: 0,
      );
      expect(habis.isLowStock, isFalse);
      expect(habis.isOutOfStock, isTrue);
    });
  });
}
