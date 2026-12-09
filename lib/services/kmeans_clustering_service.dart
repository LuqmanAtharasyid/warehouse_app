import 'dart:math';
import '../models/barang_model.dart';
import '../models/kmeans_cluster_result.dart';
import '../models/transaksi_model.dart';

/// Pure-Dart K-Means Clustering engine to segment warehouse inventory
/// into movement velocity groups (Fast Moving, Moderate Moving, Slow Moving).
class KMeansClusteringService {
  KMeansClusteringService._();

  /// Runs K-Means clustering using 3 Min-Max normalized features per item:
  /// 1. Outgoing transaction frequency (`frekuensiKeluar`)
  /// 2. Total outgoing unit volume (`totalVolumeKeluar`)
  /// 3. Stock turnover ratio (`totalVolumeKeluar / max(1, totalMasuk)`)
  static KMeansAnalysisResult analyzeInventory({
    required List<BarangModel> barangList,
    required List<TransaksiModel> transaksiList,
    int k = 3,
    int maxIterations = 100,
    double tolerance = 1e-6,
  }) {
    final now = DateTime.now();
    if (barangList.isEmpty) {
      return KMeansAnalysisResult(
        items: const [],
        summaries: const [],
        k: 0,
        iterations: 0,
        converged: true,
        inertia: 0,
        silhouetteScore: 0,
        usedFallbackRules: true,
        methodDescription: 'Belum ada data barang untuk dianalisis.',
        computedAt: now,
      );
    }

    // 1. Feature extraction per item
    final rawFeatures = <_RawItemFeatures>[];
    for (final barang in barangList) {
      final itemTx = transaksiList.where((t) => t.barangId == barang.id).toList();
      final keluarTx = itemTx.where((t) => t.isKeluar).toList();
      final masukTx = itemTx.where((t) => t.isMasuk).toList();

      int freqKeluar = keluarTx.length;
      int volKeluar = keluarTx.fold<int>(0, (sum, t) => sum + t.jumlah);
      int volMasuk = masukTx.fold<int>(0, (sum, t) => sum + t.jumlah);

      // Support summary-only BarangModel records when transaction list is omitted
      if (keluarTx.isEmpty && barang.totalKeluar > 0) {
        freqKeluar = 1;
        volKeluar = barang.totalKeluar;
      }
      if (masukTx.isEmpty && barang.totalMasuk > 0) {
        volMasuk = barang.totalMasuk;
      }

      final turnover = volKeluar / max(1, volMasuk);
      rawFeatures.add(
        _RawItemFeatures(
          barang: barang,
          frekuensiKeluar: freqKeluar,
          totalVolumeKeluar: volKeluar,
          turnoverRatio: turnover,
          vector: [
            freqKeluar.toDouble(),
            volKeluar.toDouble(),
            turnover,
          ],
        ),
      );
    }

    // 2. Min-Max scaling to [0.0, 1.0] across 3 dimensions
    final normalized = _minMaxNormalize(rawFeatures.map((f) => f.vector).toList());
    final uniqueVectors = _collectUniqueVectors(normalized);

    // Fallback rule-based grouping if data is too small or completely uniform
    final hasMovement = rawFeatures.any((f) => f.totalVolumeKeluar > 0);
    if (barangList.length < 3 || uniqueVectors.length < 2 || !hasMovement) {
      return _buildFallbackAnalysis(
        rawFeatures: rawFeatures,
        normalized: normalized,
        computedAt: now,
      );
    }

    final effectiveK = min(k, uniqueVectors.length);

    // 3. Deterministic spread initialization across sorted unique vectors
    final sortedUnique = List<List<double>>.from(uniqueVectors)
      ..sort((a, b) => _activityScore(a).compareTo(_activityScore(b)));

    var centroids = <List<double>>[];
    if (effectiveK == 2) {
      centroids = [
        List<double>.from(sortedUnique.first),
        List<double>.from(sortedUnique.last),
      ];
    } else {
      for (var c = 0; c < effectiveK; c++) {
        final idx = ((c * (sortedUnique.length - 1)) / (effectiveK - 1)).round();
        centroids.add(List<double>.from(sortedUnique[idx]));
      }
    }

    // 4. Iterative K-Means optimization
    var assignments = List<int>.filled(rawFeatures.length, 0);
    var iterations = 0;
    var converged = false;

    for (var iter = 1; iter <= maxIterations; iter++) {
      iterations = iter;

      // Assignment step (Euclidean distance)
      for (var i = 0; i < normalized.length; i++) {
        var bestCluster = 0;
        var bestDistSq = _squaredDistance(normalized[i], centroids[0]);
        for (var c = 1; c < effectiveK; c++) {
          final distSq = _squaredDistance(normalized[i], centroids[c]);
          if (distSq < bestDistSq) {
            bestDistSq = distSq;
            bestCluster = c;
          }
        }
        assignments[i] = bestCluster;
      }

      // Guard against empty clusters by reassigning the farthest point
      _resolveEmptyClusters(
        normalized: normalized,
        centroids: centroids,
        assignments: assignments,
        k: effectiveK,
      );

      // Update centroids step
      final newCentroids = List<List<double>>.generate(
        effectiveK,
        (_) => List<double>.filled(3, 0.0),
      );
      final counts = List<int>.filled(effectiveK, 0);

      for (var i = 0; i < normalized.length; i++) {
        final c = assignments[i];
        counts[c]++;
        for (var d = 0; d < 3; d++) {
          newCentroids[c][d] += normalized[i][d];
        }
      }

      var maxShift = 0.0;
      for (var c = 0; c < effectiveK; c++) {
        if (counts[c] > 0) {
          for (var d = 0; d < 3; d++) {
            newCentroids[c][d] /= counts[c];
          }
        } else {
          newCentroids[c] = List<double>.from(centroids[c]);
        }
        final shift = sqrt(_squaredDistance(centroids[c], newCentroids[c]));
        if (shift > maxShift) maxShift = shift;
      }

      centroids = newCentroids;
      if (maxShift <= tolerance) {
        converged = true;
        break;
      }
    }

    // 5. Semantic labeling ordered by centroid movement intensity (descending)
    final rankedIndices = List<int>.generate(effectiveK, (i) => i)
      ..sort((a, b) => _activityScore(centroids[b]).compareTo(_activityScore(centroids[a])));

    final semanticByCluster = <int, StockMovementCluster>{};
    if (effectiveK == 2) {
      semanticByCluster[rankedIndices[0]] = StockMovementCluster.fastMoving;
      semanticByCluster[rankedIndices[1]] = StockMovementCluster.slowMoving;
    } else {
      semanticByCluster[rankedIndices[0]] = StockMovementCluster.fastMoving;
      semanticByCluster[rankedIndices[1]] = StockMovementCluster.moderateMoving;
      for (var r = 2; r < rankedIndices.length; r++) {
        semanticByCluster[rankedIndices[r]] = StockMovementCluster.slowMoving;
      }
    }

    // 6. Compute inertia (SSE) & build item results
    var inertia = 0.0;
    final clusteredItems = <BarangClusterItem>[];

    for (var i = 0; i < rawFeatures.length; i++) {
      final raw = rawFeatures[i];
      final norm = normalized[i];
      final cIdx = assignments[i];
      final distSq = _squaredDistance(norm, centroids[cIdx]);
      inertia += distSq;

      final semantic = semanticByCluster[cIdx] ?? StockMovementCluster.moderateMoving;
      clusteredItems.add(
        BarangClusterItem(
          barang: raw.barang,
          clusterIndex: cIdx,
          cluster: semantic,
          frekuensiKeluar: raw.frekuensiKeluar,
          totalVolumeKeluar: raw.totalVolumeKeluar,
          turnoverRatio: raw.turnoverRatio,
          normalizedFreq: norm[0],
          normalizedVolume: norm[1],
          normalizedTurnover: norm[2],
          distanceToCentroid: sqrt(distSq),
          rekomendasi: _buildRecommendation(raw.barang, semantic),
        ),
      );
    }

    // Sort items by cluster priority (Fast -> Moderate -> Slow), then volume desc
    clusteredItems.sort((a, b) {
      final order = a.cluster.index.compareTo(b.cluster.index);
      if (order != 0) return order;
      return b.totalVolumeKeluar.compareTo(a.totalVolumeKeluar);
    });

    // 7. Build cluster summaries ordered Fast -> Moderate -> Slow
    final summaries = <ClusterSummary>[];
    for (final cIdx in rankedIndices) {
      final semantic = semanticByCluster[cIdx]!;
      final members = clusteredItems.where((m) => m.clusterIndex == cIdx).toList();
      final count = members.length;
      summaries.add(
        ClusterSummary(
          clusterIndex: cIdx,
          cluster: semantic,
          itemCount: count,
          avgFrekuensiKeluar: count == 0
              ? 0
              : members.fold<double>(0, (s, m) => s + m.frekuensiKeluar) / count,
          avgVolumeKeluar: count == 0
              ? 0
              : members.fold<double>(0, (s, m) => s + m.totalVolumeKeluar) / count,
          avgTurnoverRatio: count == 0
              ? 0
              : members.fold<double>(0, (s, m) => s + m.turnoverRatio) / count,
          normalizedCentroid: List<double>.from(centroids[cIdx]),
        ),
      );
    }

    final silhouette = _computeSilhouetteScore(
      normalized: normalized,
      assignments: assignments,
      k: effectiveK,
    );

    return KMeansAnalysisResult(
      items: clusteredItems,
      summaries: summaries,
      k: effectiveK,
      iterations: iterations,
      converged: converged,
      inertia: inertia,
      silhouetteScore: silhouette,
      usedFallbackRules: false,
      methodDescription:
          'K-Means Clustering (K=$effectiveK, normalisasi Min-Max, fitur: Frekuensi Keluar, Volume Keluar, Turnover Ratio).',
      computedAt: now,
    );
  }

  static KMeansAnalysisResult _buildFallbackAnalysis({
    required List<_RawItemFeatures> rawFeatures,
    required List<List<double>> normalized,
    required DateTime computedAt,
  }) {
    final items = <BarangClusterItem>[];
    for (var i = 0; i < rawFeatures.length; i++) {
      final raw = rawFeatures[i];
      final norm = normalized[i];
      final StockMovementCluster cluster;
      if (raw.barang.isOutOfStock || raw.barang.isLowStock || raw.turnoverRatio >= 0.6) {
        cluster = StockMovementCluster.fastMoving;
      } else if (raw.totalVolumeKeluar > 0) {
        cluster = StockMovementCluster.moderateMoving;
      } else {
        cluster = StockMovementCluster.slowMoving;
      }

      items.add(
        BarangClusterItem(
          barang: raw.barang,
          clusterIndex: cluster.index,
          cluster: cluster,
          frekuensiKeluar: raw.frekuensiKeluar,
          totalVolumeKeluar: raw.totalVolumeKeluar,
          turnoverRatio: raw.turnoverRatio,
          normalizedFreq: norm[0],
          normalizedVolume: norm[1],
          normalizedTurnover: norm[2],
          distanceToCentroid: 0.0,
          rekomendasi: _buildRecommendation(raw.barang, cluster),
        ),
      );
    }

    final summaries = <ClusterSummary>[];
    for (final cluster in StockMovementCluster.values) {
      final members = items.where((m) => m.cluster == cluster).toList();
      if (members.isEmpty) continue;
      summaries.add(
        ClusterSummary(
          clusterIndex: cluster.index,
          cluster: cluster,
          itemCount: members.length,
          avgFrekuensiKeluar:
              members.fold<double>(0, (s, m) => s + m.frekuensiKeluar) / members.length,
          avgVolumeKeluar:
              members.fold<double>(0, (s, m) => s + m.totalVolumeKeluar) / members.length,
          avgTurnoverRatio:
              members.fold<double>(0, (s, m) => s + m.turnoverRatio) / members.length,
          normalizedCentroid: const [0, 0, 0],
        ),
      );
    }

    return KMeansAnalysisResult(
      items: items,
      summaries: summaries,
      k: summaries.length,
      iterations: 0,
      converged: true,
      inertia: 0,
      silhouetteScore: 0,
      usedFallbackRules: true,
      methodDescription:
          'Mode Fallback Aturan Sederhana (data historis atau variasi transaksi belum mencukupi untuk K-Means penuh).',
      computedAt: computedAt,
    );
  }

  static List<List<double>> _minMaxNormalize(List<List<double>> vectors) {
    if (vectors.isEmpty) return [];
    final dims = vectors.first.length;
    final mins = List<double>.from(vectors.first);
    final maxs = List<double>.from(vectors.first);

    for (final v in vectors) {
      for (var d = 0; d < dims; d++) {
        if (v[d] < mins[d]) mins[d] = v[d];
        if (v[d] > maxs[d]) maxs[d] = v[d];
      }
    }

    return vectors.map((v) {
      return List<double>.generate(dims, (d) {
        final range = maxs[d] - mins[d];
        if (range.abs() < 1e-9) return 0.0;
        return (v[d] - mins[d]) / range;
      });
    }).toList();
  }

  static List<List<double>> _collectUniqueVectors(List<List<double>> vectors) {
    final seen = <String>{};
    final unique = <List<double>>[];
    for (final v in vectors) {
      final key = v.map((e) => e.toStringAsFixed(6)).join('|');
      if (seen.add(key)) {
        unique.add(v);
      }
    }
    return unique;
  }

  static void _resolveEmptyClusters({
    required List<List<double>> normalized,
    required List<List<double>> centroids,
    required List<int> assignments,
    required int k,
  }) {
    final counts = List<int>.filled(k, 0);
    for (final c in assignments) {
      counts[c]++;
    }

    for (var emptyC = 0; emptyC < k; emptyC++) {
      if (counts[emptyC] > 0) continue;

      var farthestIdx = -1;
      var maxDistSq = -1.0;
      for (var i = 0; i < normalized.length; i++) {
        final currentC = assignments[i];
        if (counts[currentC] <= 1) continue;
        final distSq = _squaredDistance(normalized[i], centroids[currentC]);
        if (distSq > maxDistSq) {
          maxDistSq = distSq;
          farthestIdx = i;
        }
      }

      if (farthestIdx != -1) {
        counts[assignments[farthestIdx]]--;
        assignments[farthestIdx] = emptyC;
        counts[emptyC]++;
      }
    }
  }

  static double _computeSilhouetteScore({
    required List<List<double>> normalized,
    required List<int> assignments,
    required int k,
  }) {
    if (k < 2 || normalized.length <= k) return 0.0;

    var totalScore = 0.0;
    for (var i = 0; i < normalized.length; i++) {
      final ownCluster = assignments[i];
      var intraSum = 0.0;
      var intraCount = 0;

      final otherSums = List<double>.filled(k, 0.0);
      final otherCounts = List<int>.filled(k, 0);

      for (var j = 0; j < normalized.length; j++) {
        if (i == j) continue;
        final dist = sqrt(_squaredDistance(normalized[i], normalized[j]));
        final c = assignments[j];
        if (c == ownCluster) {
          intraSum += dist;
          intraCount++;
        } else {
          otherSums[c] += dist;
          otherCounts[c]++;
        }
      }

      final a = intraCount == 0 ? 0.0 : intraSum / intraCount;
      var b = double.infinity;
      for (var c = 0; c < k; c++) {
        if (c == ownCluster || otherCounts[c] == 0) continue;
        final avgDist = otherSums[c] / otherCounts[c];
        if (avgDist < b) b = avgDist;
      }

      if (!b.isFinite) continue;
      final denom = max(a, b);
      totalScore += denom == 0 ? 0.0 : (b - a) / denom;
    }

    return totalScore / normalized.length;
  }

  static double _squaredDistance(List<double> a, List<double> b) {
    var sum = 0.0;
    for (var d = 0; d < a.length; d++) {
      final diff = a[d] - b[d];
      sum += diff * diff;
    }
    return sum;
  }

  static double _activityScore(List<double> vector) {
    return vector.fold<double>(0.0, (s, v) => s + v);
  }

  static String _buildRecommendation(BarangModel barang, StockMovementCluster cluster) {
    switch (cluster) {
      case StockMovementCluster.fastMoving:
        if (barang.isOutOfStock || barang.isLowStock) {
          return 'Prioritas restock segera dan pertimbangkan menaikkan batas stok minimum.';
        }
        return 'Perputaran tinggi; pantau stok berkala agar tidak mendadak habis.';
      case StockMovementCluster.moderateMoving:
        if (barang.isOutOfStock || barang.isLowStock) {
          return 'Stok menipis pada barang stabil; jadwalkan pengadaan berikutnya.';
        }
        return 'Pergerakan dan ketersediaan stok berada dalam kondisi seimbang.';
      case StockMovementCluster.slowMoving:
        if (barang.isOutOfStock || barang.isLowStock) {
          return 'Stok rendah namun pergerakan lambat; tinjau kebutuhan aktual sebelum restock.';
        }
        return 'Pergerakan lambat; hindari pengadaan berlebih dan evaluasi penataan rak.';
    }
  }
}

class _RawItemFeatures {
  final BarangModel barang;
  final int frekuensiKeluar;
  final int totalVolumeKeluar;
  final double turnoverRatio;
  final List<double> vector;

  const _RawItemFeatures({
    required this.barang,
    required this.frekuensiKeluar,
    required this.totalVolumeKeluar,
    required this.turnoverRatio,
    required this.vector,
  });
}
