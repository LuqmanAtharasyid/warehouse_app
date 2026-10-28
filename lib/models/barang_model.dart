class BarangModel {
  final String id;
  final String kodeBarang;
  final String namaBarang;
  final String kategori;
  final String satuan;
  final int stokMinimum;
  final int stokSekarang;
  final int totalMasuk;
  final int totalKeluar;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  BarangModel({
    required this.id,
    required this.kodeBarang,
    required this.namaBarang,
    required this.kategori,
    required this.satuan,
    this.stokMinimum = 0,
    this.stokSekarang = 0,
    this.totalMasuk = 0,
    this.totalKeluar = 0,
    this.createdAt,
    this.updatedAt,
  });

  bool get isOutOfStock => stokSekarang <= 0;
  bool get isLowStock => stokSekarang > 0 && stokSekarang <= stokMinimum;
  bool get isSafeStock => stokSekarang > stokMinimum;

  factory BarangModel.fromJson(Map<String, dynamic> json) {
    return BarangModel(
      id: json['id']?.toString() ?? '',
      kodeBarang: json['kode_barang']?.toString() ?? '',
      namaBarang: json['nama_barang']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? 'Umum',
      satuan: json['satuan']?.toString() ?? 'Unit',
      stokMinimum: (json['stok_minimum'] as num?)?.toInt() ?? 0,
      stokSekarang: (json['stok_sekarang'] as num?)?.toInt() ?? 0,
      totalMasuk: (json['total_masuk'] as num?)?.toInt() ?? 0,
      totalKeluar: (json['total_keluar'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final map = <String, dynamic>{
      'kode_barang': kodeBarang.trim().toUpperCase(),
      'nama_barang': namaBarang.trim(),
      'kategori': kategori.trim(),
      'satuan': satuan.trim(),
      'stok_minimum': stokMinimum,
    };
    if (includeId && id.isNotEmpty) {
      map['id'] = id;
    }
    return map;
  }

  BarangModel copyWith({
    String? id,
    String? kodeBarang,
    String? namaBarang,
    String? kategori,
    String? satuan,
    int? stokMinimum,
    int? stokSekarang,
    int? totalMasuk,
    int? totalKeluar,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BarangModel(
      id: id ?? this.id,
      kodeBarang: kodeBarang ?? this.kodeBarang,
      namaBarang: namaBarang ?? this.namaBarang,
      kategori: kategori ?? this.kategori,
      satuan: satuan ?? this.satuan,
      stokMinimum: stokMinimum ?? this.stokMinimum,
      stokSekarang: stokSekarang ?? this.stokSekarang,
      totalMasuk: totalMasuk ?? this.totalMasuk,
      totalKeluar: totalKeluar ?? this.totalKeluar,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
