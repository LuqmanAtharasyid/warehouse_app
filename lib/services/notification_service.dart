import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/barang_model.dart';

/// Service for managing local device notifications, specifically for
/// warehouse stock alerts (low stock warning & out-of-stock critical alerts).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String channelId = 'warehouse_stock_alerts';
  static const String channelName = 'Peringatan Stok Gudang';
  static const String channelDescription =
      'Notifikasi penting saat persediaan stok barang mencapai atau di bawah batas minimum';

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Custom notification tap handler callback (e.g. navigation to item detail)
  static void Function(String? payload)? onNotificationTapped;

  /// Payload captured when the app was cold-started by tapping a notification.
  static String? pendingLaunchPayload;

  static String? consumePendingLaunchPayload() {
    final payload = pendingLaunchPayload;
    pendingLaunchPayload = null;
    return payload;
  }

  /// Initialize the notification plugin with platform configurations.
  static Future<void> initialize() async {
    await instance._init();
  }

  Future<void> _init() async {
    if (_isInitialized) return;
    if (kIsWeb) {
      _isInitialized = true;
      debugPrint('[NotificationService] Web environment detected; local notifications skipped.');
      return;
    }
    try {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings darwinSettings =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const LinuxInitializationSettings linuxSettings =
          LinuxInitializationSettings(defaultActionName: 'Open notification');

      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
        linux: linuxSettings,
      );
      await _notificationsPlugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint(
            '[NotificationService] Notification tapped payload: ${response.payload}',
          );
          if (onNotificationTapped != null) {
            onNotificationTapped!(response.payload);
          } else if (response.payload != null && response.payload!.isNotEmpty) {
            pendingLaunchPayload = response.payload;
          }
        },
      );

      final launchDetails =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final launchPayload = launchDetails?.notificationResponse?.payload;
        if (launchPayload != null && launchPayload.isNotEmpty) {
          pendingLaunchPayload = launchPayload;
        }
      }

      // Create Android Notification Channel & Request runtime permissions (Android 13+)
      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          const AndroidNotificationChannel channel = AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.max,
            enableVibration: true,
            enableLights: true,
            playSound: true,
          );
          await androidPlugin.createNotificationChannel(channel);
          await androidPlugin.requestNotificationsPermission();
        }
      }

      _isInitialized = true;
      debugPrint('[NotificationService] Local notifications initialized successfully');
    } catch (e) {
      debugPrint('[NotificationService] Initialization error (safe fallback): $e');
    }
  }

  /// Displays a critical or warning stock notification for a specific item.
  static Future<void> showStockAlertNotification({
    required String namaBarang,
    required int stokSekarang,
    required int stokMinimum,
    required String satuan,
    String? barangId,
    String? kodeBarang,
  }) async {
    await instance._showStockAlert(
      namaBarang: namaBarang,
      stokSekarang: stokSekarang,
      stokMinimum: stokMinimum,
      satuan: satuan,
      barangId: barangId,
      kodeBarang: kodeBarang,
    );
  }

  Future<void> _showStockAlert({
    required String namaBarang,
    required int stokSekarang,
    required int stokMinimum,
    required String satuan,
    String? barangId,
    String? kodeBarang,
  }) async {
    try {
      if (kIsWeb) return;
      if (!_isInitialized) {
        await _init();
      }
      final bool isHabis = stokSekarang <= 0;
      final String codePrefix =
          kodeBarang != null && kodeBarang.isNotEmpty ? '[$kodeBarang] ' : '';

      final String title = isHabis
          ? '🚨 STOK HABIS: $codePrefix$namaBarang'
          : '⚠️ PERINGATAN STOK: $codePrefix$namaBarang';

      final String body = isHabis
          ? 'Stok barang $namaBarang saat ini HABIS (0 $satuan). Harap segera lakukan pengadaan / restock!'
          : 'Sisa stok $namaBarang hanya $stokSekarang $satuan (Batas minimum: $stokMinimum $satuan). Harap pantau ketersediaan.';

      final notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.max,
          priority: Priority.max,
          visibility: NotificationVisibility.public,
          onlyAlertOnce: false,
          enableLights: true,
          ticker: 'Peringatan Stok Gudang',
          styleInformation: BigTextStyleInformation(body),
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      // Generate a stable positive 31-bit integer notification ID
      final int notificationId =
          ((barangId ?? namaBarang).hashCode.abs()) % 100000;
      await _notificationsPlugin.show(
        id: notificationId,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: barangId ?? namaBarang,
      );
    } catch (e) {
      debugPrint('[NotificationService] Failed to show stock notification: $e');
    }
  }

  /// Checks a collection of goods and triggers alerts for all items with stock <= minimum.
  /// Returns the number of triggered alerts.
  static Future<int> checkAndTriggerStockAlerts(List<BarangModel> items) async {
    int triggeredCount = 0;
    for (final item in items) {
      if (item.stokSekarang <= item.stokMinimum) {
        await showStockAlertNotification(
          namaBarang: item.namaBarang,
          stokSekarang: item.stokSekarang,
          stokMinimum: item.stokMinimum,
          satuan: item.satuan,
          barangId: item.id,
          kodeBarang: item.kodeBarang,
        );
        triggeredCount++;
      }
    }
    return triggeredCount;
  }
}
