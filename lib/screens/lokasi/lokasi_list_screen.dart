import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/empty_state_widget.dart';
import 'lokasi_detail_screen.dart';
import 'lokasi_form_screen.dart';

class LokasiListScreen extends StatelessWidget {
  const LokasiListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final warehouse = context.watch<WarehouseProvider>();
    final auth = context.watch<AuthProvider>();
    final list = warehouse.filteredLokasiList;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Data Lokasi Rak Gudang'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => warehouse.loadAllData(),
          ),
        ],
      ),
      floatingActionButton: auth.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LokasiFormScreen()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Lokasi'),
            )
          : null,
      body: Column(
        children: [
          // Search Header
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: TextField(
              onChanged: (val) => warehouse.setSearchLokasi(val),
              decoration: InputDecoration(
                hintText: 'Cari kode rak atau nama lokasi...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                suffixIcon: warehouse.searchLokasi.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => warehouse.setSearchLokasi(''),
                      )
                    : null,
              ),
            ),
          ),
          const Divider(height: 1),

          // Count
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Menampilkan ${list.length} lokasi rak',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => warehouse.loadAllData(),
              child: list.isEmpty
                  ? EmptyStateWidget(
                      icon: Icons.place_outlined,
                      title: 'Belum ada data lokasi',
                      subtitle: 'Silakan tambah master lokasi rak penyimpanan baru.',
                      actionLabel: auth.isAdmin ? 'Tambah Lokasi' : null,
                      onAction: auth.isAdmin
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const LokasiFormScreen()),
                              );
                            }
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final l = list[index];
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LokasiDetailScreen(lokasiId: l.id),
                                ),
                              );
                            },
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.shelves,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            title: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    l.kodeLokasi,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l.namaLokasi,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                l.keterangan ?? 'Tanpa catatan keterangan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
