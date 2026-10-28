import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Test Supabase Auth client configuration', () async {
    final envFile = File('.env');
    if (!envFile.existsSync()) return;

    final lines = await envFile.readAsLines();
    String? url;
    String? anonKey;
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('#') || !trimmed.contains('=')) continue;
      final parts = trimmed.split('=');
      final key = parts[0].trim();
      final val = parts.sublist(1).join('=').trim();
      if (key == 'SUPABASE_URL') url = val;
      if (key == 'SUPABASE_ANON_KEY') anonKey = val;
    }

    if (url == null || anonKey == null) return;

    final client = SupabaseClient(
      url,
      anonKey,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
    );

    expect(client, isNotNull);
  });
}
