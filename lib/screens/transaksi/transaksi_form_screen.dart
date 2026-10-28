import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaksi_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/custom_text_field.dart';

class TransaksiFormScreen extends StatefulWidget {
  final String jenisDefault; // 'MASUK' or 'KELUAR'
  final String? barangIdDefault;
  final String? lokasiIdDefault;

  const TransaksiFormScreen({
    super.key,
    this.jenisDefault = 'MASUK',
    this.barangIdDefault,
    this.lokasiIdDefault,
  });

  @override
  State<TransaksiFormScreen> createState() => _TransaksiFormScreenState();
}

class _TransaksiFormScreenState extends State<TransaksiFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _jenis;
  String? _selectedBarangId;
  String? _selectedLokasiId;
  final _jumlahController = TextEditingController();
  final _keteranganController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  String? _stockValidationError;

  @override
  void initState() {
    super.initState();
    _jenis = widget.jenisDefault.toUpperCase();
    _selectedBarangId = widget.barangIdDefault;
    _selectedLokasiId = widget.lokasiIdDefault;

    // Set sensible default description
    if (_jenis == 'MASUK') {
      _keteranganController.text = 'Penerimaan barang dari supplier';
    } else {
      _keteranganController.text = 'Pengeluaran untuk kebutuhan pesanan';
    }
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  void _validateStockLive() {
    if (_jenis != 'KELUAR' || _selectedBarangId == null) {
      setState(() => _stockValidationError = null);
      return;
    }

    final warehouse = Provider.of<WarehouseProvider>(context, listen: false);
    final barang = warehouse.allBarang.firstWhere(
      (b) => b.id == _selectedBarangId,
      orElse: () => warehouse.allBarang.first,
    );

    final inputJumlah = int.tryParse(_jumlahController.text.trim()) ?? 0;
    if (inputJumlah > barang.stokSekarang) {
      setState(() {
        _stockValidationError = 'Stok tidak cukup! Stok tersedia hanya ${barang.stokSekarang} ${barang.satuan}.';
      });
    } else {
      setState(() => _stockValidationError = null);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBarangId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih barang terlebih dahulu!'), backgroundColor: AppColors.danger),
      );
      return;
    }

    if (_selectedLokasiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih lokasi rak terlebih dahulu!'), backgroundColor: AppColors.danger),
      );
      return;
    }

    final warehouse = Provider.of<WarehouseProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final jumlah = int.tryParse(_jumlahController.text.trim()) ?? 0;

    if (jumlah <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jumlah harus lebih dari 0!'), backgroundColor: AppColors.danger),
      );
      return;
    }

    // Strict validation for KELUAR (Section J)
    if (_jenis == 'KELUAR') {
      final barang = warehouse.allBarang.firstWhere((b) => b.id == _selectedBarangId);
      if (jumlah > barang.stokSekarang) {
        setState(() {
          _stockValidationError = 'Stok tidak cukup! Tersedia: ${barang.stokSekarang} ${barang.satuan}, diminta: $jumlah.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_stockValidationError!),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    final tx = TransaksiModel(
      id: '',
      barangId: _selectedBarangId!,
      lokasiId: _selectedLokasiId!,
      jenis: _jenis,
      jumlah: jumlah,
      tanggal: _selectedDate,
      userId: auth.currentUser?.id,
      keterangan: _keteranganController.text.trim().isEmpty ? null : _keteranganController.text.trim(),
    );

    final success = await warehouse.createTransaksi(tx);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_jenis == 'MASUK' ? 'Stok masuk berhasil dicatat!' : 'Stok keluar berhasil dicatat!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(warehouse.errorMessage ?? 'Gagal memproses transaksi'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehouse = context.watch<WarehouseProvider>();
    final isMasuk = _jenis == 'MASUK';

    final selectedBarang = _selectedBarangId != null
        ? warehouse.allBarang.cast().firstWhere((b) => b.id == _selectedBarangId, orElse: () => null)
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isMasuk ? 'Catat Stok Masuk' : 'Catat Stok Keluar'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Jenis Selector Toggle
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _jenis = 'MASUK';
                            _validateStockLive();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isMasuk ? AppColors.success : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.arrow_downward,
                                size: 16,
                                color: isMasuk ? Colors.white : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'STOK MASUK (+)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isMasuk ? Colors.white : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _jenis = 'KELUAR';
                            _validateStockLive();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !isMasuk ? AppColors.danger : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.arrow_upward,
                                size: 16,
                                color: !isMasuk ? Colors.white : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'STOK KELUAR (-)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: !isMasuk ? Colors.white : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Pilih Barang
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih Barang',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: warehouse.allBarang.any((b) => b.id == _selectedBarangId) ? _selectedBarangId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.inventory_2_outlined, size: 20),
                      hintText: '-- Pilih Barang --',
                    ),
                    items: warehouse.allBarang.map((b) {
                      return DropdownMenuItem<String>(
                        value: b.id,
                        child: Text(
                          '${b.kodeBarang} - ${b.namaBarang} (Stok: ${b.stokSekarang} ${b.satuan})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedBarangId = val;
                        _validateStockLive();
                      });
                    },
                    validator: (v) => v == null ? 'Wajib memilih barang' : null,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Current Stock Info Card if item selected
              if (selectedBarang != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Stok Tersedia Saat Ini', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          const SizedBox(height: 2),
                          Text(
                            '${selectedBarang.stokSekarang} ${selectedBarang.satuan}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: selectedBarang.isOutOfStock
                                  ? AppColors.danger
                                  : selectedBarang.isLowStock
                                      ? AppColors.warningText
                                      : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Min: ${selectedBarang.stokMinimum}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Pilih Lokasi Rak
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih Lokasi Rak Penyimpanan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: warehouse.allLokasi.any((l) => l.id == _selectedLokasiId) ? _selectedLokasiId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.place_outlined, size: 20),
                      hintText: '-- Pilih Lokasi Rak --',
                    ),
                    items: warehouse.allLokasi.map((l) {
                      return DropdownMenuItem<String>(
                        value: l.id,
                        child: Text(
                          '${l.kodeLokasi} - ${l.namaLokasi}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedLokasiId = val),
                    validator: (v) => v == null ? 'Wajib memilih lokasi rak' : null,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Jumlah Input
              CustomTextField(
                controller: _jumlahController,
                label: 'Jumlah (${selectedBarang?.satuan ?? "Unit"})',
                hint: 'masukkan angka jumlah transaksi',
                prefixIcon: Icons.numbers,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => _validateStockLive(),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Jumlah wajib diisi';
                  final num = int.tryParse(v);
                  if (num == null || num <= 0) return 'Jumlah harus lebih besar dari 0';
                  return null;
                },
              ),

              // Live Stock Validation Alert Banner
              if (_stockValidationError != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, size: 16, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _stockValidationError!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dangerText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Tanggal Transaksi
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tanggal Transaksi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textSecondary),
                          const SizedBox(width: 12),
                          Text(
                            Formatters.dateOnly(_selectedDate),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          const Spacer(),
                          const Text('Ubah', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Keterangan / Referensi
              CustomTextField(
                controller: _keteranganController,
                label: 'Keterangan / Dokumen Referensi',
                hint: isMasuk
                    ? 'contoh: PO Supplier #PO-2026-99'
                    : 'contoh: Pengiriman Cabang Barat #FP-1088',
                prefixIcon: Icons.notes_outlined,
                maxLines: 2,
              ),
              const SizedBox(height: 32),

              // Submit Button
              ElevatedButton(
                onPressed: _isLoading || _stockValidationError != null ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMasuk ? AppColors.success : AppColors.danger,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        isMasuk ? 'Simpan Stok Masuk (+)' : 'Simpan Stok Keluar (-)',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
