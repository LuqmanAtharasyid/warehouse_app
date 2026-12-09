import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kmeans_cluster_result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import '../ai/ai_assistant_screen.dart';
import '../analytics/kmeans_analytics_screen.dart';
import '../barang/barang_detail_screen.dart';
import '../barang/barang_list_screen.dart';
import '../laporan/laporan_screen.dart';
import '../lokasi/lokasi_list_screen.dart';
import '../profile/profile_screen.dart';
import '../riwayat/riwayat_list_screen.dart';
import '../riwayat/transaksi_detail_screen.dart';
import '../transaksi/stock_opname_screen.dart';
import '../transaksi/stok_keluar_screen.dart';
import '../transaksi/stok_masuk_screen.dart';
import '../transaksi/transaksi_form_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleColdStartNotification();
    });
  }

  void _handleColdStartNotification() {
    if (!mounted) return;
    final pendingBarangId = NotificationService.consumePendingLaunchPayload();
    if (pendingBarangId != null && pendingBarangId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BarangDetailScreen(barangId: pendingBarangId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final warehouse = context.watch<WarehouseProvider>();
    final analysis = warehouse.kmeansAnalysis;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.warehouse_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'StokOi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Halo, ${auth.currentUser?.nama.split(' ').first ?? 'Petugas'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Analitik ML (K-Means)',
            icon: const Icon(Icons.hub_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const KMeansAnalyticsScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Laporan & Ekspor',
            icon: const Icon(Icons.print_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LaporanScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'AI Assistant',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AIAssistantScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Profil & Pengaturan',
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => warehouse.loadAllData(),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 880;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildRoleAndPlatformBanner(auth),
                      const SizedBox(height: 16),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildKpiSection(context, warehouse),
                                  const SizedBox(height: 14),
                                  _buildKMeansHighlightCard(context, analysis),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildQuickActionsSection(context, auth),
                                  const SizedBox(height: 20),
                                  _buildRecentTransactionsSection(context, warehouse),
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildKpiSection(context, warehouse),
                        const SizedBox(height: 14),
                        _buildKMeansHighlightCard(context, analysis),
                        const SizedBox(height: 24),
                        _buildQuickActionsSection(context, auth),
                        const SizedBox(height: 28),
                        _buildRecentTransactionsSection(context, warehouse),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRoleAndPlatformBanner(AuthProvider auth) {
    final platformText = kIsWeb
        ? 'Mode Web Manajerial (Analitik ML, Audit Opname & Laporan)'
        : 'Mode Mobile Gudang (Input Cepat Mutasi & Peringatan Stok)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Akses Aktif: ${auth.currentUser?.nama ?? "User"}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                Text(
                  platformText,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge.role(role: auth.currentUser?.role ?? 'PETUGAS'),
        ],
      ),
    );
  }

  Widget _buildKpiSection(BuildContext context, WarehouseProvider warehouse) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Total Barang',
                value: Formatters.number(warehouse.totalJenisBarang),
                subtitle: 'Jenis produk terdaftar',
                icon: Icons.category_outlined,
                color: AppColors.primary,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BarangListScreen()),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: 'Total Stok',
                value: Formatters.number(warehouse.totalStok),
                subtitle: 'Unit fisik tersimpan',
                icon: Icons.inventory_2_outlined,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Stok Masuk Hari Ini',
                value: Formatters.number(warehouse.stokMasukHariIni),
                subtitle: 'Penerimaan masuk',
                icon: Icons.arrow_downward,
                color: AppColors.success,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StokMasukScreen()),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: 'Stok Keluar Hari Ini',
                value: Formatters.number(warehouse.stokKeluarHariIni),
                subtitle: 'Pengeluaran keluar',
                icon: Icons.arrow_upward,
                color: AppColors.danger,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StokKeluarScreen()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StatCard(
          title: 'Stok Menipis',
          value: '${warehouse.stokMenipisCount} Barang',
          subtitle: warehouse.stokMenipisCount > 0
              ? 'Perlu dilakukan restock segera'
              : 'Semua stok dalam level aman',
          icon: Icons.warning_amber_rounded,
          color: warehouse.stokMenipisCount > 0 ? AppColors.warning : AppColors.success,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BarangListScreen()),
            );
          },
        ),
        if (warehouse.stokMenipisCount > 0) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.warningText,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${warehouse.stokMenipisCount} barang butuh restock segera',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.warningText,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () async {
                    final count = await warehouse.checkAllCriticalStockAlerts();
                    if (!context.mounted) return;
                    final criticalItems = warehouse.lowStockItems;
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Peringatan Stok Kritis',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        content: SizedBox(
                          width: 420,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kIsWeb
                                    ? 'Ditemukan $count barang dengan stok di bawah/sama batas minimum:'
                                    : 'Notifikasi sistem dikirim untuk $count barang kritis. Ketuk barang untuk melihat detail:',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 260),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: criticalItems.length,
                                  separatorBuilder: (_, _) => const Divider(height: 1),
                                  itemBuilder: (_, index) {
                                    final item = criticalItems[index];
                                    return ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        item.namaBarang,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${item.kodeBarang} • Sisa ${item.stokSekarang} ${item.satuan} (Min: ${item.stokMinimum})',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      trailing: StatusBadge.stockStatus(
                                        stock: item.stokSekarang,
                                        minStock: item.stokMinimum,
                                      ),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                BarangDetailScreen(barangId: item.id),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.warning,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Kirim Notif',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildKMeansHighlightCard(
    BuildContext context,
    KMeansAnalysisResult analysis,
  ) {
    final fastCount = analysis.itemsByCluster(StockMovementCluster.fastMoving).length;
    final modCount = analysis.itemsByCluster(StockMovementCluster.moderateMoving).length;
    final slowCount = analysis.itemsByCluster(StockMovementCluster.slowMoving).length;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const KMeansAnalyticsScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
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
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.hub_outlined, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Analitik ML: K-Means Clustering',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Segmentasi kecepatan pergerakan stok barang',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _clusterMiniPill(
                    'Fast Moving',
                    '$fastCount item',
                    AppColors.dangerBg,
                    AppColors.dangerText,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _clusterMiniPill(
                    'Moderate',
                    '$modCount item',
                    AppColors.accentBg,
                    AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _clusterMiniPill(
                    'Slow Moving',
                    '$slowCount item',
                    AppColors.surfaceVariant,
                    AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _clusterMiniPill(String title, String value, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: fg),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsSection(BuildContext context, AuthProvider auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Menu & Shortcut Cepat',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TransaksiFormScreen(jenisDefault: 'MASUK'),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('+ Stok Masuk', style: TextStyle(fontSize: 13)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TransaksiFormScreen(jenisDefault: 'KELUAR'),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.remove_circle_outline, size: 18),
                label: const Text('- Stok Keluar', style: TextStyle(fontSize: 13)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BarangListScreen()),
                  );
                },
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('Barang'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LokasiListScreen()),
                  );
                },
                icon: const Icon(Icons.place_outlined, size: 18),
                label: const Text('Lokasi'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LaporanScreen()),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.2),
                ),
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Laporan & Cetak'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AIAssistantScreen()),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.2),
                ),
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('AI Asisten'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const KMeansAnalyticsScreen()),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent, width: 1.2),
                ),
                icon: const Icon(Icons.hub_outlined, size: 18),
                label: const Text('Analitik ML'),
              ),
            ),
            if (auth.isAdmin) ...[
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StockOpnameScreen()),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warningText,
                    side: const BorderSide(color: AppColors.warning, width: 1.2),
                  ),
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Stock Opname'),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildRecentTransactionsSection(
    BuildContext context,
    WarehouseProvider warehouse,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Aktivitas Transaksi Terbaru',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RiwayatListScreen()),
                );
              },
              child: const Text('Lihat Semua', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (warehouse.recentTransactions.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(
              child: Text(
                'Belum ada transaksi mutasi tercatat.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: warehouse.recentTransactions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final tx = warehouse.recentTransactions[index];
              return Card(
                child: ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TransaksiDetailScreen(transaksi: tx),
                      ),
                    );
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tx.isMasuk ? AppColors.successBg : AppColors.dangerBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      tx.isMasuk ? Icons.arrow_downward : Icons.arrow_upward,
                      color: tx.isMasuk ? AppColors.successText : AppColors.dangerText,
                      size: 18,
                    ),
                  ),
                  title: Text(
                    tx.namaBarang ?? 'Barang',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '${tx.kodeBarang ?? "-"} • ${tx.kodeLokasi ?? "-"} • ${Formatters.dateTime(tx.tanggal)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  trailing: StatusBadge.transaksi(
                    jenis: tx.jenis,
                    jumlah: tx.jumlah,
                    satuan: tx.satuan ?? '',
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
