import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/barang_model.dart';
import '../../models/kmeans_cluster_result.dart';
import '../../models/lokasi_model.dart';
import '../../models/transaksi_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';
import '../riwayat/transaksi_detail_screen.dart';
import '../transaksi/stock_opname_screen.dart';
import '../transaksi/transaksi_form_screen.dart';
import 'barang_form_screen.dart';

class BarangDetailScreen extends StatefulWidget {
  final String barangId;

  const BarangDetailScreen({super.key, required this.barangId});

  @override
  State<BarangDetailScreen> createState() => _BarangDetailScreenState();
}

class _BarangDetailScreenState extends State<BarangDetailScreen> {
  List<LokasiItemStock> _lokasiBreakdown = [];
  List<TransaksiModel> _txHistory = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    final warehouse = Provider.of<WarehouseProvider>(context, listen: false);
    final lokasi = await warehouse.getLokasiForBarang(widget.barangId);
    final tx = await warehouse.getTransaksiForBarang(widget.barangId);

    if (mounted) {
      setState(() {
        _lokasiBreakdown = lokasi;
        _txHistory = tx;
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmDelete(BarangModel barang) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Barang?'),
        content: Text('Apakah Anda yakin ingin menghapus "${barang.namaBarang}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final warehouse = Provider.of<WarehouseProvider>(context, listen: false);
      final success = await warehouse.deleteBarang(barang.id);
      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Barang berhasil dihapus'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(warehouse.errorMessage ?? 'Gagal menghapus barang'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehouse = context.watch<WarehouseProvider>();
    final auth = context.watch<AuthProvider>();

    final barang = warehouse.allBarang.firstWhere(
      (b) => b.id == widget.barangId,
      orElse: () => BarangModel(
        id: widget.barangId,
        kodeBarang: '-',
        namaBarang: 'Barang tidak ditemukan',
        kategori: '-',
        satuan: '-',
      ),
    );
    final clusterItem = warehouse.kmeansAnalysis.items
        .where((item) => item.barang.id == barang.id)
        .firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(barang.namaBarang),
        actions: [
          if (auth.isAdmin) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Barang',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BarangFormScreen(barangToEdit: barang),
                  ),
                );
                _loadDetails();
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              tooltip: 'Hapus Barang',
              onPressed: () => _confirmDelete(barang),
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const LoadingWidget(message: 'Memuat data detail...')
          : RefreshIndicator(
              onRefresh: _loadDetails,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main Stock Status Hero Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  barang.kodeBarang,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              StatusBadge.stockStatus(
                                stock: barang.stokSekarang,
                                minStock: barang.stokMinimum,
                              ),
                            ],
                          ),
                          if (clusterItem != null) ...[
                            const SizedBox(height: 8),
                            StatusBadge(
                              label: 'ML: ${clusterItem.cluster.label}',
                              backgroundColor: clusterItem.cluster == StockMovementCluster.fastMoving
                                  ? AppColors.dangerBg
                                  : clusterItem.cluster == StockMovementCluster.moderateMoving
                                      ? AppColors.accentBg
                                      : AppColors.surfaceVariant,
                              textColor: clusterItem.cluster == StockMovementCluster.fastMoving
                                  ? AppColors.dangerText
                                  : clusterItem.cluster == StockMovementCluster.moderateMoving
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                              icon: Icons.hub_outlined,
                            ),
                          ],
                          const SizedBox(height: 14),
                          Text(
                            barang.namaBarang,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Kategori: ${barang.kategori}',
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                          const Divider(height: 28),

                          // Stock Numbers Grid
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  const Text('Stok Saat Ini', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${Formatters.number(barang.stokSekarang)} ${barang.satuan}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: barang.isOutOfStock
                                          ? AppColors.danger
                                          : barang.isLowStock
                                              ? AppColors.warningText
                                              : AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                              Container(width: 1, height: 36, color: AppColors.border),
                              Column(
                                children: [
                                  const Text('Batas Minimum', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${barang.stokMinimum} ${barang.satuan}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Quick Transaction Buttons for this specific item
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TransaksiFormScreen(
                                    jenisDefault: 'MASUK',
                                    barangIdDefault: barang.id,
                                  ),
                                ),
                              );
                              _loadDetails();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('+ Stok Masuk'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TransaksiFormScreen(
                                    jenisDefault: 'KELUAR',
                                    barangIdDefault: barang.id,
                                  ),
                                ),
                              );
                              _loadDetails();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.danger,
                            ),
                            icon: const Icon(Icons.remove, size: 18),
                            label: const Text('- Stok Keluar'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (auth.isAdmin) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StockOpnameScreen(
                                  barangIdDefault: barang.id,
                                ),
                              ),
                            );
                            _loadDetails();
                          },
                          icon: const Icon(Icons.fact_check_outlined, size: 18),
                          label: const Text('Stock Opname / Penyesuaian Fisik (Admin)'),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Lokasi Penyimpanan Section
                    const Text(
                      'Lokasi Penyimpanan di Gudang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (_lokasiBreakdown.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Center(
                          child: Text(
                            'Belum ada alokasi lokasi untuk barang ini.',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _lokasiBreakdown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final loc = _lokasiBreakdown[index];
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                                    const Icon(Icons.place_outlined, size: 20, color: AppColors.primary),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          loc.namaBarang, // Contains namaLokasi
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          loc.kodeBarang, // Contains kodeLokasi
                                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${Formatters.number(loc.jumlah)} ${barang.satuan}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 24),
                    if (auth.isAdmin) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StockOpnameScreen(
                                  barangIdDefault: barang.id,
                                ),
                              ),
                            );
                            _loadDetails();
                          },
                          icon: const Icon(Icons.fact_check_outlined, size: 18),
                          label: const Text('Stock Opname / Penyesuaian Fisik (Admin)'),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Riwayat Transaksi Section
                    const Text(
                      'Riwayat Mutasi Barang Ini',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (_txHistory.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Center(
                          child: Text(
                            'Belum ada transaksi mutasi untuk barang ini.',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _txHistory.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final tx = _txHistory[index];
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
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: tx.isMasuk ? AppColors.successBg : AppColors.dangerBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  tx.isMasuk ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: tx.isMasuk ? AppColors.successText : AppColors.dangerText,
                                  size: 16,
                                ),
                              ),
                              title: Text(
                                Formatters.dateTime(tx.tanggal),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Lokasi: ${tx.kodeLokasi ?? "-"} • ${tx.keterangan ?? "Tanpa catatan"}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                              trailing: StatusBadge.transaksi(
                                jenis: tx.jenis,
                                jumlah: tx.jumlah,
                                satuan: barang.satuan,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
