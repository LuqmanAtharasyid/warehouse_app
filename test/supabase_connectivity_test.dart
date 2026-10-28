import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Verify Supabase connection and tables', () async {
    final envFile = File('.env');
    expect(envFile.existsSync(), isTrue, reason: '.env file must exist');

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

    print('SUPABASE_URL found: ${url != null && url.isNotEmpty}');
    print('SUPABASE_ANON_KEY found: ${anonKey != null && anonKey.isNotEmpty}');

    expect(url, isNotNull);
    expect(anonKey, isNotNull);

    final client = SupabaseClient(url!, anonKey!);

    // Test querying tables
    try {
      final barang = await client.from('barang').select().limit(5);
      print('Barang count queried: ${barang.length}');
      if (barang.isNotEmpty) {
        print('Sample barang: ${barang.first['nama_barang']} (${barang.first['kode_barang']})');
      }
    } catch (e) {
      print('Query barang error: $e');
    }

    try {
      final lokasi = await client.from('lokasi').select().limit(5);
      print('Lokasi count queried: ${lokasi.length}');
    } catch (e) {
      print('Query lokasi error: $e');
    }

    try {
      final profiles = await client.from('profiles').select().limit(5);
      print('Profiles count queried: ${profiles.length}');
    } catch (e) {
      print('Query profiles error: $e');
    }
  });
}
