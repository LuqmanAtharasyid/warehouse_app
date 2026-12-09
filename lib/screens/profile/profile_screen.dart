import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../services/notification_service.dart';
import '../../services/supabase_service.dart';
import '../../widgets/status_badge.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _showConfigDialog() {
    final urlController = TextEditingController(text: AppConfig.supabaseUrl);
    final keyController = TextEditingController(text: AppConfig.supabaseAnonKey);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfigurasi Supabase'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan Project URL dan Anon Key untuk menghubungkan langsung ke project cloud Supabase Anda:',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: urlController,
                decoration: const InputDecoration(
                  labelText: 'SUPABASE_URL',
                  hintText: 'https://xxx.supabase.co',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: keyController,
                decoration: const InputDecoration(
                  labelText: 'SUPABASE_ANON_KEY',
                  hintText: 'eyJhbGciOi...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await SupabaseService.reconfigure(
                urlController.text.trim(),
                keyController.text.trim(),
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Konfigurasi Supabase diperbarui!'
                          : 'Gagal menghubungkan. Format URL/Key mungkin belum valid.',
                    ),
                    backgroundColor: success ? AppColors.success : AppColors.danger,
                  ),
                );
                setState(() {});
              }
            },
            child: const Text('Simpan & Sambungkan'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text('Apakah Anda yakin ingin keluar dari sesi aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      await auth.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Profil & Pengaturan'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // User Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, size: 48, color: AppColors.primary),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.nama ?? 'Petugas Gudang',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? 'user@warehouse.com',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  StatusBadge.role(role: user?.role ?? 'PETUGAS'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Prototype Role Switcher
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pengaturan Role Prototype',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ubah role secara langsung untuk menguji perbedaan hak akses ADMIN vs PETUGAS:',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            auth.switchRole('ADMIN');
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Beralih ke mode ADMIN (Akses Penuh Master Data)'), duration: Duration(seconds: 1)),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: auth.isAdmin ? AppColors.accentBg : Colors.transparent,
                            side: BorderSide(color: auth.isAdmin ? AppColors.primary : AppColors.border),
                          ),
                          child: const Text('Mode Admin'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            auth.switchRole('PETUGAS');
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Beralih ke mode PETUGAS (Transaksi & Riwayat)'), duration: Duration(seconds: 1)),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: !auth.isAdmin ? AppColors.accentBg : Colors.transparent,
                            side: BorderSide(color: !auth.isAdmin ? AppColors.primary : AppColors.border),
                          ),
                          child: const Text('Mode Petugas'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Backend Status Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Status Backend & Database',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: SupabaseService.isInitialized ? AppColors.successBg : AppColors.warningBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          SupabaseService.isInitialized ? 'ONLINE CLOUD' : 'LOCAL DEMO SEED',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: SupabaseService.isInitialized ? AppColors.successText : AppColors.warningText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    SupabaseService.isInitialized
                        ? 'Terhubung ke: ${AppConfig.supabaseUrl}'
                        : 'Menggunakan data demo lokal terstandar (Supabase URL belum dimasukkan di .env).',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _showConfigDialog,
                    icon: const Icon(Icons.settings_outlined, size: 16),
                    label: const Text('Atur Kredensial Supabase', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Notification Card (Fitur 5)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Peringatan Stok Kritis (Notifikasi)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'AKTIF',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.successText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Notifikasi lokal otomatis muncul saat stok barang mencapai atau di bawah batas minimum.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await NotificationService.showStockAlertNotification(
                              namaBarang: 'Baut Hex M8 (Contoh)',
                              stokSekarang: 2,
                              stokMinimum: 10,
                              satuan: 'PCS',
                              kodeBarang: 'TEST-001',
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Notifikasi contoh berhasil dikirim! Cek panel notifikasi HP.'),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.notifications_active_outlined, size: 16),
                          label: const Text('Tes Notif', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final warehouse = context.read<WarehouseProvider>();
                            final count = await warehouse.checkAllCriticalStockAlerts();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    count > 0
                                        ? 'Terkirim $count notifikasi peringatan stok!'
                                        : 'Semua barang dalam kondisi stok aman.',
                                  ),
                                  backgroundColor: count > 0 ? AppColors.warning : AppColors.success,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.rule_folder_outlined, size: 16),
                          label: const Text('Scan Semua', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Logout Button
            ElevatedButton.icon(
              onPressed: _handleLogout,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Keluar dari Akun (Logout)'),
            ),
            const SizedBox(height: 16),

            // App Version Info
            Text(
              'StokOi v1.0.0 (Build 1) • ${kIsWeb ? "Web Manajerial" : "Android Mobile"}',
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
