class TransaksiModel {
  final String id;
  final String barangId;
  final String lokasiId;
  final String jenis; // 'MASUK' or 'KELUAR'
  final int jumlah;
  final DateTime tanggal;
  final String? userId;
  final String? keterangan;
  final DateTime? createdAt;

  // Joined display attributes
  final String? kodeBarang;
  final String? namaBarang;
  final String? satuan;
  final String? kodeLokasi;
  final String? namaLokasi;
  final String? userName;

  TransaksiModel({
    required this.id,
    required this.barangId,
    required this.lokasiId,
    required this.jenis,
    required this.jumlah,
    required this.tanggal,
    this.userId,
    this.keterangan,
    this.createdAt,
    this.kodeBarang,
    this.namaBarang,
    this.satuan,
    this.kodeLokasi,
    this.namaLokasi,
    this.userName,
  });

  bool get isMasuk => jenis.toUpperCase() == 'MASUK';
  bool get isKeluar => jenis.toUpperCase() == 'KELUAR';

  factory TransaksiModel.fromJson(Map<String, dynamic> json) {
    // Check nested or direct relations
    final barangData = json['barang'] as Map<String, dynamic>?;
    final lokasiData = json['lokasi'] as Map<String, dynamic>?;
    final profileData = json['profiles'] as Map<String, dynamic>?;

    return TransaksiModel(
      id: json['id']?.toString() ?? '',
      barangId: json['barang_id']?.toString() ?? '',
      lokasiId: json['lokasi_id']?.toString() ?? '',
      jenis: (json['jenis']?.toString() ?? 'MASUK').toUpperCase(),
      jumlah: (json['jumlah'] as num?)?.toInt() ?? 0,
      tanggal: json['tanggal'] != null
          ? DateTime.tryParse(json['tanggal'].toString()) ?? DateTime.now()
          : DateTime.now(),
      userId: json['user_id']?.toString(),
      keterangan: json['keterangan']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      kodeBarang: json['kode_barang']?.toString() ?? barangData?['kode_barang']?.toString(),
      namaBarang: json['nama_barang']?.toString() ?? barangData?['nama_barang']?.toString(),
      satuan: json['satuan']?.toString() ?? barangData?['satuan']?.toString(),
      kodeLokasi: json['kode_lokasi']?.toString() ?? lokasiData?['kode_lokasi']?.toString(),
      namaLokasi: json['nama_lokasi']?.toString() ?? lokasiData?['nama_lokasi']?.toString(),
      userName: json['user_nama']?.toString() ?? profileData?['nama']?.toString(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final map = <String, dynamic>{
      'barang_id': barangId,
      'lokasi_id': lokasiId,
      'jenis': jenis.toUpperCase(),
      'jumlah': jumlah,
      'tanggal': tanggal.toIso8601String(),
      'user_id': userId,
      'keterangan': keterangan,
    };
    if (includeId && id.isNotEmpty) {
      map['id'] = id;
    }
    return map;
  }

  TransaksiModel copyWith({
    String? id,
    String? barangId,
    String? lokasiId,
    String? jenis,
    int? jumlah,
    DateTime? tanggal,
    String? userId,
    String? keterangan,
    DateTime? createdAt,
    String? kodeBarang,
    String? namaBarang,
    String? satuan,
    String? kodeLokasi,
    String? namaLokasi,
    String? userName,
  }) {
    return TransaksiModel(
      id: id ?? this.id,
      barangId: barangId ?? this.barangId,
      lokasiId: lokasiId ?? this.lokasiId,
      jenis: jenis ?? this.jenis,
      jumlah: jumlah ?? this.jumlah,
      tanggal: tanggal ?? this.tanggal,
      userId: userId ?? this.userId,
      keterangan: keterangan ?? this.keterangan,
      createdAt: createdAt ?? this.createdAt,
      kodeBarang: kodeBarang ?? this.kodeBarang,
      namaBarang: namaBarang ?? this.namaBarang,
      satuan: satuan ?? this.satuan,
      kodeLokasi: kodeLokasi ?? this.kodeLokasi,
      namaLokasi: namaLokasi ?? this.namaLokasi,
      userName: userName ?? this.userName,
    );
  }
}
