import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/barang_model.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/custom_text_field.dart';

class BarangFormScreen extends StatefulWidget {
  final BarangModel? barangToEdit;

  const BarangFormScreen({super.key, this.barangToEdit});

  @override
  State<BarangFormScreen> createState() => _BarangFormScreenState();
}

class _BarangFormScreenState extends State<BarangFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _kodeController;
  late final TextEditingController _namaController;
  late final TextEditingController _kategoriController;
  late final TextEditingController _satuanController;
  late final TextEditingController _stokMinController;
  bool _isLoading = false;

  bool get isEdit => widget.barangToEdit != null;

  final List<String> _kategoriSuggestions = [
    'Elektronik',
    'Aksesoris',
    'ATK',
    'Sparepart',
    'Hardware',
    'Packaging',
    'Lainnya',
  ];

  final List<String> _satuanSuggestions = [
    'Unit',
    'Pcs',
    'Box',
    'Rim',
    'Pack',
    'Roll',
    'Set',
  ];

  @override
  void initState() {
    super.initState();
    _kodeController = TextEditingController(text: widget.barangToEdit?.kodeBarang ?? '');
    _namaController = TextEditingController(text: widget.barangToEdit?.namaBarang ?? '');
    _kategoriController = TextEditingController(text: widget.barangToEdit?.kategori ?? 'Elektronik');
    _satuanController = TextEditingController(text: widget.barangToEdit?.satuan ?? 'Unit');
    _stokMinController = TextEditingController(text: (widget.barangToEdit?.stokMinimum ?? 5).toString());
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _kategoriController.dispose();
    _satuanController.dispose();
    _stokMinController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final warehouse = Provider.of<WarehouseProvider>(context, listen: false);

    final stokMin = int.tryParse(_stokMinController.text.trim()) ?? 0;
    if (stokMin < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok minimum tidak boleh bernilai negatif!'),
          backgroundColor: AppColors.danger,
        ),
      );
      setState(() => _isLoading = false);
      return;
    }

    final barang = BarangModel(
      id: widget.barangToEdit?.id ?? '',
      kodeBarang: _kodeController.text.trim().toUpperCase(),
      namaBarang: _namaController.text.trim(),
      kategori: _kategoriController.text.trim(),
      satuan: _satuanController.text.trim(),
      stokMinimum: stokMin,
      stokSekarang: widget.barangToEdit?.stokSekarang ?? 0,
      totalMasuk: widget.barangToEdit?.totalMasuk ?? 0,
      totalKeluar: widget.barangToEdit?.totalKeluar ?? 0,
    );

    final success = await warehouse.saveBarang(barang);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Data barang diperbarui!' : 'Barang baru berhasil ditambahkan!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(warehouse.errorMessage ?? 'Gagal menyimpan barang'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Barang' : 'Tambah Barang Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Notice: Stock is calculated via transactions!
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accentBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 20, color: AppColors.accent),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Aturan Sistem: Angka stok tidak diedit manual di sini. Stok dihitung otomatis dari transaksi Masuk dan Keluar.',
                        style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Kode Barang
              CustomTextField(
                controller: _kodeController,
                label: 'Kode Barang',
                hint: 'contoh: BRG-009',
                prefixIcon: Icons.qr_code_2,
                textCapitalization: TextCapitalization.characters,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Kode barang wajib diisi';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Nama Barang
              CustomTextField(
                controller: _namaController,
                label: 'Nama Barang',
                hint: 'contoh: Wireless Keyboard RGB',
                prefixIcon: Icons.inventory_2_outlined,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Nama barang wajib diisi';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Kategori Dropdown / Autocomplete
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _kategoriSuggestions.contains(_kategoriController.text)
                        ? _kategoriController.text
                        : _kategoriSuggestions.first,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.category_outlined, size: 20),
                    ),
                    items: _kategoriSuggestions.map((cat) {
                      return DropdownMenuItem(value: cat, child: Text(cat));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _kategoriController.text = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Satuan
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Satuan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _satuanSuggestions.contains(_satuanController.text)
                        ? _satuanController.text
                        : _satuanSuggestions.first,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.straighten_outlined, size: 20),
                    ),
                    items: _satuanSuggestions.map((sat) {
                      return DropdownMenuItem(value: sat, child: Text(sat));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _satuanController.text = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Stok Minimum
              CustomTextField(
                controller: _stokMinController,
                label: 'Batas Stok Minimum (Peringatan Restock)',
                hint: '0',
                prefixIcon: Icons.warning_amber_rounded,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Batas minimum wajib diisi';
                  final num = int.tryParse(v);
                  if (num == null || num < 0) return 'Stok minimum tidak boleh negatif';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Save Button
              ElevatedButton(
                onPressed: _isLoading ? null : _handleSave,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(isEdit ? 'Simpan Perubahan' : 'Tambahkan Barang'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
