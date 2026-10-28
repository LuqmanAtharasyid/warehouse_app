class ProfileModel {
  final String id;
  final String nama;
  final String username;
  final String email;
  final String role; // 'ADMIN' or 'PETUGAS'
  final DateTime? createdAt;

  ProfileModel({
    required this.id,
    required this.nama,
    required this.username,
    required this.email,
    this.role = 'PETUGAS',
    this.createdAt,
  });

  bool get isAdmin => role.toUpperCase() == 'ADMIN';

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id']?.toString() ?? '',
      nama: (json['nama']?.toString()) ?? 'Petugas Gudang',
      username: (json['username']?.toString()) ?? '',
      email: (json['email']?.toString()) ?? '',
      role: (json['role']?.toString()) ?? 'PETUGAS',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'username': username,
      'email': email,
      'role': role,
    };
  }

  ProfileModel copyWith({
    String? id,
    String? nama,
    String? username,
    String? email,
    String? role,
    DateTime? createdAt,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
