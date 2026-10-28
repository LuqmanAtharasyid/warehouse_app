import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import '../riwayat/transaksi_detail_screen.dart';
import 'transaksi_form_screen.dart';

class StokKeluarScreen extends StatelessWidget {
  const StokKeluarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final warehouse = context.watch<WarehouseProvider>();
    final keluarList = warehouse.allTransaksi.where((t) => t.isKeluar).toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Daftar Stok Keluar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => warehouse.loadAllData(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TransaksiFormScreen(jenisDefault: 'KELUAR'),
            ),
          );
        },
        backgroundColor: AppColors.danger,
        icon: const Icon(Icons.remove),
        label: const Text('- Catat Keluar'),
      ),
      body: keluarList.isEmpty
          ? EmptyStateWidget(
              icon: Icons.arrow_upward,
              title: 'Belum ada transaksi stok keluar',
              subtitle: 'Catat pengeluaran barang untuk pengiriman atau penjualan.',
              actionLabel: '- Catat Stok Keluar',
              onAction: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TransaksiFormScreen(jenisDefault: 'KELUAR'),
                  ),
                );
              },
            )
          : RefreshIndicator(
              onRefresh: () => warehouse.loadAllData(),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: keluarList.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final tx = keluarList[index];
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
                        decoration: const BoxDecoration(
                          color: AppColors.dangerBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_upward,
                          color: AppColors.dangerText,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        tx.namaBarang ?? 'Barang',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${tx.kodeBarang ?? "-"} • Lokasi: ${tx.kodeLokasi ?? "-"} • ${Formatters.dateTime(tx.tanggal)}',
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
            ),
    );
  }
}
