import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import '../ai/ai_assistant_screen.dart';
import '../laporan/laporan_screen.dart';
import '../barang/barang_list_screen.dart';
import '../lokasi/lokasi_list_screen.dart';
import '../profile/profile_screen.dart';
import '../riwayat/riwayat_list_screen.dart';
import '../riwayat/transaksi_detail_screen.dart';
import '../transaksi/stok_keluar_screen.dart';
import '../transaksi/stok_masuk_screen.dart';
import '../transaksi/transaksi_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final warehouse = context.watch<WarehouseProvider>();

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
                  'Aplikasi Gudang',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Halo, ${auth.currentUser?.nama.split(' ').first ?? 'Petugas'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Laporan Ekspor Icon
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
          // AI Assistant Quick Icon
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
          // Profile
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
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Role Banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Akses Aktif: ${auth.currentUser?.nama ?? "User"}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    StatusBadge.role(role: auth.currentUser?.role ?? 'PETUGAS'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // KPI Statistics Section (Section F)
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

              // Low Stock Alert Card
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
                      const Icon(Icons.notifications_active_outlined, color: AppColors.warningText, size: 20),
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
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Notifikasi peringatan dikirim untuk $count barang!'),
                                backgroundColor: AppColors.warning,
                              ),
                            );
                          }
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
              const SizedBox(height: 24),

              // Quick Action Shortcuts (Section F)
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
                  // + Stok Masuk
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
                  // - Stok Keluar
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

              // 4 Navigation shortcuts: Barang, Lokasi, Laporan, AI Assistant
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
              const SizedBox(height: 28),

              // Recent Transactions Header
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

              // Recent Transactions List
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
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
