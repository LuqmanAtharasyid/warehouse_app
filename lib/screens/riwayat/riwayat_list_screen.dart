import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import 'transaksi_detail_screen.dart';

class RiwayatListScreen extends StatelessWidget {
  const RiwayatListScreen({super.key});

  Future<void> _selectDateRange(BuildContext context, WarehouseProvider warehouse) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: warehouse.filterStartDate != null && warehouse.filterEndDate != null
          ? DateTimeRange(start: warehouse.filterStartDate!, end: warehouse.filterEndDate!)
          : null,
    );
    if (range != null) {
      warehouse.setDateFilter(range.start, range.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehouse = context.watch<WarehouseProvider>();
    final list = warehouse.filteredTransaksiList;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Riwayat Mutasi Transaksi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => warehouse.loadAllData(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter & Search Header
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                // Search Input
                TextField(
                  onChanged: (val) => warehouse.setSearchTransaksi(val),
                  decoration: InputDecoration(
                    hintText: 'Cari transaksi, barang, lokasi, catatan...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    suffixIcon: warehouse.searchTransaksi.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => warehouse.setSearchTransaksi(''),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),

                // Filter Buttons Row
                Row(
                  children: [
                    // Filter Jenis (SEMUA / MASUK / KELUAR)
                    Expanded(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: warehouse.jenisTransaksiFilter,
                            isExpanded: true,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                            items: const [
                              DropdownMenuItem(value: 'SEMUA', child: Text('Semua Jenis')),
                              DropdownMenuItem(value: 'MASUK', child: Text('Hanya Masuk (+)')),
                              DropdownMenuItem(value: 'KELUAR', child: Text('Hanya Keluar (-)')),
                            ],
                            onChanged: (val) {
                              if (val != null) warehouse.setJenisTransaksiFilter(val);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Date Picker Filter
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        onPressed: () => _selectDateRange(context, warehouse),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                          backgroundColor: warehouse.filterStartDate != null ? AppColors.accentBg : Colors.transparent,
                        ),
                        icon: const Icon(Icons.date_range, size: 16),
                        label: Text(
                          warehouse.filterStartDate != null ? 'Rentang' : 'Tanggal',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Result Summary
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ditemukan ${list.length} catatan mutasi',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (warehouse.searchTransaksi.isNotEmpty ||
                    warehouse.jenisTransaksiFilter != 'SEMUA' ||
                    warehouse.filterStartDate != null)
                  GestureDetector(
                    onTap: () => warehouse.clearFilters(),
                    child: const Text(
                      'Reset Filter',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Transaction List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => warehouse.loadAllData(),
              child: list.isEmpty
                  ? const EmptyStateWidget(
                      icon: Icons.history,
                      title: 'Tidak ada transaksi yang cocok',
                      subtitle: 'Coba ubah kata kunci pencarian atau rentang tanggal.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final tx = list[index];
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
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tx.namaBarang ?? 'Barang',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                ),
                                StatusBadge.transaksi(
                                  jenis: tx.jenis,
                                  jumlah: tx.jumlah,
                                  satuan: tx.satuan ?? '',
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${tx.kodeBarang ?? "-"} • Lokasi: ${tx.namaLokasi ?? tx.kodeLokasi ?? "-"}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        Formatters.dateTime(tx.tanggal),
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                      if (tx.userName != null)
                                        Text(
                                          'Oleh: ${tx.userName}',
                                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              size: 18,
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
