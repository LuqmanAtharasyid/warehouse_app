import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/app_config.dart';

class SupabaseService {
  static SupabaseClient? _client;
  static bool _initialized = false;

  static SupabaseClient? get client => _client;
  static bool get isInitialized => _initialized && _client != null;

  static Future<bool> initialize() async {
    if (!AppConfig.isConfigured) {
      debugPrint('[SupabaseService] AppConfig is not yet configured with valid Supabase URL & Key. Operating in local demo/mock mode.');
      _initialized = false;
      return false;
    }

    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
        authOptions: FlutterAuthClientOptions(
          authFlowType: kIsWeb ? AuthFlowType.implicit : AuthFlowType.pkce,
        ),
      );
      _client = Supabase.instance.client;
      _initialized = true;
      debugPrint('[SupabaseService] Successfully connected to Supabase: ${AppConfig.supabaseUrl}');
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] Initialization failed: $e. Operating in fallback mode.');
      _initialized = false;
      return false;
    }
  }

  static Future<bool> reconfigure(String url, String publishableKey) async {
    try {
      AppConfig.updateConfig(url, publishableKey);
      await Supabase.initialize(
        url: url,
        publishableKey: publishableKey,
        authOptions: FlutterAuthClientOptions(
          authFlowType: kIsWeb ? AuthFlowType.implicit : AuthFlowType.pkce,
        ),
      );
      _client = Supabase.instance.client;
      _initialized = true;
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] Reconfiguration failed: $e');
      return false;
    }
  }
}
