import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kmeans_cluster_result.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import '../barang/barang_detail_screen.dart';

class KMeansAnalyticsScreen extends StatefulWidget {
  const KMeansAnalyticsScreen({super.key});

  @override
  State<KMeansAnalyticsScreen> createState() => _KMeansAnalyticsScreenState();
}

class _KMeansAnalyticsScreenState extends State<KMeansAnalyticsScreen> {
  StockMovementCluster? _selectedCluster;

  Color _clusterColor(StockMovementCluster cluster) {
    switch (cluster) {
      case StockMovementCluster.fastMoving:
        return AppColors.danger;
      case StockMovementCluster.moderateMoving:
        return AppColors.accent;
      case StockMovementCluster.slowMoving:
        return AppColors.textSecondary;
    }
  }

  Color _clusterBgColor(StockMovementCluster cluster) {
    switch (cluster) {
      case StockMovementCluster.fastMoving:
        return AppColors.dangerBg;
      case StockMovementCluster.moderateMoving:
        return AppColors.accentBg;
      case StockMovementCluster.slowMoving:
        return AppColors.surfaceVariant;
    }
  }

  IconData _clusterIcon(StockMovementCluster cluster) {
    switch (cluster) {
      case StockMovementCluster.fastMoving:
        return Icons.local_fire_department_rounded;
      case StockMovementCluster.moderateMoving:
        return Icons.trending_flat_rounded;
      case StockMovementCluster.slowMoving:
        return Icons.hourglass_bottom_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehouse = context.watch<WarehouseProvider>();
    final analysis = warehouse.kmeansAnalysis;

    final displayedItems = _selectedCluster == null
        ? analysis.items
        : analysis.itemsByCluster(_selectedCluster!);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Analitik ML: K-Means Clustering'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang Data & Hitung Ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () => warehouse.loadAllData(),
          ),
        ],
      ),
      body: analysis.items.isEmpty
          ? const EmptyStateWidget(
              icon: Icons.hub_outlined,
              title: 'Belum ada data untuk klastering',
              subtitle: 'Tambahkan data barang dan transaksi terlebih dahulu.',
            )
          : RefreshIndicator(
              onRefresh: () => warehouse.loadAllData(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMethodInfoCard(analysis),
                        const SizedBox(height: 16),
                        _buildClusterSummarySection(analysis),
                        const SizedBox(height: 16),
                        _buildScatterPlotCard(analysis),
                        const SizedBox(height: 20),
                        _buildItemListHeader(displayedItems.length),
                        const SizedBox(height: 10),
                        _buildItemList(displayedItems),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildMethodInfoCard(KMeansAnalysisResult analysis) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.hub_outlined, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Segmentasi Pergerakan Barang (K-Means)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      analysis.methodDescription,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _metricChip('Klaster (K)', '${analysis.k}'),
              _metricChip('Total Barang', '${analysis.items.length}'),
              _metricChip(
                'Iterasi',
                analysis.usedFallbackRules
                    ? 'Fallback'
                    : '${analysis.iterations} (${analysis.converged ? "Konvergen" : "Maks"})',
              ),
              _metricChip('SSE / Inertia', analysis.inertia.toStringAsFixed(3)),
              _metricChip('Silhouette', analysis.silhouetteScore.toStringAsFixed(3)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          children: [
            TextSpan(text: '$label: '),
            TextSpan(
              text: value,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClusterSummarySection(KMeansAnalysisResult analysis) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        final cards = analysis.summaries.map((summary) {
          final color = _clusterColor(summary.cluster);
          final bg = _clusterBgColor(summary.cluster);
          final isSelected = _selectedCluster == summary.cluster;

          return InkWell(
            onTap: () {
              setState(() {
                _selectedCluster = isSelected ? null : summary.cluster;
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected ? bg : AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? color : AppColors.border,
                  width: isSelected ? 1.8 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(_clusterIcon(summary.cluster), color: color, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            summary.cluster.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${summary.itemCount} item',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    summary.cluster.subtitle,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Rata-rata: ${summary.avgFrekuensiKeluar.toStringAsFixed(1)}x keluar • '
                    '${summary.avgVolumeKeluar.toStringAsFixed(1)} unit • '
                    'Turnover ${(summary.avgTurnoverRatio * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList();

        if (isWide) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                Expanded(child: cards[i]),
                if (i < cards.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        }

        return Column(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              cards[i],
              if (i < cards.length - 1) const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  Widget _buildScatterPlotCard(KMeansAnalysisResult analysis) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Distribusi Klaster (Frekuensi Keluar vs Volume Keluar)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Sumbu X: Frekuensi transaksi keluar | Sumbu Y: Total volume keluar (unit)',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 210,
            width: double.infinity,
            child: CustomPaint(
              painter: _KMeansScatterPainter(
                items: analysis.items,
                colorForCluster: _clusterColor,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: StockMovementCluster.values.map((cluster) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _clusterColor(cluster),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    cluster.label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildItemListHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          _selectedCluster == null
              ? 'Hasil Klastering Semua Barang ($count)'
              : 'Klaster ${_selectedCluster!.label} ($count)',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        if (_selectedCluster != null)
          TextButton(
            onPressed: () => setState(() => _selectedCluster = null),
            child: const Text('Tampilkan Semua'),
          ),
      ],
    );
  }

  Widget _buildItemList(List<BarangClusterItem> items) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        final color = _clusterColor(item.cluster);
        final bg = _clusterBgColor(item.cluster);

        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BarangDetailScreen(barangId: item.barang.id),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.barang.namaBarang,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.barang.kodeBarang} • ${item.barang.kategori} • Sisa ${Formatters.number(item.barang.stokSekarang)} ${item.barang.satuan} (Min: ${item.barang.stokMinimum})',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          StatusBadge(
                            label: item.cluster.shortLabel.toUpperCase(),
                            backgroundColor: bg,
                            textColor: color,
                            icon: _clusterIcon(item.cluster),
                          ),
                          const SizedBox(height: 6),
                          StatusBadge.stockStatus(
                            stock: item.barang.stokSekarang,
                            minStock: item.barang.stokMinimum,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _metricChip('Frek. Keluar', '${item.frekuensiKeluar}x'),
                      _metricChip('Vol. Keluar', '${item.totalVolumeKeluar} ${item.barang.satuan}'),
                      _metricChip('Turnover', '${(item.turnoverRatio * 100).toStringAsFixed(0)}%'),
                      _metricChip('Jarak Centroid', item.distanceToCentroid.toStringAsFixed(3)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: bg.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline, size: 15, color: color),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.rekomendasi,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: color == AppColors.textSecondary
                                  ? AppColors.textPrimary
                                  : color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _KMeansScatterPainter extends CustomPainter {
  final List<BarangClusterItem> items;
  final Color Function(StockMovementCluster) colorForCluster;

  const _KMeansScatterPainter({
    required this.items,
    required this.colorForCluster,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 40.0;
    const rightPad = 16.0;
    const topPad = 14.0;
    const bottomPad = 28.0;

    final chartWidth = math.max(1.0, size.width - leftPad - rightPad);
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);

    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    final axisPaint = Paint()
      ..color = AppColors.textMuted
      ..strokeWidth = 1.4;

    // Gridlines (4 horizontal, 4 vertical)
    for (var i = 0; i <= 4; i++) {
      final y = topPad + (chartHeight * i / 4);
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartWidth, y), gridPaint);

      final x = leftPad + (chartWidth * i / 4);
      canvas.drawLine(Offset(x, topPad), Offset(x, topPad + chartHeight), gridPaint);
    }

    // Axes
    canvas.drawLine(
      Offset(leftPad, topPad),
      Offset(leftPad, topPad + chartHeight),
      axisPaint,
    );
    canvas.drawLine(
      Offset(leftPad, topPad + chartHeight),
      Offset(leftPad + chartWidth, topPad + chartHeight),
      axisPaint,
    );

    if (items.isEmpty) return;

    final maxFreq = math.max(
      1,
      items.map((e) => e.frekuensiKeluar).reduce(math.max),
    );
    final maxVol = math.max(
      1,
      items.map((e) => e.totalVolumeKeluar).reduce(math.max),
    );

    // Axis labels
    _drawLabel(canvas, '$maxVol', Offset(4, topPad - 4));
    _drawLabel(canvas, '0', Offset(18, topPad + chartHeight - 8));
    _drawLabel(canvas, '${maxFreq}x', Offset(leftPad + chartWidth - 22, topPad + chartHeight + 6));
    _drawLabel(canvas, '0x', Offset(leftPad, topPad + chartHeight + 6));

    // Data points
    for (final item in items) {
      final normX = item.frekuensiKeluar / maxFreq;
      final normY = item.totalVolumeKeluar / maxVol;
      final px = leftPad + normX * chartWidth;
      final py = topPad + chartHeight - (normY * chartHeight);

      final color = colorForCluster(item.cluster);
      final fillPaint = Paint()..color = color.withValues(alpha: 0.85);
      final ringPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;

      canvas.drawCircle(Offset(px, py), 7, fillPaint);
      canvas.drawCircle(Offset(px, py), 7, ringPaint);
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _KMeansScatterPainter oldDelegate) {
    return oldDelegate.items != items;
  }
}
