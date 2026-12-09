import 'barang_model.dart';

/// Semantic label for each K-Means cluster based on outgoing stock velocity.
enum StockMovementCluster {
  fastMoving,
  moderateMoving,
  slowMoving,
}

extension StockMovementClusterInfo on StockMovementCluster {
  String get label {
    switch (this) {
      case StockMovementCluster.fastMoving:
        return 'Fast Moving';
      case StockMovementCluster.moderateMoving:
        return 'Moderate Moving';
      case StockMovementCluster.slowMoving:
        return 'Slow Moving';
    }
  }

  String get shortLabel {
    switch (this) {
      case StockMovementCluster.fastMoving:
        return 'Fast';
      case StockMovementCluster.moderateMoving:
        return 'Moderate';
      case StockMovementCluster.slowMoving:
        return 'Slow';
    }
  }

  String get subtitle {
    switch (this) {
      case StockMovementCluster.fastMoving:
        return 'Perputaran Tinggi & Prioritas Restock';
      case StockMovementCluster.moderateMoving:
        return 'Pergerakan Stabil & Terkendali';
      case StockMovementCluster.slowMoving:
        return 'Pergerakan Lambat / Stok Mengendap';
    }
  }
}

/// Clustering result for a single warehouse item.
class BarangClusterItem {
  final BarangModel barang;
  final int clusterIndex;
  final StockMovementCluster cluster;
  final int frekuensiKeluar;
  final int totalVolumeKeluar;
  final double turnoverRatio;
  final double normalizedFreq;
  final double normalizedVolume;
  final double normalizedTurnover;
  final double distanceToCentroid;
  final String rekomendasi;

  const BarangClusterItem({
    required this.barang,
    required this.clusterIndex,
    required this.cluster,
    required this.frekuensiKeluar,
    required this.totalVolumeKeluar,
    required this.turnoverRatio,
    required this.normalizedFreq,
    required this.normalizedVolume,
    required this.normalizedTurnover,
    required this.distanceToCentroid,
    required this.rekomendasi,
  });
}

/// Aggregated statistics and centroid summary for one cluster.
class ClusterSummary {
  final int clusterIndex;
  final StockMovementCluster cluster;
  final int itemCount;
  final double avgFrekuensiKeluar;
  final double avgVolumeKeluar;
  final double avgTurnoverRatio;
  final List<double> normalizedCentroid;

  const ClusterSummary({
    required this.clusterIndex,
    required this.cluster,
    required this.itemCount,
    required this.avgFrekuensiKeluar,
    required this.avgVolumeKeluar,
    required this.avgTurnoverRatio,
    required this.normalizedCentroid,
  });
}

/// Complete output of a K-Means Clustering run across warehouse inventory.
class KMeansAnalysisResult {
  final List<BarangClusterItem> items;
  final List<ClusterSummary> summaries;
  final int k;
  final int iterations;
  final bool converged;
  final double inertia;
  final double silhouetteScore;
  final bool usedFallbackRules;
  final String methodDescription;
  final DateTime computedAt;

  const KMeansAnalysisResult({
    required this.items,
    required this.summaries,
    required this.k,
    required this.iterations,
    required this.converged,
    required this.inertia,
    required this.silhouetteScore,
    required this.usedFallbackRules,
    required this.methodDescription,
    required this.computedAt,
  });

  List<BarangClusterItem> itemsByCluster(StockMovementCluster cluster) {
    return items.where((item) => item.cluster == cluster).toList();
  }

  ClusterSummary? summaryFor(StockMovementCluster cluster) {
    for (final summary in summaries) {
      if (summary.cluster == cluster) return summary;
    }
    return null;
  }
}
