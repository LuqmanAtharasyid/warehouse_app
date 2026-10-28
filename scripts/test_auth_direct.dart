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


  final client = SupabaseClient(
    url!,
    anonKey!,
    authOptions: const AuthClientOptions(
      authFlowType: AuthFlowType.implicit,
    ),
  );

  final testEmail = 'petugas_${DateTime.now().millisecondsSinceEpoch}@warehouse.com';
  final testPassword = 'Password123!';
  final testNama = 'Petugas Test ${DateTime.now().millisecondsSinceEpoch % 1000}';
  final testUsername = 'petugas_${DateTime.now().millisecondsSinceEpoch % 10000}';

  print('Registering user: $testEmail ($testUsername)...');
  try {
    final authRes = await client.auth.signUp(
      email: testEmail,
      password: testPassword,
      data: {
        'nama': testNama,
        'username': testUsername,
        'role': 'PETUGAS',
      },
    );

    print('User registered successfully!');
    print('User ID: ${authRes.user?.id}');
    print('User Email: ${authRes.user?.email}');
    print('User Metadata: ${authRes.user?.userMetadata}');
    print('Session present: ${authRes.session != null}');

    final userId = authRes.user?.id;
    if (userId != null) {
      await Future.delayed(const Duration(seconds: 2));

      // Query profiles table
      try {
        final profileRes = await client.from('profiles').select().eq('id', userId).maybeSingle();
        print('Query public.profiles with client result: $profileRes');
      } catch (e) {
        print('Query public.profiles error: $e');
      }

      // Now test login with this new user!
      print('Testing signInWithPassword with new user...');
      try {
        final loginRes = await client.auth.signInWithPassword(
          email: testEmail,
          password: testPassword,
        );
        print('Login success! Session user ID: ${loginRes.user?.id}');
        print('Session token: ${loginRes.session?.accessToken != null}');

        // Now query profiles as the authenticated user!
        final authClient = SupabaseClient(
          url,
          anonKey,
          headers: {
            'Authorization': 'Bearer ${loginRes.session?.accessToken}',
          },
        );
        final profileAsAuth = await authClient.from('profiles').select().eq('id', userId).maybeSingle();
        print('Profile queried as AUTHENTICATED user: $profileAsAuth');
      } catch (loginErr) {
        print('Login failed: $loginErr');
      }
    }
  } catch (e) {
    print('signUp exception: $e');
  }
}
