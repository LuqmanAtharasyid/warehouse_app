import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/constants/app_theme.dart';
import 'providers/ai_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/warehouse_provider.dart';
import 'screens/barang/barang_detail_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'services/supabase_service.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize environment configuration (.env)
  await AppConfig.initialize();

  // 2. Initialize Supabase if configured
  await SupabaseService.initialize();

  // 3. Initialize Indonesian locale date formatting
  await initializeDateFormatting('id_ID', null);

  // 4. Initialize Local Notifications & wire tap navigation
  await NotificationService.initialize();
  NotificationService.onNotificationTapped = (payload) {
    if (payload == null || payload.isEmpty) return;
    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) {
      NotificationService.pendingLaunchPayload = payload;
      return;
    }
    navigator.push(
      MaterialPageRoute(
        builder: (_) => BarangDetailScreen(barangId: payload),
      ),
    );
  };

  runApp(const WarehouseApp());
}

class WarehouseApp extends StatelessWidget {
  const WarehouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => WarehouseProvider()),
        ChangeNotifierProvider(create: (_) => AIProvider()),
      ],
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        title: 'StokOi',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
