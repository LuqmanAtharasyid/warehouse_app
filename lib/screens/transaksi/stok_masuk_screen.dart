import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import '../riwayat/transaksi_detail_screen.dart';
import 'transaksi_form_screen.dart';

class StokMasukScreen extends StatelessWidget {
  const StokMasukScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final warehouse = context.watch<WarehouseProvider>();
    final masukList = warehouse.allTransaksi.where((t) => t.isMasuk).toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Daftar Stok Masuk'),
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
              builder: (_) => const TransaksiFormScreen(jenisDefault: 'MASUK'),
            ),
          );
        },
        backgroundColor: AppColors.success,
        icon: const Icon(Icons.add),
        label: const Text('+ Catat Masuk'),
      ),
      body: masukList.isEmpty
          ? EmptyStateWidget(
              icon: Icons.arrow_downward,
              title: 'Belum ada transaksi stok masuk',
              subtitle: 'Catat penerimaan barang baru dari supplier.',
              actionLabel: '+ Catat Stok Masuk',
              onAction: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TransaksiFormScreen(jenisDefault: 'MASUK'),
                  ),
                );
              },
            )
          : RefreshIndicator(
              onRefresh: () => warehouse.loadAllData(),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: masukList.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final tx = masukList[index];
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
                          color: AppColors.successBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_downward,
                          color: AppColors.successText,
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
