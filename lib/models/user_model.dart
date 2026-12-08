class UserModel {
  final int? id;
  final String role; // 'admin' atau 'consumer'
  final String name;
  final String phone;
  final String password;
  final String? companyName; // Khusus admin (pemilik perusahaan bus)
  final String? address;     // Khusus consumer (pemesan tiket)

  UserModel({
    this.id,
    required this.role,
    required this.name,
    required this.phone,
    required this.password,
    this.companyName,
    this.address,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'role': role,
      'name': name,
      'phone': phone,
      'password': password,
      'company_name': companyName,
      'address': address,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      role: map['role'],
      name: map['name'],
      phone: map['phone'],
      password: map['password'],
      companyName: map['company_name'],
      address: map['address'],
    );
  }
}