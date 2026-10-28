import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/barang_model.dart';
import '../models/lokasi_model.dart';
import '../models/transaksi_model.dart';
import '../services/supabase_service.dart';

class WarehouseRepository {
  // In-memory demo data store (used as fallback only when Supabase is not configured)
  final List<BarangModel> _localBarang = [];
  final List<LokasiModel> _localLokasi = [];
  final List<TransaksiModel> _localTransaksi = [];

  WarehouseRepository() {
    _initDemoData();
  }

  bool get _isSupabaseActive =>
      SupabaseService.isInitialized && SupabaseService.client != null;

  void _initDemoData() {
    _localLokasi.addAll([
      LokasiModel(
        id: '11111111-1111-1111-1111-111111111001',
        kodeLokasi: 'RAK-A01',
        namaLokasi: 'Rak Elektronik Utama',
        keterangan: 'Area Lantai 1 - Komponen & Perangkat Utama',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      LokasiModel(
        id: '11111111-1111-1111-1111-111111111002',
        kodeLokasi: 'RAK-A02',
        namaLokasi: 'Rak Elektronik Cadangan',
        keterangan: 'Area Lantai 1 - Display & Monitor',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      LokasiModel(
        id: '11111111-1111-1111-1111-111111111003',
        kodeLokasi: 'RAK-B01',
        namaLokasi: 'Rak Aksesoris PC',
        keterangan: 'Area Lantai 1 - Kabel, Adapter, Hub',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      LokasiModel(
        id: '11111111-1111-1111-1111-111111111004',
        kodeLokasi: 'RAK-B02',
        namaLokasi: 'Rak Peripheral & Gaming',
        keterangan: 'Area Lantai 2 - Keyboard, Mouse, Headset',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      LokasiModel(
        id: '11111111-1111-1111-1111-111111111005',
        kodeLokasi: 'RAK-C01',
        namaLokasi: 'Rak Perlengkapan Kantor & ATK',
        keterangan: 'Area Lantai 2 - Kertas, Tinta, Stationeries',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
    ]);

    _localBarang.addAll([
      BarangModel(
        id: '22222222-2222-2222-2222-222222222001',
        kodeBarang: 'BRG-001',
        namaBarang: 'Keyboard Mechanical RGB TKL',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 10,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BarangModel(
        id: '22222222-2222-2222-2222-222222222002',
        kodeBarang: 'BRG-002',
        namaBarang: 'Mouse Wireless Ergonomis 2.4G',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 15,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BarangModel(
        id: '22222222-2222-2222-2222-222222222003',
        kodeBarang: 'BRG-003',
        namaBarang: 'Monitor 24 Inch IPS 100Hz',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 5,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BarangModel(
        id: '22222222-2222-2222-2222-222222222004',
        kodeBarang: 'BRG-004',
        namaBarang: 'Kabel HDMI 2.0 4K Braided 2M',
        kategori: 'Aksesoris',
        satuan: 'Pcs',
        stokMinimum: 25,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BarangModel(
        id: '22222222-2222-2222-2222-222222222005',
        kodeBarang: 'BRG-005',
        namaBarang: 'USB-C Hub 7-in-1 Dual Display',
        kategori: 'Aksesoris',
        satuan: 'Unit',
        stokMinimum: 10,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BarangModel(
        id: '22222222-2222-2222-2222-222222222006',
        kodeBarang: 'BRG-006',
        namaBarang: 'Kertas HVS A4 80 GSM',
        kategori: 'ATK',
        satuan: 'Rim',
        stokMinimum: 50,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BarangModel(
        id: '22222222-2222-2222-2222-222222222007',
        kodeBarang: 'BRG-007',
        namaBarang: 'Headset Gaming 7.1 Surround',
        kategori: 'Elektronik',
        satuan: 'Unit',
        stokMinimum: 8,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      BarangModel(
        id: '22222222-2222-2222-2222-222222222008',
        kodeBarang: 'BRG-008',
        namaBarang: 'Stand Laptop Aluminium Lipat',
        kategori: 'Aksesoris',
        satuan: 'Unit',
        stokMinimum: 12,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
    ]);

    final now = DateTime.now();
    _localTransaksi.addAll([
      TransaksiModel(
        id: '33333333-3333-3333-3333-333333333001',
        barangId: '22222222-2222-2222-2222-222222222001',
        lokasiId: '11111111-1111-1111-1111-111111111004',
        jenis: 'MASUK',
        jumlah: 50,
        tanggal: now.subtract(const Duration(days: 5)),
        keterangan: 'Penerimaan PO Supplier #PO-2026-001',
        kodeBarang: 'BRG-001',
        namaBarang: 'Keyboard Mechanical RGB TKL',
        satuan: 'Unit',
        kodeLokasi: 'RAK-B02',
        namaLokasi: 'Rak Peripheral & Gaming',
        userName: 'Admin Gudang',
      ),
      TransaksiModel(
        id: '33333333-3333-3333-3333-333333333002',
        barangId: '22222222-2222-2222-2222-222222222001',
        lokasiId: '11111111-1111-1111-1111-111111111004',
        jenis: 'MASUK',
        jumlah: 30,
        tanggal: now.subtract(const Duration(days: 3)),
        keterangan: 'Restock batch #2',
        kodeBarang: 'BRG-001',
        namaBarang: 'Keyboard Mechanical RGB TKL',
        satuan: 'Unit',
        kodeLokasi: 'RAK-B02',
        namaLokasi: 'Rak Peripheral & Gaming',
        userName: 'Admin Gudang',
      ),
      TransaksiModel(
        id: '33333333-3333-3333-3333-333333333003',
        barangId: '22222222-2222-2222-2222-222222222001',
        lokasiId: '11111111-1111-1111-1111-111111111004',
        jenis: 'KELUAR',
        jumlah: 15,
        tanggal: now.subtract(const Duration(days: 1)),
        keterangan: 'Pengiriman pesanan klien Divisi IT',
        kodeBarang: 'BRG-001',
        namaBarang: 'Keyboard Mechanical RGB TKL',
        satuan: 'Unit',
        kodeLokasi: 'RAK-B02',
        namaLokasi: 'Rak Peripheral & Gaming',
        userName: 'Petugas Gudang',
      ),
      TransaksiModel(
        id: '33333333-3333-3333-3333-333333333004',
        barangId: '22222222-2222-2222-2222-222222222001',
        lokasiId: '11111111-1111-1111-1111-111111111004',
        jenis: 'KELUAR',
        jumlah: 10,
        tanggal: now.subtract(const Duration(hours: 2)),
        keterangan: 'Pengeluaran display toko',
        kodeBarang: 'BRG-001',
        namaBarang: 'Keyboard Mechanical RGB TKL',
        satuan: 'Unit',
        kodeLokasi: 'RAK-B02',
        namaLokasi: 'Rak Peripheral & Gaming',
        userName: 'Petugas Gudang',
      ),
    ]);
  }

  // ====================================================
  // BARANG OPERATIONS
  // ====================================================

  /// Fetches items from Supabase View `v_barang_stok` (computing real stock from transactions).
  Future<List<BarangModel>> getBarangList() async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final res = await client.from('v_barang_stok').select().order('nama_barang');
        final list = (res as List).map((e) => BarangModel.fromJson(e)).toList();
        return list;
      } catch (e) {
        debugPrint('[WarehouseRepository] getBarangList error: $e');
        rethrow;
      }
    }

    return _calculateLocalStockForBarang();
  }

  List<BarangModel> _calculateLocalStockForBarang() {
    return _localBarang.map((b) {
      int masuk = 0;
      int keluar = 0;
      for (final t in _localTransaksi) {
        if (t.barangId == b.id) {
          if (t.isMasuk) masuk += t.jumlah;
          if (t.isKeluar) keluar += t.jumlah;
        }
      }
      final current = masuk - keluar;
      return b.copyWith(
        stokSekarang: current,
        totalMasuk: masuk,
        totalKeluar: keluar,
      );
    }).toList();
  }

  Future<BarangModel?> getBarangById(String id) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final res = await client.from('v_barang_stok').select().eq('id', id).maybeSingle();
        if (res == null) return null;
        return BarangModel.fromJson(res);
      } catch (e) {
        debugPrint('[WarehouseRepository] getBarangById error: $e');
        rethrow;
      }
    }

    final list = await getBarangList();
    try {
      return list.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> createBarang(BarangModel barang) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        await client.from('barang').insert(barang.toJson(includeId: false));
        return;
      } catch (e) {
        debugPrint('[WarehouseRepository] createBarang error: $e');
        rethrow;
      }
    }

    final newId = 'brg-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}';
    _localBarang.add(barang.copyWith(
      id: newId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> updateBarang(BarangModel barang) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        await client.from('barang').update(barang.toJson(includeId: false)).eq('id', barang.id);
        return;
      } catch (e) {
        debugPrint('[WarehouseRepository] updateBarang error: $e');
        rethrow;
      }
    }

    final index = _localBarang.indexWhere((b) => b.id == barang.id);
    if (index != -1) {
      _localBarang[index] = barang.copyWith(updatedAt: DateTime.now());
    }
  }

  Future<void> deleteBarang(String id) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final txCount = await client
            .from('stok_transaksi')
            .select('id')
            .eq('barang_id', id)
            .limit(1);
        if ((txCount as List).isNotEmpty) {
          throw Exception('Barang tidak dapat dihapus karena sudah memiliki riwayat transaksi!');
        }
        await client.from('barang').delete().eq('id', id);
        return;
      } catch (e) {
        debugPrint('[WarehouseRepository] deleteBarang error: $e');
        rethrow;
      }
    }

    final hasTx = _localTransaksi.any((t) => t.barangId == id);
    if (hasTx) {
      throw Exception('Barang tidak dapat dihapus karena sudah memiliki riwayat transaksi!');
    }
    _localBarang.removeWhere((b) => b.id == id);
  }

  Future<bool> isKodeBarangExists(String kode, {String? excludeId}) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        var query = client.from('barang').select('id').eq('kode_barang', kode.trim().toUpperCase());
        if (excludeId != null && excludeId.isNotEmpty) {
          query = query.neq('id', excludeId);
        }
        final res = await query;
        return (res as List).isNotEmpty;
      } catch (e) {
        debugPrint('[WarehouseRepository] isKodeBarangExists error: $e');
        rethrow;
      }
    }

    final list = await getBarangList();
    return list.any((b) => b.kodeBarang.toUpperCase() == kode.trim().toUpperCase() && b.id != excludeId);
  }

  // ====================================================
  // LOKASI OPERATIONS
  // ====================================================

  Future<List<LokasiModel>> getLokasiList() async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final res = await client.from('lokasi').select().order('kode_lokasi');
        var list = (res as List).map((e) => LokasiModel.fromJson(e)).toList();

        // If table returned empty (e.g. unauthenticated RLS), load locations from view
        if (list.isEmpty) {
          try {
            final viewRes = await client.from('v_barang_lokasi_stok').select('lokasi_id, kode_lokasi, nama_lokasi');
            final Map<String, LokasiModel> map = {};
            for (final row in (viewRes as List)) {
              final id = row['lokasi_id']?.toString() ?? '';
              if (id.isNotEmpty && !map.containsKey(id)) {
                map[id] = LokasiModel(
                  id: id,
                  kodeLokasi: row['kode_lokasi']?.toString() ?? '',
                  namaLokasi: row['nama_lokasi']?.toString() ?? '',
                );
              }
            }
            if (map.isNotEmpty) {
              list = map.values.toList();
            }
          } catch (_) {}
        }

        // If still empty, use master seed locations
        if (list.isEmpty) {
          list = List<LokasiModel>.from(_localLokasi);
        }

        // Enrich with item count per location from view
        try {
          final stockRes = await client.from('v_barang_lokasi_stok').select('lokasi_id');
          final Map<String, int> counts = {};
          for (final item in (stockRes as List)) {
            final locId = item['lokasi_id']?.toString() ?? '';
            counts[locId] = (counts[locId] ?? 0) + 1;
          }
          return list.map((l) => l.copyWith(totalItem: counts[l.id] ?? l.totalItem)).toList();
        } catch (_) {
          return list;
        }
      } catch (e) {
        debugPrint('[WarehouseRepository] getLokasiList error: $e');
        return _localLokasi;
      }
    }

    return _localLokasi.map((l) {
      final itemIds = _localTransaksi
          .where((t) => t.lokasiId == l.id)
          .map((t) => t.barangId)
          .toSet();
      return l.copyWith(totalItem: itemIds.length);
    }).toList();
  }

  Future<LokasiModel?> getLokasiById(String id) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final res = await client.from('lokasi').select().eq('id', id).maybeSingle();
        if (res == null) return null;
        return LokasiModel.fromJson(res);
      } catch (e) {
        debugPrint('[WarehouseRepository] getLokasiById error: $e');
        rethrow;
      }
    }

    final list = await getLokasiList();
    try {
      return list.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> createLokasi(LokasiModel lokasi) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        await client.from('lokasi').insert(lokasi.toJson(includeId: false));
        return;
      } catch (e) {
        debugPrint('[WarehouseRepository] createLokasi error: $e');
        rethrow;
      }
    }

    final newId = 'lok-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}';
    _localLokasi.add(lokasi.copyWith(
      id: newId,
      createdAt: DateTime.now(),
    ));
  }

  Future<void> updateLokasi(LokasiModel lokasi) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        await client.from('lokasi').update(lokasi.toJson(includeId: false)).eq('id', lokasi.id);
        return;
      } catch (e) {
        debugPrint('[WarehouseRepository] updateLokasi error: $e');
        rethrow;
      }
    }

    final index = _localLokasi.indexWhere((l) => l.id == lokasi.id);
    if (index != -1) {
      _localLokasi[index] = lokasi;
    }
  }

  Future<void> deleteLokasi(String id) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final txCount = await client
            .from('stok_transaksi')
            .select('id')
            .eq('lokasi_id', id)
            .limit(1);
        if ((txCount as List).isNotEmpty) {
          throw Exception('Lokasi tidak dapat dihapus karena digunakan pada riwayat transaksi!');
        }
        await client.from('lokasi').delete().eq('id', id);
        return;
      } catch (e) {
        debugPrint('[WarehouseRepository] deleteLokasi error: $e');
        rethrow;
      }
    }

    final hasTx = _localTransaksi.any((t) => t.lokasiId == id);
    if (hasTx) {
      throw Exception('Lokasi tidak dapat dihapus karena digunakan pada riwayat transaksi!');
    }
    _localLokasi.removeWhere((l) => l.id == id);
  }

  Future<bool> isKodeLokasiExists(String kode, {String? excludeId}) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        var query = client.from('lokasi').select('id').eq('kode_lokasi', kode.trim().toUpperCase());
        if (excludeId != null && excludeId.isNotEmpty) {
          query = query.neq('id', excludeId);
        }
        final res = await query;
        return (res as List).isNotEmpty;
      } catch (e) {
        debugPrint('[WarehouseRepository] isKodeLokasiExists error: $e');
        rethrow;
      }
    }

    final list = await getLokasiList();
    return list.any((l) => l.kodeLokasi.toUpperCase() == kode.trim().toUpperCase() && l.id != excludeId);
  }

  Future<List<LokasiItemStock>> getBarangAtLokasi(String lokasiId) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final res = await client.from('v_barang_lokasi_stok').select().eq('lokasi_id', lokasiId);
        return (res as List).map((e) => LokasiItemStock.fromJson(e)).toList();
      } catch (e) {
        debugPrint('[WarehouseRepository] getBarangAtLokasi error: $e');
        rethrow;
      }
    }

    final Map<String, int> stockByBarang = {};
    for (final t in _localTransaksi) {
      if (t.lokasiId == lokasiId) {
        stockByBarang[t.barangId] = (stockByBarang[t.barangId] ?? 0) + (t.isMasuk ? t.jumlah : -t.jumlah);
      }
    }

    final List<LokasiItemStock> result = [];
    for (final entry in stockByBarang.entries) {
      if (entry.value > 0) {
        final b = _localBarang.firstWhere(
          (item) => item.id == entry.key,
          orElse: () => BarangModel(
            id: entry.key,
            kodeBarang: 'UNKNOWN',
            namaBarang: 'Unknown Item',
            kategori: '-',
            satuan: 'Unit',
          ),
        );
        result.add(LokasiItemStock(
          barangId: b.id,
          kodeBarang: b.kodeBarang,
          namaBarang: b.namaBarang,
          satuan: b.satuan,
          jumlah: entry.value,
        ));
      }
    }
    return result;
  }

  Future<List<LokasiItemStock>> getLokasiForBarang(String barangId) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final res = await client.from('v_barang_lokasi_stok').select().eq('barang_id', barangId);
        return (res as List).map((e) => LokasiItemStock.fromJson(e)).toList();
      } catch (e) {
        debugPrint('[WarehouseRepository] getLokasiForBarang error: $e');
        rethrow;
      }
    }

    final Map<String, int> stockByLokasi = {};
    for (final t in _localTransaksi) {
      if (t.barangId == barangId) {
        stockByLokasi[t.lokasiId] = (stockByLokasi[t.lokasiId] ?? 0) + (t.isMasuk ? t.jumlah : -t.jumlah);
      }
    }

    final List<LokasiItemStock> result = [];
    for (final entry in stockByLokasi.entries) {
      if (entry.value > 0) {
        final l = _localLokasi.firstWhere(
          (loc) => loc.id == entry.key,
          orElse: () => LokasiModel(
            id: entry.key,
            kodeLokasi: 'UNKNOWN',
            namaLokasi: 'Lokasi Tidak Diketahui',
          ),
        );
        result.add(LokasiItemStock(
          barangId: barangId,
          kodeBarang: l.kodeLokasi,
          namaBarang: l.namaLokasi,
          satuan: '',
          jumlah: entry.value,
        ));
      }
    }
    return result;
  }

  // ====================================================
  // TRANSAKSI OPERATIONS (Stock Movement Engine)
  // ====================================================

  Future<List<TransaksiModel>> getTransaksiList({
    String? jenis,
    DateTime? startDate,
    DateTime? endDate,
    String? search,
  }) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        var query = client
            .from('stok_transaksi')
            .select('*, barang:barang_id(kode_barang, nama_barang, satuan), lokasi:lokasi_id(kode_lokasi, nama_lokasi), profiles:user_id(nama)');

        if (jenis != null && jenis.isNotEmpty && jenis != 'SEMUA') {
          query = query.eq('jenis', jenis);
        }
        if (startDate != null) {
          query = query.gte('tanggal', startDate.toIso8601String());
        }
        if (endDate != null) {
          final nextDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
          query = query.lte('tanggal', nextDay.toIso8601String());
        }

        final res = await query.order('tanggal', ascending: false);
        var list = (res as List).map((e) => TransaksiModel.fromJson(e)).toList();

        if (search != null && search.trim().isNotEmpty) {
          final s = search.toLowerCase();
          list = list.where((t) =>
              (t.namaBarang?.toLowerCase().contains(s) ?? false) ||
              (t.kodeBarang?.toLowerCase().contains(s) ?? false) ||
              (t.namaLokasi?.toLowerCase().contains(s) ?? false) ||
              (t.keterangan?.toLowerCase().contains(s) ?? false)).toList();
        }

        return list;
      } catch (e) {
        debugPrint('[WarehouseRepository] getTransaksiList error: $e');
        rethrow;
      }
    }

    var list = List<TransaksiModel>.from(_localTransaksi);
    if (jenis != null && jenis.isNotEmpty && jenis != 'SEMUA') {
      list = list.where((t) => t.jenis.toUpperCase() == jenis.toUpperCase()).toList();
    }
    if (startDate != null) {
      list = list.where((t) => t.tanggal.isAfter(startDate) || t.tanggal.isAtSameMomentAs(startDate)).toList();
    }
    if (endDate != null) {
      list = list.where((t) => t.tanggal.isBefore(endDate) || t.tanggal.isAtSameMomentAs(endDate)).toList();
    }
    if (search != null && search.trim().isNotEmpty) {
      final s = search.toLowerCase();
      list = list.where((t) =>
          (t.namaBarang?.toLowerCase().contains(s) ?? false) ||
          (t.kodeBarang?.toLowerCase().contains(s) ?? false) ||
          (t.namaLokasi?.toLowerCase().contains(s) ?? false) ||
          (t.keterangan?.toLowerCase().contains(s) ?? false)).toList();
    }

    list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return list;
  }

  Future<int> getCurrentStockForBarang(String barangId) async {
    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final res = await client
            .from('v_barang_stok')
            .select('stok_sekarang')
            .eq('id', barangId)
            .maybeSingle();
        if (res != null) {
          return (res['stok_sekarang'] as num?)?.toInt() ?? 0;
        }
        return 0;
      } catch (e) {
        debugPrint('[WarehouseRepository] getCurrentStockForBarang error: $e');
        rethrow;
      }
    }

    final barang = await getBarangById(barangId);
    return barang?.stokSekarang ?? 0;
  }

  /// Create transaction with strict stock rule validation:
  /// Rule: If KELUAR, jumlah MUST NOT exceed current available stock!
  Future<void> createTransaksi(TransaksiModel tx) async {
    if (tx.jumlah <= 0) {
      throw Exception('Jumlah transaksi harus lebih besar dari 0!');
    }

    // Stock Validation
    if (tx.isKeluar) {
      final currentStock = await getCurrentStockForBarang(tx.barangId);
      if (tx.jumlah > currentStock) {
        throw Exception(
          'Stok tidak mencukupi! Stok saat ini adalah $currentStock, tetapi jumlah keluar yang dimasukkan adalah ${tx.jumlah}.',
        );
      }
    }

    final client = SupabaseService.client;
    if (_isSupabaseActive && client != null) {
      try {
        final payload = tx.toJson(includeId: false);
        final currentUserId = client.auth.currentUser?.id;
        if (currentUserId != null && currentUserId.isNotEmpty) {
          payload['user_id'] = currentUserId;
        } else {
          payload.remove('user_id');
        }
        await client.from('stok_transaksi').insert(payload);
        return;
      } catch (e) {
        debugPrint('[WarehouseRepository] createTransaksi error: $e');
        rethrow;
      }
    }

    final b = _localBarang.firstWhere(
      (item) => item.id == tx.barangId,
      orElse: () => BarangModel(
        id: tx.barangId,
        kodeBarang: 'UNKNOWN',
        namaBarang: 'Barang',
        kategori: '-',
        satuan: 'Unit',
      ),
    );

    final l = _localLokasi.firstWhere(
      (loc) => loc.id == tx.lokasiId,
      orElse: () => LokasiModel(
        id: tx.lokasiId,
        kodeLokasi: 'UNKNOWN',
        namaLokasi: 'Lokasi',
      ),
    );

    final newId = 'tx-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}';
    final completeTx = tx.copyWith(
      id: newId,
      kodeBarang: b.kodeBarang,
      namaBarang: b.namaBarang,
      satuan: b.satuan,
      kodeLokasi: l.kodeLokasi,
      namaLokasi: l.namaLokasi,
      createdAt: DateTime.now(),
    );

    _localTransaksi.insert(0, completeTx);
  }

  Future<List<TransaksiModel>> getTransaksiForBarang(String barangId) async {
    final list = await getTransaksiList();
    return list.where((t) => t.barangId == barangId).toList();
  }
}
