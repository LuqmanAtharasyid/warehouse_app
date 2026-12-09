import 'package:flutter/foundation.dart';
import '../models/barang_model.dart';
import '../models/kmeans_cluster_result.dart';
import '../models/transaksi_model.dart';
import 'kmeans_clustering_service.dart';
import 'supabase_service.dart';

class AIService {
  /// Calls the Supabase Edge Function 'warehouse-ai'
  /// Security: Gemini API is called exclusively server-side via Edge Function.
  static Future<String> askWarehouseAI({
    required String prompt,
    List<BarangModel>? currentItems,
    List<TransaksiModel>? recentTransactions,
  }) async {
    final client = SupabaseService.client;

    // 1. If Supabase is initialized, invoke Edge Function
    if (client != null && SupabaseService.isInitialized) {
      try {
        final response = await client.functions.invoke(
          'warehouse-ai',
          body: {'prompt': prompt},
        );

        if (response.status == 200 && response.data != null) {
          final data = response.data;
          if (data is Map && data.containsKey('answer')) {
            return data['answer'].toString();
          }
        }
      } catch (e) {
        debugPrint('[AIService] Edge Function call error: $e. Falling back to local warehouse analyst.');
      }
    }

    // 2. Intelligent local analyzer fallback based on live warehouse database facts
    return _localWarehouseAnalyst(
      prompt: prompt,
      items: currentItems ?? [],
      transactions: recentTransactions ?? [],
    );
  }

  /// Read-only fallback analyst that computes answers from actual data
  static String _localWarehouseAnalyst({
    required String prompt,
    required List<BarangModel> items,
    required List<TransaksiModel> transactions,
  }) {
    final p = prompt.toLowerCase();

    // Check for modification attempts (Safety principle: Read-only)
    if (p.contains('hapus') ||
        p.contains('ubah') ||
        p.contains('tambah') ||
        p.contains('kurang') ||
        p.contains('update') ||
        p.contains('delete')) {
      return 'Mohon maaf, saya adalah Asisten AI Read-Only. Saya tidak diizinkan mengubah, menambah, atau menghapus data stok dan transaksi di database.\n\nUntuk melakukan perubahan data, silakan gunakan menu Transaksi Masuk/Keluar atau menu Data Barang.';
    }

    // Question: Low stock / Stok menipis
    if (p.contains('menipis') ||
        p.contains('di bawah') ||
        p.contains('kurang dari') ||
        p.contains('minimum') ||
        p.contains('habis')) {
      final lowItems = items.where((b) => b.isLowStock || b.isOutOfStock).toList();
      if (lowItems.isEmpty) {
        return 'Saat ini kondisi stok semua barang berada dalam level aman di atas batas stok minimum.';
      }
      final buffer = StringBuffer('Berikut daftar barang yang stoknya di bawah atau sama dengan batas minimum:\n\n');
      for (var i = 0; i < lowItems.length; i++) {
        final b = lowItems[i];
        final status = b.isOutOfStock ? 'HABIS' : 'MENIPIS';
        buffer.writeln('${i + 1}. ${b.namaBarang} (${b.kodeBarang})');
        buffer.writeln('   - Stok saat ini: ${b.stokSekarang} ${b.satuan} (Min: ${b.stokMinimum}) [$status]');
      }
      buffer.writeln('\nRekomendasi: Segera lakukan Purchase Order (Restock) untuk barang-barang di atas.');
      return buffer.toString();
    }

    // Question: Specific item stock or location
    for (final item in items) {
      final matchName = item.namaBarang.toLowerCase();
      final matchCode = item.kodeBarang.toLowerCase();
      if (p.contains(matchName) || p.contains(matchCode) || matchName.split(' ').any((w) => w.length > 3 && p.contains(w))) {
        final status = item.isOutOfStock ? 'Habis (0)' : item.isLowStock ? 'Menipis' : 'Aman';
        return 'Informasi Barang:\n'
            '- Nama: ${item.namaBarang}\n'
            '- Kode: ${item.kodeBarang}\n'
            '- Kategori: ${item.kategori}\n'
            '- Stok Saat Ini: ${item.stokSekarang} ${item.satuan}\n'
            '- Stok Minimum: ${item.stokMinimum} ${item.satuan}\n'
            '- Status: $status\n'
            '- Total Riwayat Masuk: ${item.totalMasuk} ${item.satuan}\n'
            '- Total Riwayat Keluar: ${item.totalKeluar} ${item.satuan}';
      }
    }

    // Question: Today's transactions / summary
    if (p.contains('hari ini') || p.contains('ringkas') || p.contains('kondisi gudang') || p.contains('keluar hari ini') || p.contains('masuk hari ini')) {
      final now = DateTime.now();
      final todayTx = transactions.where((t) =>
          t.tanggal.year == now.year &&
          t.tanggal.month == now.month &&
          t.tanggal.day == now.day).toList();

      final masukCount = todayTx.where((t) => t.isMasuk).fold(0, (sum, t) => sum + t.jumlah);
      final keluarCount = todayTx.where((t) => t.isKeluar).fold(0, (sum, t) => sum + t.jumlah);
      final totalStock = items.fold(0, (sum, b) => sum + b.stokSekarang);
      final lowStockCount = items.where((b) => b.isLowStock || b.isOutOfStock).length;

      return 'Ringkasan Kondisi Gudang:\n'
          '• Total Jenis Barang: ${items.length} item\n'
          '• Total Seluruh Stok Fisik: $totalStock unit\n'
          '• Stok Masuk Hari Ini: $masukCount unit (${todayTx.where((t) => t.isMasuk).length} transaksi)\n'
          '• Stok Keluar Hari Ini: $keluarCount unit (${todayTx.where((t) => t.isKeluar).length} transaksi)\n'
          '• Barang Perlu Restock: $lowStockCount item\n\n'
          'Gudang dalam kondisi operasional normal.';
    }

    // Question: Barang paling banyak keluar / mutasi tertinggi
    if (p.contains('banyak keluar') || p.contains('terbanyak') || p.contains('terlaris')) {
      final sortedItems = List<BarangModel>.from(items)
        ..sort((a, b) => b.totalKeluar.compareTo(a.totalKeluar));
      if (sortedItems.isEmpty) return 'Belum ada data barang atau mutasi.';

      final buffer = StringBuffer('Barang dengan frekuensi pengeluaran tertinggi:\n\n');
      final top = sortedItems.take(3).toList();
      for (var i = 0; i < top.length; i++) {
        final b = top[i];
        buffer.writeln('${i + 1}. ${b.namaBarang} - Total Keluar: ${b.totalKeluar} ${b.satuan} (Sisa: ${b.stokSekarang})');
      }
      return buffer.toString();
    }

    // Question: K-Means cluster / Fast Moving / Slow Moving
    if (p.contains('klaster') ||
        p.contains('cluster') ||
        p.contains('kmeans') ||
        p.contains('k-means') ||
        p.contains('fast moving') ||
        p.contains('slow moving') ||
        p.contains('lambat')) {
      final analysis = KMeansClusteringService.analyzeInventory(
        barangList: items,
        transaksiList: transactions,
      );
      if (analysis.items.isEmpty) {
        return 'Belum ada data barang untuk dianalisis dengan K-Means Clustering.';
      }
      final buffer = StringBuffer(
        'Hasil Segmentasi K-Means Clustering (${analysis.k} Klaster):\n\n',
      );
      for (final summary in analysis.summaries) {
        buffer.writeln(
          '• ${summary.cluster.label}: ${summary.itemCount} barang (rata-rata keluar ${summary.avgVolumeKeluar.toStringAsFixed(1)} unit)',
        );
      }
      final fastItems = analysis.itemsByCluster(StockMovementCluster.fastMoving);
      if (fastItems.isNotEmpty) {
        buffer.writeln('\nPrioritas Fast Moving:');
        for (final item in fastItems.take(3)) {
          buffer.writeln(
            '- ${item.barang.namaBarang} (${item.totalVolumeKeluar} unit keluar, sisa ${item.barang.stokSekarang})',
          );
        }
      }
      return buffer.toString();
    }

    // Generic friendly answer
    return 'Halo! Saya Asisten AI Gudang. Saya dapat membantu Anda menganalisis data stok, lokasi rak, riwayat mutasi masuk/keluar, dan memberikan peringatan stok minimum.\n\nContoh pertanyaan yang bisa Anda tanyakan:\n• "Barang apa yang stoknya di bawah 10?"\n• "Berapa stok keyboard saat ini?"\n• "Ringkas kondisi gudang hari ini."\n• "Barang apa yang paling banyak keluar?"';
  }
}
