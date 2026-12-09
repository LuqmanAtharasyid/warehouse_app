import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/barang_model.dart';
import '../../models/lokasi_model.dart';
import '../../models/transaksi_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/custom_text_field.dart';

/// Admin-only Stock Opname screen to reconcile physical rack counts with system stock
/// by recording an audited MASUK/KELUAR adjustment transaction.
class StockOpnameScreen extends StatefulWidget {
  final String? barangIdDefault;
  final String? lokasiIdDefault;

  const StockOpnameScreen({
    super.key,
    this.barangIdDefault,
    this.lokasiIdDefault,
  });

  @override
  State<StockOpnameScreen> createState() => _StockOpnameScreenState();
}

class _StockOpnameScreenState extends State<StockOpnameScreen> {
  static const List<String> _reasonOptions = [
    'Barang Rusak / Cacat',
    'Barang Hilang / Selisih Kurang',
    'Salah Hitung Fisik Sebelumnya',
    'Temuan Fisik Tambahan',
    'Lainnya',
  ];

  final _formKey = GlobalKey<FormState>();
  final _fisikController = TextEditingController();
  final _catatanController = TextEditingController();

  String? _selectedBarangId;
  String? _selectedLokasiId;
  String _selectedReason = _reasonOptions.first;
  int _systemStockAtLocation = 0;
  bool _isLoadingLocationStock = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedBarangId = widget.barangIdDefault;
    _selectedLokasiId = widget.lokasiIdDefault;
    if (_selectedBarangId != null && _selectedLokasiId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadLocationStock());
    }
  }

  @override
  void dispose() {
    _fisikController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _loadLocationStock() async {
    if (_selectedBarangId == null || _selectedLokasiId == null) {
      setState(() => _systemStockAtLocation = 0);
      return;
    }

    setState(() => _isLoadingLocationStock = true);
    final warehouse = Provider.of<WarehouseProvider>(context, listen: false);
    final lokasiStocks = await warehouse.getLokasiForBarang(_selectedBarangId!);
    final selectedLokasi = warehouse.allLokasi.firstWhere(
      (l) => l.id == _selectedLokasiId,
      orElse: () => LokasiModel(id: '', kodeLokasi: '', namaLokasi: ''),
    );

    final match = lokasiStocks.where(
      (item) =>
          item.kodeBarang.toUpperCase() == selectedLokasi.kodeLokasi.toUpperCase(),
    );

    if (mounted) {
      setState(() {
        _systemStockAtLocation = match.isNotEmpty ? match.first.jumlah : 0;
        _isLoadingLocationStock = false;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBarangId == null || _selectedLokasiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih barang dan lokasi rak terlebih dahulu!'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final physicalCount = int.tryParse(_fisikController.text.trim());
    if (physicalCount == null || physicalCount < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jumlah stok fisik tidak valid!'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final diff = physicalCount - _systemStockAtLocation;
    if (diff == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok fisik sudah sesuai sistem (selisih 0). Tidak perlu penyesuaian.'),
          backgroundColor: AppColors.accent,
        ),
      );
      return;
    }

    final warehouse = Provider.of<WarehouseProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final barang = warehouse.allBarang.firstWhere((b) => b.id == _selectedBarangId);
    if (diff < 0 && diff.abs() > barang.stokSekarang) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pengurangan (${diff.abs()}) melebihi total stok barang tersedia (${barang.stokSekarang} ${barang.satuan}).',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final jenis = diff > 0 ? 'MASUK' : 'KELUAR';
    final diffLabel = diff > 0 ? '+$diff' : '$diff';
    final catatan = _catatanController.text.trim();
    final auditNote =
        '[STOCK OPNAME] $_selectedReason | Rak: $_systemStockAtLocation -> Fisik: $physicalCount ($diffLabel) | Catatan: $catatan';

    final tx = TransaksiModel(
      id: '',
      barangId: _selectedBarangId!,
      lokasiId: _selectedLokasiId!,
      jenis: jenis,
      jumlah: diff.abs(),
      tanggal: DateTime.now(),
      userId: auth.currentUser?.id,
      userName: auth.currentUser?.nama,
      keterangan: auditNote,
    );

    final success = await warehouse.createTransaksi(tx);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      // Also verify critical stock alert after opname adjustment
      final updatedBarang = warehouse.allBarang.where((b) => b.id == barang.id).firstOrNull;
      if (updatedBarang != null &&
          updatedBarang.stokSekarang <= updatedBarang.stokMinimum) {
        await NotificationService.showStockAlertNotification(
          namaBarang: updatedBarang.namaBarang,
          stokSekarang: updatedBarang.stokSekarang,
          stokMinimum: updatedBarang.stokMinimum,
          satuan: updatedBarang.satuan,
          barangId: updatedBarang.id,
          kodeBarang: updatedBarang.kodeBarang,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stock Opname berhasil dicatat ($diffLabel ${barang.satuan})'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(warehouse.errorMessage ?? 'Gagal menyimpan Stock Opname'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final warehouse = context.watch<WarehouseProvider>();

    if (!auth.isAdmin) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Stock Opname (Khusus Admin)')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 48, color: AppColors.danger),
                  const SizedBox(height: 12),
                  const Text(
                    'Akses Terbatas untuk Admin',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Penyesuaian stok fisik (Stock Opname) hanya dapat dilakukan oleh pengguna dengan role ADMIN untuk menjaga integritas audit gudang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Kembali'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final BarangModel? selectedBarang = _selectedBarangId == null
        ? null
        : warehouse.allBarang.where((b) => b.id == _selectedBarangId).firstOrNull;
    final physicalInput = int.tryParse(_fisikController.text.trim());
    final diff = physicalInput != null ? physicalInput - _systemStockAtLocation : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Stock Opname (Audit Admin)'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.accentBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.fact_check_outlined, color: AppColors.primary, size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Gunakan Stock Opname hanya untuk penyesuaian selisih hitung fisik, barang rusak, atau barang hilang. Setiap penyesuaian tercatat permanen dalam riwayat audit.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Barang',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedBarangId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: 'Pilih barang yang diaudit',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    items: warehouse.allBarang.map((b) {
                      return DropdownMenuItem(
                        value: b.id,
                        child: Text(
                          '${b.kodeBarang} - ${b.namaBarang} (Total: ${b.stokSekarang} ${b.satuan})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() => _selectedBarangId = val);
                      _loadLocationStock();
                    },
                    validator: (val) => val == null ? 'Barang wajib dipilih' : null,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Lokasi Rak',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedLokasiId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: 'Pilih lokasi rak yang dihitung',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                    items: warehouse.allLokasi.map((l) {
                      return DropdownMenuItem(
                        value: l.id,
                        child: Text(
                          '${l.kodeLokasi} - ${l.namaLokasi}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() => _selectedLokasiId = val);
                      _loadLocationStock();
                    },
                    validator: (val) => val == null ? 'Lokasi rak wajib dipilih' : null,
                  ),
                  const SizedBox(height: 16),

                  // System stock info card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Stok Sistem di Rak Terpilih:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        _isLoadingLocationStock
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                '$_systemStockAtLocation ${selectedBarang?.satuan ?? "unit"}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    label: 'Stok Fisik Aktual di Rak',
                    hint: 'Masukkan hasil hitung fisik (misal: 12)',
                    controller: _fisikController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    prefixIcon: Icons.calculate_outlined,
                    onChanged: (_) => setState(() {}),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Stok fisik wajib diisi';
                      }
                      final numVal = int.tryParse(val.trim());
                      if (numVal == null || numVal < 0) {
                        return 'Masukkan angka valid >= 0';
                      }
                      return null;
                    },
                  ),

                  if (diff != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: diff == 0
                            ? AppColors.surfaceVariant
                            : diff > 0
                                ? AppColors.successBg
                                : AppColors.warningBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            diff == 0
                                ? Icons.check_circle_outline
                                : diff > 0
                                    ? Icons.add_circle_outline
                                    : Icons.remove_circle_outline,
                            size: 18,
                            color: diff == 0
                                ? AppColors.textSecondary
                                : diff > 0
                                    ? AppColors.successText
                                    : AppColors.warningText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              diff == 0
                                  ? 'Selisih: 0 (Stok fisik sesuai dengan sistem).'
                                  : diff > 0
                                      ? 'Selisih: +$diff ${selectedBarang?.satuan ?? "unit"} (akan dicatat sebagai penyesuaian MASUK).'
                                      : 'Selisih: $diff ${selectedBarang?.satuan ?? "unit"} (akan dicatat sebagai penyesuaian KELUAR).',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: diff == 0
                                    ? AppColors.textPrimary
                                    : diff > 0
                                        ? AppColors.successText
                                        : AppColors.warningText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Text(
                    'Alasan Penyesuaian',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedReason,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.assignment_late_outlined),
                    ),
                    items: _reasonOptions
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedReason = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Catatan Audit Wajib',
                    hint: 'Contoh: 2 unit layar pecah saat pengecekan rak A02',
                    controller: _catatanController,
                    maxLines: 3,
                    prefixIcon: Icons.notes_outlined,
                    validator: (val) {
                      if (val == null || val.trim().length < 5) {
                        return 'Catatan audit wajib diisi (minimal 5 karakter)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _handleSubmit,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.verified_outlined),
                      label: Text(
                        _isSubmitting ? 'Menyimpan Audit...' : 'Simpan Hasil Stock Opname',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
