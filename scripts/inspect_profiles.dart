import 'dart:io';
import 'package:supabase/supabase.dart';

void main() async {
  final envFile = File('.env');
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

  final client = SupabaseClient(url!, anonKey!);

  print('--- Testing public.profiles behavior ---');
  // 1. Check select
  try {
    final res = await client.from('profiles').select();
    print('Select profiles result count: ${res.length}');
    print('Select profiles data: $res');
  } catch (e) {
    print('Select profiles error: $e');
  }

  // 2. Check insert with the registered user ID from previous test
  // User ID from previous test: 53920d3f-86fa-4005-bf4f-3338cd6f8f61
  const existingUserId = '53920d3f-86fa-4005-bf4f-3338cd6f8f61';
  try {
    print('Testing direct insert to public.profiles for $existingUserId...');
    final insertRes = await client.from('profiles').insert({
      'id': existingUserId,
      'nama': 'Test User Profile',
      'username': 'testuser_direct',
      'email': 'petugas_1791964661932@warehouse.com',
      'role': 'PETUGAS',
    }).select();
    print('Insert succeeded: $insertRes');
  } catch (e) {
    print('Insert profiles error: $e');
  }

  // 3. Check upsert with onConflict
  try {
    print('Testing upsert to public.profiles...');
    final upsertRes = await client.from('profiles').upsert({
      'id': existingUserId,
      'nama': 'Test User Profile Updated',
      'username': 'testuser_direct',
      'email': 'petugas_1791964661932@warehouse.com',
      'role': 'PETUGAS',
    }).select();
    print('Upsert succeeded: $upsertRes');
  } catch (e) {
    print('Upsert profiles error: $e');
  }
}
