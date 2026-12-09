import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/warehouse_provider.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/google_logo.dart';
import '../dashboard/dashboard_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isGoogleSigningIn = false;
  bool _hasNavigatedToDashboard = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final err = authProvider.errorMessage;
      if (err != null && err.isNotEmpty) {
        authProvider.clearError();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: AppColors.danger,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final identifier = _emailController.text.trim();
    final password = _passwordController.text;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // 1. Cek apakah akun terdaftar di sistem
    final exists = await authProvider.checkUserExists(identifier);
    if (exists == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ??
                'Tidak dapat terhubung ke server Supabase. Pastikan koneksi internet dan database aktif.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    if (!exists) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun belum terdaftar di sistem. Mengalihkan ke pendaftaran...'),
          backgroundColor: AppColors.primary,
          duration: Duration(seconds: 2),
        ),
      );
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      final registeredEmail = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterScreen(
            initialEmail: identifier.contains('@') ? identifier : null,
            initialUsername: !identifier.contains('@') ? identifier : null,
          ),
        ),
      );
      if (registeredEmail != null && registeredEmail.isNotEmpty && mounted) {
        setState(() {
          _emailController.text = registeredEmail;
          _passwordController.clear();
        });
      }
      return;
    }

    // 2. Akun terdaftar -> Lakukan login
    final success = await authProvider.login(
      email: identifier,
      password: password,
    );

    if (!mounted) return;

    if (success) {
      _hasNavigatedToDashboard = true;
      final warehouseProvider = Provider.of<WarehouseProvider>(context, listen: false);
      await warehouseProvider.loadAllData();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Kata sandi salah. Silakan coba lagi.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isGoogleSigningIn = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final result = await authProvider.signInWithGoogleOAuth();
    if (!mounted) return;
    setState(() => _isGoogleSigningIn = false);

    if (result.status == GoogleAuthStatus.success) {
      _hasNavigatedToDashboard = true;
      // Akun terdeteksi -> langsung masuk ke dashboard
      final warehouseProvider = Provider.of<WarehouseProvider>(context, listen: false);
      await warehouseProvider.loadAllData();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    } else if (result.status == GoogleAuthStatus.notRegistered) {
      // Akun belum terdaftar -> otomatis alihkan ke register dengan email terisi
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun Google belum terdaftar di sistem. Mengalihkan ke pendaftaran...'),
          backgroundColor: AppColors.primary,
          duration: Duration(seconds: 2),
        ),
      );
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      final registeredEmail = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterScreen(
            initialEmail: result.email,
            initialNama: result.nama,
          ),
        ),
      );
      if (registeredEmail != null && registeredEmail.isNotEmpty && mounted) {
        setState(() {
          _emailController.text = registeredEmail;
          _passwordController.clear();
        });
      }
    } else if (result.status == GoogleAuthStatus.error && result.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    // Jika user tiba-tiba terotentikasi via OAuth deep link / Web OAuth callback
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? false;
    if (authProvider.isAuthenticated && !_hasNavigatedToDashboard && isCurrentRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _hasNavigatedToDashboard) return;
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
        _hasNavigatedToDashboard = true;
        final warehouseProvider = Provider.of<WarehouseProvider>(context, listen: false);
        warehouseProvider.loadAllData();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo & Header
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.inventory_2_rounded,
                        size: 48,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Selamat Datang',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Masuk ke StokOi — Manajemen Gudang',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Email / Username Field
                  CustomTextField(
                    controller: _emailController,
                    label: 'Email atau Username',
                    hint: 'masukkan email atau username',
                    prefixIcon: Icons.person_outline,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email atau username wajib diisi';
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  // Password Field
                  CustomTextField(
                    controller: _passwordController,
                    label: 'Kata Sandi',
                    hint: 'masukkan kata sandi',
                    prefixIcon: Icons.lock_outline,
                    obscureText: _obscurePassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Kata sandi wajib diisi';
                      if (v.length < 6) return 'Minimal 6 karakter';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Tombol Masuk
                  ElevatedButton(
                    onPressed: (authProvider.isLoading || _isGoogleSigningIn) ? null : _handleLogin,
                    child: authProvider.isLoading && !_isGoogleSigningIn
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Masuk'),
                  ),
                  const SizedBox(height: 16),

                  // Pembatas "atau masuk dengan"
                  const Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.border, thickness: 1)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'atau masuk dengan',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.border, thickness: 1)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Tombol Lanjutkan dengan Google
                  OutlinedButton.icon(
                    onPressed: (authProvider.isLoading || _isGoogleSigningIn) ? null : _handleGoogleLogin,
                    icon: _isGoogleSigningIn
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : const GoogleLogo(size: 20),
                    label: Text(
                      _isGoogleSigningIn
                          ? 'Menghubungkan ke Google...'
                          : 'Lanjutkan dengan Google',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      side: const BorderSide(color: AppColors.border),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Link Daftar Akun Baru
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun? ',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      GestureDetector(
                        onTap: () async {
                          final registeredEmail = await Navigator.push<String>(
                            context,
                            MaterialPageRoute(builder: (_) => const RegisterScreen()),
                          );
                          if (registeredEmail != null && registeredEmail.isNotEmpty && mounted) {
                            setState(() {
                              _emailController.text = registeredEmail;
                              _passwordController.clear();
                            });
                          }
                        },
                        child: const Text(
                          'Daftar Sekarang',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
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
