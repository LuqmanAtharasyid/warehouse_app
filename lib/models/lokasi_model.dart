class LokasiModel {
  final String id;
  final String kodeLokasi;
  final String namaLokasi;
  final String? keterangan;
  final DateTime? createdAt;
  final int totalItem; // Number of items stored in this location

  LokasiModel({
    required this.id,
    required this.kodeLokasi,
    required this.namaLokasi,
    this.keterangan,
    this.createdAt,
    this.totalItem = 0,
  });

  factory LokasiModel.fromJson(Map<String, dynamic> json) {
    return LokasiModel(
      id: json['id']?.toString() ?? '',
      kodeLokasi: json['kode_lokasi']?.toString() ?? '',
      namaLokasi: json['nama_lokasi']?.toString() ?? '',
      keterangan: json['keterangan']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      totalItem: (json['total_item'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final map = <String, dynamic>{
      'kode_lokasi': kodeLokasi.trim().toUpperCase(),
      'nama_lokasi': namaLokasi.trim(),
      'keterangan': keterangan?.trim(),
    };
    if (includeId && id.isNotEmpty) {
      map['id'] = id;
    }
    return map;
  }

  LokasiModel copyWith({
    String? id,
    String? kodeLokasi,
    String? namaLokasi,
    String? keterangan,
    DateTime? createdAt,
    int? totalItem,
  }) {
    return LokasiModel(
      id: id ?? this.id,
      kodeLokasi: kodeLokasi ?? this.kodeLokasi,
      namaLokasi: namaLokasi ?? this.namaLokasi,
      keterangan: keterangan ?? this.keterangan,
      createdAt: createdAt ?? this.createdAt,
      totalItem: totalItem ?? this.totalItem,
    );
  }
}

class LokasiItemStock {
  final String barangId;
  final String kodeBarang;
  final String namaBarang;
  final String satuan;
  final int jumlah;

  LokasiItemStock({
    required this.barangId,
    required this.kodeBarang,
    required this.namaBarang,
    required this.satuan,
    required this.jumlah,
  });

  factory LokasiItemStock.fromJson(Map<String, dynamic> json) {
    return LokasiItemStock(
      barangId: json['barang_id']?.toString() ?? '',
      kodeBarang: json['kode_barang']?.toString() ?? '',
      namaBarang: json['nama_barang']?.toString() ?? '',
      satuan: json['satuan']?.toString() ?? 'Unit',
      jumlah: (json['stok_lokasi'] as num?)?.toInt() ?? 0,
    );
  }
}
