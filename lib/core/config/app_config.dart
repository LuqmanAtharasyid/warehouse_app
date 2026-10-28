import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String? _supabaseUrl;
  static String? _supabaseAnonKey;
  static String? _googleWebClientId;

  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: ".env");
      _supabaseUrl = dotenv.env['SUPABASE_URL']?.trim();
      _supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();
      _googleWebClientId = dotenv.env['GOOGLE_WEB_CLIENT_ID']?.trim();
    } catch (_) {
      // .env file might be empty or missing; fallback gracefully
      _supabaseUrl = null;
      _supabaseAnonKey = null;
      _googleWebClientId = null;
    }
  }

  static String get supabaseUrl => _supabaseUrl ?? '';
  static String get supabaseAnonKey => _supabaseAnonKey ?? '';
  static String get googleWebClientId => _googleWebClientId ?? '';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      supabaseUrl.startsWith('http');

  static bool get isGoogleConfigured =>
      googleWebClientId.isNotEmpty &&
      !googleWebClientId.contains('your-google-web-client-id');

  static void updateConfig(String url, String key, {String? googleWebClientId}) {
    _supabaseUrl = url.trim();
    _supabaseAnonKey = key.trim();
    if (googleWebClientId != null) {
      _googleWebClientId = googleWebClientId.trim();
    }
  }
}
