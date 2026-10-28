import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/lokasi_model.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/custom_text_field.dart';

class LokasiFormScreen extends StatefulWidget {
  final LokasiModel? lokasiToEdit;

  const LokasiFormScreen({super.key, this.lokasiToEdit});

  @override
  State<LokasiFormScreen> createState() => _LokasiFormScreenState();
}

class _LokasiFormScreenState extends State<LokasiFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _kodeController;
  late final TextEditingController _namaController;
  late final TextEditingController _keteranganController;
  bool _isLoading = false;

  bool get isEdit => widget.lokasiToEdit != null;

  @override
  void initState() {
    super.initState();
    _kodeController = TextEditingController(text: widget.lokasiToEdit?.kodeLokasi ?? '');
    _namaController = TextEditingController(text: widget.lokasiToEdit?.namaLokasi ?? '');
    _keteranganController = TextEditingController(text: widget.lokasiToEdit?.keterangan ?? '');
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final warehouse = Provider.of<WarehouseProvider>(context, listen: false);

    final lokasi = LokasiModel(
      id: widget.lokasiToEdit?.id ?? '',
      kodeLokasi: _kodeController.text.trim().toUpperCase(),
      namaLokasi: _namaController.text.trim(),
      keterangan: _keteranganController.text.trim().isEmpty ? null : _keteranganController.text.trim(),
    );

    final success = await warehouse.saveLokasi(lokasi);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Data lokasi diperbarui!' : 'Lokasi baru berhasil ditambahkan!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(warehouse.errorMessage ?? 'Gagal menyimpan lokasi'),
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
        title: Text(isEdit ? 'Edit Lokasi' : 'Tambah Lokasi Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Kode Lokasi
              CustomTextField(
                controller: _kodeController,
                label: 'Kode Lokasi Rak',
                hint: 'contoh: RAK-A01, RAK-B02',
                prefixIcon: Icons.qr_code,
                textCapitalization: TextCapitalization.characters,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Kode lokasi wajib diisi';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Nama Lokasi
              CustomTextField(
                controller: _namaController,
                label: 'Nama Lokasi / Area',
                hint: 'contoh: Rak Elektronik Lantai 1',
                prefixIcon: Icons.place_outlined,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Nama lokasi wajib diisi';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Keterangan
              CustomTextField(
                controller: _keteranganController,
                label: 'Keterangan / Deskripsi Area (Opsional)',
                hint: 'catatan detail posisi atau kapasitas rak',
                prefixIcon: Icons.notes_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              // Submit Button
              ElevatedButton(
                onPressed: _isLoading ? null : _handleSave,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(isEdit ? 'Simpan Perubahan' : 'Tambahkan Lokasi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
