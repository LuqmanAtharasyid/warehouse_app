import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Verify check_user_exists and get_email_by_identifier RPC', () async {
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

    final client = SupabaseClient(url, anonKey);

    // Test with non-existent user
    final nonExistent = await client.rpc(
      'check_user_exists',
      params: {'p_identifier': 'nonexistent_user_99999@warehouse.test'},
    );
    expect(nonExistent, isFalse);

    // Test with admin user
    final exists = await client.rpc(
      'check_user_exists',
      params: {'p_identifier': 'admin@warehouse.com'},
    );
    expect(exists, isTrue);

    // Test resolving email by username 'admin'
    final resolvedEmail = await client.rpc(
      'get_email_by_identifier',
      params: {'p_identifier': 'admin'},
    );
    expect(resolvedEmail, 'admin@warehouse.com');
  });
}
