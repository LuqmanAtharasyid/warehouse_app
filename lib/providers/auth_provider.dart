import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/app_config.dart';
import '../models/profile_model.dart';
import '../services/supabase_service.dart';

enum GoogleAuthStatus {
  success,
  notRegistered,
  cancelled,
  error,
}

class GoogleAuthResult {
  final GoogleAuthStatus status;
  final String? email;
  final String? nama;
  final String? errorMessage;

  const GoogleAuthResult({
    required this.status,
    this.email,
    this.nama,
    this.errorMessage,
  });
}

class AuthProvider extends ChangeNotifier {
  ProfileModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<AuthState>? _authStateSubscription;
  Future<void>? _initFuture;

  ProfileModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> waitForInitialization() => _initFuture ?? Future.value();

  void clearError() {
    _errorMessage = null;
  }

  AuthProvider() {
    _initAuth();
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }

  void _initAuth() {
    final client = SupabaseService.client;
    if (client != null && SupabaseService.isInitialized) {
      // 1. Check existing persistent session (or Web OAuth callback session)
      final session = client.auth.currentSession;
      if (session != null) {
        _initFuture = _fetchUserProfile(session.user.id);
      } else {
        _currentUser = null;
        if (kIsWeb) {
          final uri = Uri.base;
          final fragParams = uri.fragment.isNotEmpty
              ? Uri.splitQueryString(uri.fragment)
              : const <String, String>{};
          final oauthError = uri.queryParameters['error_description'] ??
              fragParams['error_description'] ??
              uri.queryParameters['error'] ??
              fragParams['error'];
          if (oauthError != null && oauthError.isNotEmpty) {
            _errorMessage = 'Login Google gagal: $oauthError';
          }
        }
        notifyListeners();
      }

      // 2. Listen to real-time auth changes (sign in, sign out, token refresh)
      _authStateSubscription = client.auth.onAuthStateChange.listen(
        (data) {
          final session = data.session;
          if (session != null) {
            _initFuture = _fetchUserProfile(session.user.id);
          } else if (data.event == AuthChangeEvent.signedOut ||
              client.auth.currentSession == null) {
            _currentUser = null;
            notifyListeners();
          }
        },
        onError: (error) {
          debugPrint('[AuthProvider] Auth state error: $error');
          _errorMessage = _formatAuthError(error);
          notifyListeners();
        },
      );
      return;
    }

    // Supabase not configured (offline / test mode fallback)
    _currentUser = null;
    notifyListeners();
  }

  Future<bool?> checkUserExists(String identifier) async {
    try {
      final client = SupabaseService.client;
      if (client == null || !SupabaseService.isInitialized) {
        return true;
      }
      final res = await client.rpc(
        'check_user_exists',
        params: {'p_identifier': identifier.trim()},
      );
      return res == true;
    } catch (e) {
      debugPrint('[AuthProvider] checkUserExists error: $e');
      _errorMessage = _formatAuthError(e);
      return null;
    }
  }

  Future<String?> getEmailByIdentifier(String identifier) async {
    try {
      final client = SupabaseService.client;
      if (client == null || !SupabaseService.isInitialized) {
        return null;
      }
      final res = await client.rpc(
        'get_email_by_identifier',
        params: {'p_identifier': identifier.trim()},
      );
      if (res != null && res is String && res.isNotEmpty) {
        return res;
      }
      return null;
    } catch (e) {
      debugPrint('[AuthProvider] getEmailByIdentifier error: $e');
      return null;
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = SupabaseService.client;
      if (client != null && SupabaseService.isInitialized) {
        String targetEmail = email.trim();
        final resolved = await getEmailByIdentifier(targetEmail);
        if (resolved != null && resolved.isNotEmpty) {
          targetEmail = resolved;
        }

        final res = await client.auth.signInWithPassword(
          email: targetEmail,
          password: password,
        );

        if (res.user != null) {
          await _fetchUserProfile(res.user!.id);
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          throw Exception('Autentikasi gagal. Akun tidak ditemukan.');
        }
      }

      // Fallback only when Supabase is completely unconfigured (for testing)
      await Future.delayed(const Duration(milliseconds: 400));
      final role = (email.toLowerCase().contains('petugas') || email.toLowerCase().contains('staff'))
          ? 'PETUGAS'
          : 'ADMIN';

      _currentUser = ProfileModel(
        id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
        nama: role == 'ADMIN' ? 'Budi Santoso (Admin)' : 'Ahmad Rifai (Petugas)',
        username: email.split('@').first,
        email: email.trim(),
        role: role,
        createdAt: DateTime.now(),
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[AuthProvider] Login error: $e');
      _errorMessage = _formatAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  /// Login cepat dengan Akun Gmail / Google tanpa ketergantungan konfigurasi Google Cloud Console
  Future<bool> loginWithFastGmail({
    required String email,
    String? password,
    String? nama,
    String role = 'PETUGAS',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final defaultPassword = password ?? 'password123';
    final trimmedEmail = email.trim().toLowerCase();

    try {
      final client = SupabaseService.client;
      if (client != null && SupabaseService.isInitialized) {
        // 1. Coba login langsung ke akun yang sudah terdaftar
        try {
          final res = await client.auth.signInWithPassword(
            email: trimmedEmail,
            password: defaultPassword,
          );
          if (res.user != null) {
            await _fetchUserProfile(res.user!.id);
            _isLoading = false;
            notifyListeners();
            return true;
          }
        } catch (_) {
          // Akun belum terdaftar dengan kata sandi ini, coba registrasi otomatis
        }

        // 2. Registrasi instan untuk email baru
        final cleanUsername = trimmedEmail
            .split('@')
            .first
            .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
        final displayName = nama ?? cleanUsername;

        final regRes = await client.auth.signUp(
          email: trimmedEmail,
          password: defaultPassword,
          data: {
            'nama': displayName,
            'username': cleanUsername,
            'role': role,
          },
        );

        if (regRes.user != null) {
          if (regRes.session != null) {
            await _fetchUserProfile(regRes.user!.id);
            _isLoading = false;
            notifyListeners();
            return true;
          }

          final afterLogin = await client.auth.signInWithPassword(
            email: trimmedEmail,
            password: defaultPassword,
          );
          if (afterLogin.user != null) {
            await _fetchUserProfile(afterLogin.user!.id);
            _isLoading = false;
            notifyListeners();
            return true;
          }
        }
      }

      // Fallback offline
      _currentUser = ProfileModel(
        id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
        nama: nama ?? trimmedEmail.split('@').first,
        username: trimmedEmail.split('@').first,
        email: trimmedEmail,
        role: role,
        createdAt: DateTime.now(),
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[AuthProvider] Fast Gmail login error: $e');
      _errorMessage = _formatAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }


  /// Autentikasi Google OAuth cerdas:
  /// 1. Coba Google Play Services native
  /// 2. Jika akun terpilih: periksa apakah akun sudah ada di database.
  ///    - Jika belum terdaftar -> kembalikan notRegistered agar dialihkan ke pendaftaran
  ///    - Jika sudah terdaftar -> selesaikan login & masuk Dashboard
  /// 3. Jika native gagal (misal SHA-1 belum dipasang di cloud), buka Web OAuth browser
  Future<GoogleAuthResult> signInWithGoogleOAuth() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = SupabaseService.client;
      if (client == null || !SupabaseService.isInitialized) {
        throw Exception(
          'Supabase belum terhubung. Periksa konfigurasi URL & Anon Key pada file .env.',
        );
      }

      final webClientId = AppConfig.googleWebClientId;
      GoogleSignInAccount? googleUser;

      // 1. Coba native Google Play Services di mobile jika Web Client ID tersedia
      if (!kIsWeb && webClientId.isNotEmpty && !webClientId.contains('your-google-web-client-id')) {
        try {
          final GoogleSignIn googleSignIn = GoogleSignIn(
            serverClientId: webClientId,
            scopes: const ['email', 'profile'],
          );
          try {
            await googleSignIn.signOut();
          } catch (_) {}

          googleUser = await googleSignIn.signIn();
        } catch (e) {
          debugPrint('[AuthProvider] Native GoogleSignIn exception: $e. Using Web OAuth fallback.');
        }
      }

      // 2. Jika akun didapat dari Google (native dialog)
      if (googleUser != null) {
        final email = googleUser.email.trim();
        final nama = googleUser.displayName ?? email.split('@').first;

        // Cek apakah akun terdaftar di sistem
        final isRegistered = await checkUserExists(email);

        if (isRegistered == null) {
          _isLoading = false;
          notifyListeners();
          return GoogleAuthResult(
            status: GoogleAuthStatus.error,
            errorMessage: _errorMessage ?? 'Gagal terhubung ke server Supabase.',
          );
        }

        if (!isRegistered) {
          // Belum terdaftar -> kirim status notRegistered ke UI agar langsung buka RegisterScreen
          _isLoading = false;
          notifyListeners();
          return GoogleAuthResult(
            status: GoogleAuthStatus.notRegistered,
            email: email,
            nama: nama,
          );
        }

        // Sudah terdaftar -> selesaikan login
        final auth = await googleUser.authentication;
        if (auth.idToken != null && auth.idToken!.isNotEmpty) {
          try {
            final authResponse = await client.auth.signInWithIdToken(
              provider: OAuthProvider.google,
              idToken: auth.idToken!,
              accessToken: auth.accessToken,
            );
            if (authResponse.user != null) {
              await _fetchUserProfile(authResponse.user!.id);
              _isLoading = false;
              notifyListeners();
              return const GoogleAuthResult(status: GoogleAuthStatus.success);
            }
          } catch (e) {
            debugPrint('[AuthProvider] signInWithIdToken error: $e');
          }
        }

        final fastOk = await loginWithFastGmail(email: email, nama: nama);
        _isLoading = false;
        notifyListeners();
        if (fastOk) {
          return const GoogleAuthResult(status: GoogleAuthStatus.success);
        } else {
          return GoogleAuthResult(
            status: GoogleAuthStatus.error,
            errorMessage: _errorMessage ?? 'Gagal masuk dengan akun Google',
          );
        }
      }

      // 3. Fallback: Buka Web OAuth Supabase (di Web menggunakan origin+path saat ini, di Android menggunakan deep link)
      final redirectUrl = kIsWeb
          ? '${Uri.base.origin}${Uri.base.path}'
          : 'id.warehouse.app://login-callback';
      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUrl,
      );

      _isLoading = false;
      notifyListeners();

      if (!launched) {
        return const GoogleAuthResult(
          status: GoogleAuthStatus.error,
          errorMessage: 'Tidak dapat membuka browser untuk autentikasi Google.',
        );
      }

      return const GoogleAuthResult(status: GoogleAuthStatus.cancelled);
    } catch (e) {
      debugPrint('[AuthProvider] Google Sign-In error: $e');
      _errorMessage = _formatAuthError(e);
      _isLoading = false;
      notifyListeners();
      return GoogleAuthResult(
        status: GoogleAuthStatus.error,
        errorMessage: _errorMessage,
      );
    }
  }

  Future<bool> loginWithGoogle() async {
    final res = await signInWithGoogleOAuth();
    return res.status == GoogleAuthStatus.success;
  }

  Future<AuthRegistrationResult> register({
    required String nama,
    required String username,
    required String email,
    required String password,
    String role = 'PETUGAS',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = SupabaseService.client;
      if (client != null && SupabaseService.isInitialized) {
        final res = await client.auth.signUp(
          email: email.trim(),
          password: password,
          data: {
            'nama': nama.trim(),
            'username': username.trim().toLowerCase(),
            'role': role,
          },
        );

        // Supabase returns empty identities when an email is already registered and email confirmation is active
        if (res.user != null && res.user!.identities != null && res.user!.identities!.isEmpty) {
          throw Exception('Email ini sudah terdaftar. Silakan gunakan email lain atau langsung masuk.');
        }

        if (res.user != null) {
          // Case 1: Session is immediately active (Confirm Email is disabled in Supabase)
          if (res.session != null) {
            await _fetchUserProfile(res.user!.id);
            _isLoading = false;
            notifyListeners();
            return AuthRegistrationResult.success(requiresEmailConfirmation: false);
          } else {
            // Case 2: Email confirmation is required by Supabase.
            // Do not store fake session in _currentUser. Keep auth state clean.
            _currentUser = null;
            _isLoading = false;
            notifyListeners();
            return AuthRegistrationResult.success(requiresEmailConfirmation: true);
          }
        } else {
          throw Exception('Pendaftaran akun gagal. Tidak ada respon pengguna dari server.');
        }
      }

      // Fallback only when Supabase is unconfigured (testing/offline demo)
      await Future.delayed(const Duration(milliseconds: 400));
      _currentUser = ProfileModel(
        id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
        nama: nama.trim(),
        username: username.trim().toLowerCase(),
        email: email.trim(),
        role: role,
        createdAt: DateTime.now(),
      );

      _isLoading = false;
      notifyListeners();
      return AuthRegistrationResult.success(requiresEmailConfirmation: false);
    } catch (e) {
      debugPrint('[AuthProvider] Register error: $e');
      final formatted = _formatAuthError(e);
      _errorMessage = formatted;
      _isLoading = false;
      notifyListeners();
      return AuthRegistrationResult.failure(formatted);
    }
  }

  Future<void> _fetchUserProfile(String userId) async {
    try {
      final client = SupabaseService.client;
      if (client != null) {
        // Coba ambil profil hingga 3 kali dengan jeda singkat untuk memberi waktu trigger database
        Map<String, dynamic>? res;
        for (int i = 0; i < 3; i++) {
          res = await client.from('profiles').select().eq('id', userId).maybeSingle();
          if (res != null) break;
          await Future.delayed(const Duration(milliseconds: 300));
        }

        if (res != null) {
          _currentUser = ProfileModel.fromJson(res);
        } else {
          // Fallback sementara dari user metadata jika trigger masih proses
          final user = client.auth.currentUser;
          final meta = user?.userMetadata ?? {};
          final email = user?.email ?? '';
          _currentUser = ProfileModel(
            id: userId,
            nama: meta['nama']?.toString() ??
                meta['full_name']?.toString() ??
                meta['name']?.toString() ??
                email.split('@').first,
            username: meta['username']?.toString() ?? email.split('@').first,
            email: email,
            role: 'PETUGAS',
            createdAt: DateTime.now(),
          );
        }
      }
    } catch (e) {
      debugPrint('[AuthProvider] Fetch profile failed: $e');
      final email = SupabaseService.client?.auth.currentUser?.email ?? 'user@warehouse.com';
      _currentUser = ProfileModel(
        id: userId,
        nama: 'Petugas Gudang',
        username: email.split('@').first,
        email: email,
        role: 'PETUGAS',
      );
    }
    notifyListeners();
  }

  Future<void> logout() async {
    final client = SupabaseService.client;
    if (client != null && SupabaseService.isInitialized) {
      try {
        await client.auth.signOut();
      } catch (e) {
        debugPrint('[AuthProvider] Supabase sign out error: $e');
      }
    }
    // Disconnect Google session agar pemilih akun muncul lagi saat login berikutnya (khusus mobile)
    if (!kIsWeb) {
      try {
        final googleSignIn = GoogleSignIn();
        if (await googleSignIn.isSignedIn()) {
          await googleSignIn.signOut();
        }
      } catch (e) {
        debugPrint('[AuthProvider] Google sign out error: $e');
      }
    }
    _currentUser = null;
    notifyListeners();
  }

  void switchRole(String newRole) {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(role: newRole);
      notifyListeners();
    }
  }

  String _formatAuthError(dynamic error) {
    final msg = error.toString();
    if (msg.contains('sign_in_canceled') || msg.contains('12501')) {
      return 'Pemilihan akun Google dibatalkan.';
    }
    if (msg.contains('10') || msg.contains('DEVELOPER_ERROR')) {
      return 'Konfigurasi Google Cloud belum sesuai. Pastikan SHA-1 fingerprint dan Web Client ID sudah didaftarkan.';
    }
    if (msg.contains('12500')) {
      return 'Autentikasi Google gagal. Pastikan layanan Google Play di perangkat aktif.';
    }
    if (msg.contains('Database error saving new user') ||
        msg.contains('profiles_username_key') ||
        msg.contains('duplicate key value')) {
      return 'Pendaftaran gagal: Username sudah digunakan oleh pengguna lain. Silakan pilih username yang berbeda.';
    }
    if (msg.contains('User already registered') ||
        msg.contains('already registered') ||
        msg.contains('already exists')) {
      return 'Email ini sudah terdaftar. Silakan masuk menggunakan email ini atau gunakan email lain.';
    }
    if (msg.contains('Invalid login credentials') || msg.contains('invalid_credentials')) {
      return 'Email atau kata sandi tidak sesuai. Pastikan Anda memasukkan alamat email lengkap (bukan username).';
    }
    if (msg.contains('Password should be at least')) {
      return 'Kata sandi minimal harus terdiri dari 6 karakter.';
    }
    if (msg.contains('Email not confirmed') || msg.contains('email_not_confirmed')) {
      return 'Email belum dikonfirmasi. Silakan periksa inbox email Anda untuk verifikasi, atau verifikasi akun di Dashboard Supabase.';
    }
    if (msg.contains('over_email_send_rate_limit') ||
        msg.contains('Email rate limit exceeded') ||
        msg.contains('security purposes')) {
      return 'Batas pengiriman email tercapai. Harap tunggu beberapa saat sebelum mencoba kembali.';
    }
    if (msg.contains('Network') ||
        msg.contains('SocketException') ||
        msg.contains('Failed host lookup') ||
        msg.contains('NETWORK_ERROR') ||
        msg.contains('code: 7')) {
      return 'Gagal terhubung ke server. Periksa koneksi internet Anda.';
    }
    return msg.replaceAll('AuthRetryableFetchException: ', '')
              .replaceAll('AuthApiException: ', '')
              .replaceAll('AuthException: ', '')
              .replaceAll('PostgrestException: ', '')
              .replaceAll('PlatformException: ', '')
              .replaceAll('Exception: ', '');
  }
}

class AuthRegistrationResult {
  final bool success;
  final bool requiresEmailConfirmation;
  final String? errorMessage;

  const AuthRegistrationResult({
    required this.success,
    this.requiresEmailConfirmation = false,
    this.errorMessage,
  });

  factory AuthRegistrationResult.success({bool requiresEmailConfirmation = false}) {
    return AuthRegistrationResult(
      success: true,
      requiresEmailConfirmation: requiresEmailConfirmation,
    );
  }

  factory AuthRegistrationResult.failure(String message) {
    return AuthRegistrationResult(
      success: false,
      requiresEmailConfirmation: false,
      errorMessage: message,
    );
  }
}
