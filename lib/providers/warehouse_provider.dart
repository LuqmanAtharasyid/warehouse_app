import 'package:flutter/foundation.dart';
import '../models/barang_model.dart';
import '../models/kmeans_cluster_result.dart';
import '../models/lokasi_model.dart';
import '../models/transaksi_model.dart';
import '../repositories/warehouse_repository.dart';
import '../services/kmeans_clustering_service.dart';
import '../services/notification_service.dart';

class WarehouseProvider extends ChangeNotifier {
  final WarehouseRepository _repository = WarehouseRepository();

  bool _isLoading = false;
  String? _errorMessage;

  List<BarangModel> _barangList = [];
  List<LokasiModel> _lokasiList = [];
  List<TransaksiModel> _transaksiList = [];
  KMeansAnalysisResult? _kmeansAnalysis;

  // Filter & Search states
  String _searchBarang = '';
  String _kategoriFilter = 'SEMUA';

  String _searchLokasi = '';

  String _searchTransaksi = '';
  String _jenisTransaksiFilter = 'SEMUA';
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;

  WarehouseProvider() {
    loadAllData();
  }

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<BarangModel> get allBarang => _barangList;
  List<LokasiModel> get allLokasi => _lokasiList;
  List<TransaksiModel> get allTransaksi => _transaksiList;
  KMeansAnalysisResult get kmeansAnalysis =>
      _kmeansAnalysis ??
      KMeansClusteringService.analyzeInventory(
        barangList: _barangList,
        transaksiList: _transaksiList,
      );

  String get searchBarang => _searchBarang;
  String get kategoriFilter => _kategoriFilter;
  String get searchLokasi => _searchLokasi;
  String get searchTransaksi => _searchTransaksi;
  String get jenisTransaksiFilter => _jenisTransaksiFilter;
  DateTime? get filterStartDate => _filterStartDate;
  DateTime? get filterEndDate => _filterEndDate;

  List<String> get kategoriList {
    final set = {'SEMUA'};
    for (final b in _barangList) {
      if (b.kategori.isNotEmpty) set.add(b.kategori);
    }
    return set.toList();
  }

  // Filtered views
  List<BarangModel> get filteredBarangList {
    return _barangList.where((b) {
      final matchesSearch = _searchBarang.isEmpty ||
          b.namaBarang.toLowerCase().contains(_searchBarang.toLowerCase()) ||
          b.kodeBarang.toLowerCase().contains(_searchBarang.toLowerCase());
      final matchesKategori = _kategoriFilter == 'SEMUA' || b.kategori == _kategoriFilter;
      return matchesSearch && matchesKategori;
    }).toList();
  }

  List<LokasiModel> get filteredLokasiList {
    return _lokasiList.where((l) {
      return _searchLokasi.isEmpty ||
          l.namaLokasi.toLowerCase().contains(_searchLokasi.toLowerCase()) ||
          l.kodeLokasi.toLowerCase().contains(_searchLokasi.toLowerCase()) ||
          (l.keterangan?.toLowerCase().contains(_searchLokasi.toLowerCase()) ?? false);
    }).toList();
  }

  List<TransaksiModel> get filteredTransaksiList {
    return _transaksiList.where((t) {
      final matchesJenis = _jenisTransaksiFilter == 'SEMUA' || t.jenis == _jenisTransaksiFilter;
      final matchesSearch = _searchTransaksi.isEmpty ||
          (t.namaBarang?.toLowerCase().contains(_searchTransaksi.toLowerCase()) ?? false) ||
          (t.kodeBarang?.toLowerCase().contains(_searchTransaksi.toLowerCase()) ?? false) ||
          (t.namaLokasi?.toLowerCase().contains(_searchTransaksi.toLowerCase()) ?? false) ||
          (t.keterangan?.toLowerCase().contains(_searchTransaksi.toLowerCase()) ?? false);

      final matchesStart = _filterStartDate == null ||
          t.tanggal.isAfter(_filterStartDate!) ||
          t.tanggal.isAtSameMomentAs(_filterStartDate!);

      final matchesEnd = _filterEndDate == null ||
          t.tanggal.isBefore(_filterEndDate!.add(const Duration(days: 1)));

      return matchesJenis && matchesSearch && matchesStart && matchesEnd;
    }).toList();
  }

  // Dashboard Metrics (Section F)
  int get totalJenisBarang => _barangList.length;

  int get totalStok => _barangList.fold(0, (sum, b) => sum + b.stokSekarang);

  int get stokMasukHariIni {
    final now = DateTime.now();
    return _transaksiList
        .where((t) =>
            t.isMasuk &&
            t.tanggal.year == now.year &&
            t.tanggal.month == now.month &&
            t.tanggal.day == now.day)
        .fold(0, (sum, t) => sum + t.jumlah);
  }

  int get stokKeluarHariIni {
    final now = DateTime.now();
    return _transaksiList
        .where((t) =>
            t.isKeluar &&
            t.tanggal.year == now.year &&
            t.tanggal.month == now.month &&
            t.tanggal.day == now.day)
        .fold(0, (sum, t) => sum + t.jumlah);
  }

  int get stokMenipisCount {
    return _barangList.where((b) => b.isLowStock || b.isOutOfStock).length;
  }

  List<BarangModel> get lowStockItems {
    return _barangList.where((b) => b.isLowStock || b.isOutOfStock).toList();
  }

  List<TransaksiModel> get recentTransactions {
    final sorted = List<TransaksiModel>.from(_transaksiList)
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return sorted.take(10).toList();
  }

  // Filter Setters
  void setSearchBarang(String query) {
    _searchBarang = query;
    notifyListeners();
  }

  void setKategoriFilter(String kategori) {
    _kategoriFilter = kategori;
    notifyListeners();
  }

  void setSearchLokasi(String query) {
    _searchLokasi = query;
    notifyListeners();
  }

  void setSearchTransaksi(String query) {
    _searchTransaksi = query;
    notifyListeners();
  }

  void setJenisTransaksiFilter(String jenis) {
    _jenisTransaksiFilter = jenis;
    notifyListeners();
  }

  void setDateFilter(DateTime? start, DateTime? end) {
    _filterStartDate = start;
    _filterEndDate = end;
    notifyListeners();
  }

  void clearFilters() {
    _searchBarang = '';
    _kategoriFilter = 'SEMUA';
    _searchLokasi = '';
    _searchTransaksi = '';
    _jenisTransaksiFilter = 'SEMUA';
    _filterStartDate = null;
    _filterEndDate = null;
    notifyListeners();
  }

  // Data Loading
  Future<void> loadAllData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final barang = await _repository.getBarangList();
      final lokasi = await _repository.getLokasiList();
      final transaksi = await _repository.getTransaksiList();

      _barangList = barang;
      _lokasiList = lokasi;
      _transaksiList = transaksi;
      _kmeansAnalysis = KMeansClusteringService.analyzeInventory(
        barangList: _barangList,
        transaksiList: _transaksiList,
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat data gudang: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // CRUD Barang
  Future<bool> saveBarang(BarangModel barang) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Validate unique code
      final exists = await _repository.isKodeBarangExists(
        barang.kodeBarang,
        excludeId: barang.id.isNotEmpty ? barang.id : null,
      );
      if (exists) {
        throw Exception('Kode barang "${barang.kodeBarang}" sudah digunakan!');
      }

      if (barang.id.isEmpty) {
        await _repository.createBarang(barang);
      } else {
        await _repository.updateBarang(barang);
      }

      await loadAllData();

      // Check if newly saved or updated item has critical/low stock
      final savedItem =
          _barangList.where((b) => b.kodeBarang == barang.kodeBarang).firstOrNull;
      if (savedItem != null &&
          savedItem.stokSekarang <= savedItem.stokMinimum) {
        await NotificationService.showStockAlertNotification(
          namaBarang: savedItem.namaBarang,
          stokSekarang: savedItem.stokSekarang,
          stokMinimum: savedItem.stokMinimum,
          satuan: savedItem.satuan,
          barangId: savedItem.id,
          kodeBarang: savedItem.kodeBarang,
        );
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteBarang(String id) async {
    try {
      await _repository.deleteBarang(id);
      await loadAllData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // CRUD Lokasi
  Future<bool> saveLokasi(LokasiModel lokasi) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Validate unique code
      final exists = await _repository.isKodeLokasiExists(
        lokasi.kodeLokasi,
        excludeId: lokasi.id.isNotEmpty ? lokasi.id : null,
      );
      if (exists) {
        throw Exception('Kode lokasi "${lokasi.kodeLokasi}" sudah digunakan!');
      }

      if (lokasi.id.isEmpty) {
        await _repository.createLokasi(lokasi);
      } else {
        await _repository.updateLokasi(lokasi);
      }

      await loadAllData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteLokasi(String id) async {
    try {
      await _repository.deleteLokasi(id);
      await loadAllData();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // Stock Movement Transaction
  Future<bool> createTransaksi(TransaksiModel tx) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.createTransaksi(tx);
      await loadAllData();

      // Check if outgoing transaction drops stock to or below minimum
      if (tx.isKeluar) {
        final targetBarang =
            _barangList.where((b) => b.id == tx.barangId).firstOrNull;
        if (targetBarang != null &&
            targetBarang.stokSekarang <= targetBarang.stokMinimum) {
          await NotificationService.showStockAlertNotification(
            namaBarang: targetBarang.namaBarang,
            stokSekarang: targetBarang.stokSekarang,
            stokMinimum: targetBarang.stokMinimum,
            satuan: targetBarang.satuan,
            barangId: targetBarang.id,
            kodeBarang: targetBarang.kodeBarang,
          );
        }
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<LokasiItemStock>> getBarangAtLokasi(String lokasiId) async {
    return _repository.getBarangAtLokasi(lokasiId);
  }

  Future<List<LokasiItemStock>> getLokasiForBarang(String barangId) async {
    return _repository.getLokasiForBarang(barangId);
  }

  Future<List<TransaksiModel>> getTransaksiForBarang(String barangId) async {
    return _repository.getTransaksiForBarang(barangId);
  }

  /// Scans all inventory items and triggers notifications for those with critical stock.
  Future<int> checkAllCriticalStockAlerts() async {
    final criticalItems =
        _barangList.where((b) => b.stokSekarang <= b.stokMinimum).toList();
    return NotificationService.checkAndTriggerStockAlerts(criticalItems);
  }
}
