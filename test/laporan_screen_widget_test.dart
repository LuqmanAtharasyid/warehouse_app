import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:warehouse_app/models/barang_model.dart';
import 'package:warehouse_app/models/transaksi_model.dart';
import 'package:warehouse_app/models/profile_model.dart';
import 'package:warehouse_app/providers/auth_provider.dart';
import 'package:warehouse_app/providers/warehouse_provider.dart';
import 'package:warehouse_app/screens/laporan/laporan_screen.dart';

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  ProfileModel? get currentUser => ProfileModel(
        id: 'u1',
        email: 'admin@warehouse.com',
        nama: 'Super Admin',
        username: 'admin',
        role: 'ADMIN',
      );

  @override
  bool get isAuthenticated => true;

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockWarehouseProvider extends ChangeNotifier implements WarehouseProvider {
  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  final List<BarangModel> _items = [
    BarangModel(
      id: 'b1',
      kodeBarang: 'BRG-001',
      namaBarang: 'Laptop Gaming Pro',
      kategori: 'Elektronik',
      satuan: 'Unit',
      stokMinimum: 5,
      stokSekarang: 20,
      totalMasuk: 25,
      totalKeluar: 5,
    ),
    BarangModel(
      id: 'b2',
      kodeBarang: 'BRG-002',
      namaBarang: 'Mouse Optical RGB',
      kategori: 'Aksesoris',
      satuan: 'Pcs',
      stokMinimum: 10,
      stokSekarang: 3, // Menipis
      totalMasuk: 15,
      totalKeluar: 12,
    ),
  ];

  final List<TransaksiModel> _transactions = [
    TransaksiModel(
      id: 'tx1',
      barangId: 'b1',
      lokasiId: 'lok1',
      jenis: 'MASUK',
      jumlah: 25,
      tanggal: DateTime.now().subtract(const Duration(days: 2)),
      kodeBarang: 'BRG-001',
      namaBarang: 'Laptop Gaming Pro',
      satuan: 'Unit',
      kodeLokasi: 'RAK-A1',
      namaLokasi: 'Rak Utama A1',
      userName: 'Super Admin',
    ),
  ];

  @override
  List<BarangModel> get allBarang => _items;

  @override
  List<TransaksiModel> get allTransaksi => _transactions;

  @override
  List<String> get kategoriList => ['SEMUA', 'Elektronik', 'Aksesoris'];

  @override
  Future<void> loadAllData() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('LaporanScreen smoke and interaction test', (WidgetTester tester) async {
    final mockAuth = MockAuthProvider();
    final mockWarehouse = MockWarehouseProvider();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: mockAuth),
          ChangeNotifierProvider<WarehouseProvider>.value(value: mockWarehouse),
        ],
        child: const MaterialApp(
          home: LaporanScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Verify AppBar and Tabs
    expect(find.text('Laporan & Ekspor Dokumen'), findsOneWidget);
    expect(find.text('Saldo Stok'), findsOneWidget);
    expect(find.text('Mutasi Transaksi'), findsOneWidget);

    // 2. Verify Tab 1 (Saldo Stok) contents
    expect(find.text('Ringkasan Saldo Stok'), findsOneWidget);
    expect(find.text('Aksi Dokumen Saldo Stok'), findsOneWidget);
    expect(find.text('Cetak / Preview Dokumen PDF'), findsOneWidget);
    expect(find.text('Bagikan PDF'), findsOneWidget);
    expect(find.text('Ekspor CSV'), findsOneWidget);
    expect(find.text('Laptop Gaming Pro'), findsOneWidget);
    expect(find.text('Mouse Optical RGB'), findsOneWidget);

    // 3. Switch to Tab 2 (Mutasi Transaksi)
    await tester.tap(find.text('Mutasi Transaksi'));
    await tester.pumpAndSettle();

    // 4. Verify Tab 2 contents
    expect(find.text('Ringkasan Mutasi Transaksi'), findsOneWidget);
    expect(find.text('Aksi Dokumen Mutasi Transaksi'), findsOneWidget);
    expect(find.text('Rentang Periode'), findsOneWidget);
    expect(find.text('Aktivitas Transaksi (1)'), findsOneWidget);
  });
}
