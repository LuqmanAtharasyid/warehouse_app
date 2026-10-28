import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/barang_model.dart';
import '../../models/transaksi_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../services/report_export_service.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Tab 1 (Stok) State
  String _selectedKategori = 'SEMUA';

  // Tab 2 (Mutasi) State
  String _selectedJenisTrx = 'SEMUA';
  DateTime? _startDate;
  DateTime? _endDate;

  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Default mutasi 30 hari terakhir
    final now = DateTime.now();
    _endDate = now;
    _startDate = now.subtract(const Duration(days: 30));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ===========================================================================
  // FILTER HELPERS
  // ===========================================================================
  List<BarangModel> _getFilteredStock(List<BarangModel> all) {
    if (_selectedKategori == 'SEMUA') return all;
    return all.where((b) => b.kategori == _selectedKategori).toList();
  }

  List<TransaksiModel> _getFilteredTransactions(List<TransaksiModel> all) {
    return all.where((t) {
      final matchesJenis =
          _selectedJenisTrx == 'SEMUA' || t.jenis == _selectedJenisTrx;

      bool matchesDate = true;
      if (_startDate != null) {
        final start = DateTime(_startDate!.year, _startDate!.month, _startDate!.day);
        if (t.tanggal.isBefore(start)) matchesDate = false;
      }
      if (_endDate != null) {
        final end = DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59);
        if (t.tanggal.isAfter(end)) matchesDate = false;
      }

      return matchesJenis && matchesDate;
    }).toList();
  }

  // ===========================================================================
  // ACTION HANDLERS
  // ===========================================================================
  Future<void> _handlePrintStockPdf(List<BarangModel> items, String userName) async {
    setState(() => _isProcessing = true);
    try {
      final pdfBytes = await ReportExportService.generateStockReportPdf(
        items: items,
        categoryFilter: _selectedKategori == 'SEMUA' ? null : _selectedKategori,
        printedBy: userName,
      );
      await ReportExportService.printOrPreviewPdf(
        pdfBytes: pdfBytes,
        title: 'Laporan_Saldo_Stok_${DateTime.now().millisecondsSinceEpoch}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencetak dokumen: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleShareStockPdf(List<BarangModel> items, String userName) async {
    setState(() => _isProcessing = true);
    try {
      final pdfBytes = await ReportExportService.generateStockReportPdf(
        items: items,
        categoryFilter: _selectedKategori == 'SEMUA' ? null : _selectedKategori,
        printedBy: userName,
      );
      await ReportExportService.sharePdfFile(
        pdfBytes: pdfBytes,
        filename: 'Laporan_Stok_Gudang_${Formatters.dateOnly(DateTime.now()).replaceAll(' ', '_')}.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan PDF: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleExportStockCsv(List<BarangModel> items) async {
    setState(() => _isProcessing = true);
    try {
      final csv = ReportExportService.generateStockReportCsv(items);
      await ReportExportService.shareCsvFile(
        csvContent: csv,
        fileName: 'Laporan_Stok_Gudang_${Formatters.dateOnly(DateTime.now()).replaceAll(' ', '_')}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor CSV: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handlePrintMutationPdf(List<TransaksiModel> txs, String userName) async {
    setState(() => _isProcessing = true);
    try {
      final pdfBytes = await ReportExportService.generateMutationReportPdf(
        transactions: txs,
        startDate: _startDate,
        endDate: _endDate,
        typeFilter: _selectedJenisTrx,
        printedBy: userName,
      );
      await ReportExportService.printOrPreviewPdf(
        pdfBytes: pdfBytes,
        title: 'Laporan_Mutasi_Stok_${DateTime.now().millisecondsSinceEpoch}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencetak dokumen: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleShareMutationPdf(List<TransaksiModel> txs, String userName) async {
    setState(() => _isProcessing = true);
    try {
      final pdfBytes = await ReportExportService.generateMutationReportPdf(
        transactions: txs,
        startDate: _startDate,
        endDate: _endDate,
        typeFilter: _selectedJenisTrx,
        printedBy: userName,
      );
      await ReportExportService.sharePdfFile(
        pdfBytes: pdfBytes,
        filename: 'Laporan_Mutasi_Gudang_${Formatters.dateOnly(DateTime.now()).replaceAll(' ', '_')}.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan PDF: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleExportMutationCsv(List<TransaksiModel> txs) async {
    setState(() => _isProcessing = true);
    try {
      final csv = ReportExportService.generateMutationReportCsv(txs);
      await ReportExportService.shareCsvFile(
        csvContent: csv,
        fileName: 'Laporan_Mutasi_Gudang_${Formatters.dateOnly(DateTime.now()).replaceAll(' ', '_')}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor CSV: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // ===========================================================================
  // DATE RANGE PICKER
  // ===========================================================================
  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final warehouse = context.watch<WarehouseProvider>();
    final userName = auth.currentUser?.nama ?? 'Petugas Gudang';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Laporan & Ekspor Dokumen',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          tabs: const [
            Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Saldo Stok'),
            Tab(icon: Icon(Icons.swap_horiz_rounded), text: 'Mutasi Transaksi'),
          ],
        ),
      ),
      body: warehouse.isLoading
          ? const LoadingWidget(message: 'Memuat data gudang...')
          : TabBarView(
              controller: _tabController,
              children: [
                _buildStockReportTab(warehouse, userName),
                _buildMutationReportTab(warehouse, userName),
              ],
            ),
    );
  }

  // ===========================================================================
  // TAB 1: SALDO STOK
  // ===========================================================================
  Widget _buildStockReportTab(WarehouseProvider warehouse, String userName) {
    final filtered = _getFilteredStock(warehouse.allBarang);
    final totalFisik = filtered.fold<int>(0, (sum, i) => sum + i.stokSekarang);
    final totalMenipis = filtered.where((i) => i.isLowStock).length;
    final totalHabis = filtered.where((i) => i.isOutOfStock).length;

    return RefreshIndicator(
      onRefresh: () => warehouse.loadAllData(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Filter Kategori
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: warehouse.kategoriList.map((kat) {
                final isSelected = _selectedKategori == kat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(kat),
                    selected: isSelected,
                    selectedColor: AppColors.accentBg,
                    checkmarkColor: AppColors.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _selectedKategori = kat),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Ringkasan Card
          CustomCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.analytics_outlined, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Ringkasan Saldo Stok',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMetric('Total Jenis', '${filtered.length} SKU', AppColors.textPrimary),
                    _buildMetric('Total Fisik', '${Formatters.number(totalFisik)} Unit', AppColors.primary),
                    _buildMetric('Menipis', '$totalMenipis Item', AppColors.warning),
                    _buildMetric('Habis (0)', '$totalHabis Item', AppColors.danger),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tombol Aksi Ekspor
          _buildActionCard(
            title: 'Aksi Dokumen Saldo Stok',
            isProcessing: _isProcessing,
            onPrint: filtered.isEmpty ? null : () => _handlePrintStockPdf(filtered, userName),
            onSharePdf: filtered.isEmpty ? null : () => _handleShareStockPdf(filtered, userName),
            onExportCsv: filtered.isEmpty ? null : () => _handleExportStockCsv(filtered),
          ),
          const SizedBox(height: 20),

          // Preview Tabel
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Data Barang (${filtered.length})',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Text(
                _selectedKategori == 'SEMUA' ? 'Semua Kategori' : _selectedKategori,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (filtered.isEmpty)
            const EmptyStateWidget(
              title: 'Tidak Ada Barang',
              subtitle: 'Tidak ada barang sesuai filter kategori ini.',
              icon: Icons.inventory_2_outlined,
            )
          else
            ...filtered.map((item) => _buildStockItemTile(item)),
        ],
      ),
    );
  }

  Widget _buildStockItemTile(BarangModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.qr_code_2_rounded, size: 24, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaBarang,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.kodeBarang} • ${item.kategori}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${Formatters.number(item.stokSekarang)} ${item.satuan}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 2),
              StatusBadge.stockStatus(
                stock: item.stokSekarang,
                minStock: item.stokMinimum,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 2: MUTASI TRANSAKSI
  // ===========================================================================
  Widget _buildMutationReportTab(WarehouseProvider warehouse, String userName) {
    final filtered = _getFilteredTransactions(warehouse.allTransaksi);
    final totalMasuk = filtered
        .where((t) => t.isMasuk)
        .fold<int>(0, (sum, t) => sum + t.jumlah);
    final totalKeluar = filtered
        .where((t) => t.isKeluar)
        .fold<int>(0, (sum, t) => sum + t.jumlah);

    return RefreshIndicator(
      onRefresh: () => warehouse.loadAllData(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Filter Rentang Tanggal & Tipe
          CustomCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.date_range_rounded, color: AppColors.primary, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Rentang Periode',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: _selectDateRange,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.accentBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.primaryLight.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            Text(
                              _startDate != null && _endDate != null
                                  ? '${Formatters.dateOnly(_startDate)} - ${Formatters.dateOnly(_endDate)}'
                                  : 'Pilih Tanggal',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.edit_calendar_rounded, size: 14, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: ['SEMUA', 'MASUK', 'KELUAR'].map((jenis) {
                    final isSelected = _selectedJenisTrx == jenis;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(jenis),
                        selected: isSelected,
                        selectedColor: jenis == 'MASUK'
                            ? AppColors.successBg
                            : (jenis == 'KELUAR' ? AppColors.dangerBg : AppColors.accentBg),
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected
                              ? (jenis == 'MASUK'
                                  ? AppColors.successText
                                  : (jenis == 'KELUAR' ? AppColors.dangerText : AppColors.primary))
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) => setState(() => _selectedJenisTrx = jenis),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Ringkasan Mutasi
          CustomCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.compare_arrows_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Ringkasan Mutasi Transaksi',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMetric('Total Trx', '${filtered.length} Kali', AppColors.textPrimary),
                    _buildMetric('Total Masuk', '+${Formatters.number(totalMasuk)}', AppColors.success),
                    _buildMetric('Total Keluar', '-${Formatters.number(totalKeluar)}', AppColors.danger),
                    _buildMetric('Net Mutasi', Formatters.number(totalMasuk - totalKeluar), AppColors.primary),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tombol Aksi Mutasi
          _buildActionCard(
            title: 'Aksi Dokumen Mutasi Transaksi',
            isProcessing: _isProcessing,
            onPrint: filtered.isEmpty ? null : () => _handlePrintMutationPdf(filtered, userName),
            onSharePdf: filtered.isEmpty ? null : () => _handleShareMutationPdf(filtered, userName),
            onExportCsv: filtered.isEmpty ? null : () => _handleExportMutationCsv(filtered),
          ),
          const SizedBox(height: 20),

          // Preview Tabel
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Aktivitas Transaksi (${filtered.length})',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Text(
                _selectedJenisTrx,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (filtered.isEmpty)
            const EmptyStateWidget(
              title: 'Tidak Ada Transaksi',
              subtitle: 'Tidak ada transaksi pada filter dan periode ini.',
              icon: Icons.history_rounded,
            )
          else
            ...filtered.map((trx) => _buildMutationItemTile(trx)),
        ],
      ),
    );
  }

  Widget _buildMutationItemTile(TransaksiModel trx) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: trx.isMasuk ? AppColors.successBg : AppColors.dangerBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              trx.isMasuk ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              size: 20,
              color: trx.isMasuk ? AppColors.success : AppColors.danger,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trx.namaBarang ?? (trx.kodeBarang ?? 'Barang'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.dateTime(trx.tanggal)} • Oleh ${trx.userName ?? 'Petugas'}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${trx.isMasuk ? '+' : '-'}${Formatters.number(trx.jumlah)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: trx.isMasuk ? AppColors.success : AppColors.danger,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                trx.namaLokasi ?? (trx.kodeLokasi ?? 'Gudang'),
                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // WIDGET HELPERS
  // ===========================================================================
  Widget _buildMetric(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color),
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required String title,
    required bool isProcessing,
    required VoidCallback? onPrint,
    required VoidCallback? onSharePdf,
    required VoidCallback? onExportCsv,
  }) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.print_outlined, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          if (isProcessing)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Menyiapkan dokumen...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: onPrint,
                    icon: const Icon(Icons.print_rounded, size: 18),
                    label: const Text('Cetak / Preview Dokumen PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: OutlinedButton.icon(
                          onPressed: onSharePdf,
                          icon: const Icon(Icons.share_outlined, size: 16, color: AppColors.primary),
                          label: const Text('Bagikan PDF', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: OutlinedButton.icon(
                          onPressed: onExportCsv,
                          icon: const Icon(Icons.table_view_outlined, size: 16, color: AppColors.success),
                          label: const Text('Ekspor CSV', style: TextStyle(fontSize: 12, color: AppColors.successText)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
