import 'package:flutter_test/flutter_test.dart';
import 'package:warehouse_app/models/barang_model.dart';
import 'package:warehouse_app/models/kmeans_cluster_result.dart';
import 'package:warehouse_app/models/transaksi_model.dart';
import 'package:warehouse_app/services/kmeans_clustering_service.dart';
import 'package:warehouse_app/services/notification_service.dart';

void main() {
  group('KMeansClusteringService Tests', () {
    test('returns empty result when barangList is empty', () {
      final result = KMeansClusteringService.analyzeInventory(
        barangList: const [],
        transaksiList: const [],
      );

      expect(result.items, isEmpty);
      expect(result.summaries, isEmpty);
      expect(result.k, 0);
      expect(result.usedFallbackRules, isTrue);
    });

    test('uses fallback rules when fewer than 3 items exist', () {
      final items = [
        BarangModel(
          id: 'b1',
          kodeBarang: 'BRG-01',
          namaBarang: 'Item Kritis',
          kategori: 'Umum',
          satuan: 'Unit',
          stokMinimum: 10,
          stokSekarang: 4,
          totalMasuk: 20,
          totalKeluar: 16,
        ),
        BarangModel(
          id: 'b2',
          kodeBarang: 'BRG-02',
          namaBarang: 'Item Diam',
          kategori: 'Umum',
          satuan: 'Unit',
          stokMinimum: 5,
          stokSekarang: 30,
          totalMasuk: 30,
          totalKeluar: 0,
        ),
      ];

      final result = KMeansClusteringService.analyzeInventory(
        barangList: items,
        transaksiList: const [],
      );

      expect(result.usedFallbackRules, isTrue);
      expect(result.items.length, 2);
      expect(
        result.items.firstWhere((e) => e.barang.id == 'b1').cluster,
        StockMovementCluster.fastMoving,
      );
      expect(
        result.items.firstWhere((e) => e.barang.id == 'b2').cluster,
        StockMovementCluster.slowMoving,
      );
    });

    test('segments distinct velocity profiles into Fast, Moderate, and Slow Moving', () {
      final now = DateTime.now();
      final items = [
        // Fast moving items
        BarangModel(
          id: 'fast-1',
          kodeBarang: 'FST-1',
          namaBarang: 'Kabel HDMI',
          kategori: 'Aksesoris',
          satuan: 'Pcs',
          stokMinimum: 20,
          stokSekarang: 10,
        ),
        BarangModel(
          id: 'fast-2',
          kodeBarang: 'FST-2',
          namaBarang: 'Mouse Wireless',
          kategori: 'Elektronik',
          satuan: 'Unit',
          stokMinimum: 15,
          stokSekarang: 18,
        ),
        // Moderate moving items
        BarangModel(
          id: 'mod-1',
          kodeBarang: 'MOD-1',
          namaBarang: 'Keyboard TKL',
          kategori: 'Elektronik',
          satuan: 'Unit',
          stokMinimum: 10,
          stokSekarang: 30,
        ),
        BarangModel(
          id: 'mod-2',
          kodeBarang: 'MOD-2',
          namaBarang: 'USB Hub',
          kategori: 'Aksesoris',
          satuan: 'Unit',
          stokMinimum: 8,
          stokSekarang: 22,
        ),
        // Slow moving items
        BarangModel(
          id: 'slow-1',
          kodeBarang: 'SLW-1',
          namaBarang: 'Braket Proyektor',
          kategori: 'Aksesoris',
          satuan: 'Unit',
          stokMinimum: 5,
          stokSekarang: 45,
        ),
        BarangModel(
          id: 'slow-2',
          kodeBarang: 'SLW-2',
          namaBarang: 'Kertas Plotter',
          kategori: 'ATK',
          satuan: 'Roll',
          stokMinimum: 3,
          stokSekarang: 29,
        ),
      ];

      final tx = <TransaksiModel>[
        // Fast-1: Masuk 100, Keluar 6x totaling 90 (turnover 0.90)
        TransaksiModel(id: 'm1', barangId: 'fast-1', lokasiId: 'l1', jenis: 'MASUK', jumlah: 100, tanggal: now),
        for (var i = 0; i < 6; i++)
          TransaksiModel(id: 'k-f1-$i', barangId: 'fast-1', lokasiId: 'l1', jenis: 'KELUAR', jumlah: 15, tanggal: now),

        // Fast-2: Masuk 90, Keluar 5x totaling 72 (turnover 0.80)
        TransaksiModel(id: 'm2', barangId: 'fast-2', lokasiId: 'l1', jenis: 'MASUK', jumlah: 90, tanggal: now),
        for (var i = 0; i < 5; i++)
          TransaksiModel(id: 'k-f2-$i', barangId: 'fast-2', lokasiId: 'l1', jenis: 'KELUAR', jumlah: 14, tanggal: now),

        // Mod-1: Masuk 60, Keluar 3x totaling 30 (turnover 0.50)
        TransaksiModel(id: 'm3', barangId: 'mod-1', lokasiId: 'l1', jenis: 'MASUK', jumlah: 60, tanggal: now),
        for (var i = 0; i < 3; i++)
          TransaksiModel(id: 'k-m1-$i', barangId: 'mod-1', lokasiId: 'l1', jenis: 'KELUAR', jumlah: 10, tanggal: now),

        // Mod-2: Masuk 40, Keluar 2x totaling 18 (turnover 0.45)
        TransaksiModel(id: 'm4', barangId: 'mod-2', lokasiId: 'l1', jenis: 'MASUK', jumlah: 40, tanggal: now),
        for (var i = 0; i < 2; i++)
          TransaksiModel(id: 'k-m2-$i', barangId: 'mod-2', lokasiId: 'l1', jenis: 'KELUAR', jumlah: 9, tanggal: now),

        // Slow-1: Masuk 48, Keluar 1x totaling 3 (turnover 0.0625)
        TransaksiModel(id: 'm5', barangId: 'slow-1', lokasiId: 'l1', jenis: 'MASUK', jumlah: 48, tanggal: now),
        TransaksiModel(id: 'k-s1-0', barangId: 'slow-1', lokasiId: 'l1', jenis: 'KELUAR', jumlah: 3, tanggal: now),

        // Slow-2: Masuk 30, Keluar 1x totaling 1 (turnover 0.033)
        TransaksiModel(id: 'm6', barangId: 'slow-2', lokasiId: 'l1', jenis: 'MASUK', jumlah: 30, tanggal: now),
        TransaksiModel(id: 'k-s2-0', barangId: 'slow-2', lokasiId: 'l1', jenis: 'KELUAR', jumlah: 1, tanggal: now),
      ];

      final result = KMeansClusteringService.analyzeInventory(
        barangList: items,
        transaksiList: tx,
      );

      expect(result.usedFallbackRules, isFalse);
      expect(result.converged, isTrue);
      expect(result.k, 3);
      expect(result.summaries.length, 3);
      expect(result.silhouetteScore, greaterThan(0.3));
      expect(result.inertia, greaterThanOrEqualTo(0.0));

      final fastIds = result
          .itemsByCluster(StockMovementCluster.fastMoving)
          .map((e) => e.barang.id)
          .toSet();
      final modIds = result
          .itemsByCluster(StockMovementCluster.moderateMoving)
          .map((e) => e.barang.id)
          .toSet();
      final slowIds = result
          .itemsByCluster(StockMovementCluster.slowMoving)
          .map((e) => e.barang.id)
          .toSet();

      expect(fastIds, {'fast-1', 'fast-2'});
      expect(modIds, {'mod-1', 'mod-2'});
      expect(slowIds, {'slow-1', 'slow-2'});
    });

    test('NotificationService consumes pending launch payload once', () {
      NotificationService.pendingLaunchPayload = 'barang-123';
      expect(NotificationService.consumePendingLaunchPayload(), 'barang-123');
      expect(NotificationService.consumePendingLaunchPayload(), isNull);
    });
  });
}
