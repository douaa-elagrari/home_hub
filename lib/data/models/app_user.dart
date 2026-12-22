import 'entity.dart';

enum UserRole {
  client,
  freelancer,
  company;

  bool get isPro => this != UserRole.client;

  static UserRole parse(Object? v) => UserRole.values.firstWhere(
        (r) => r.name == v,
        orElse: () => UserRole.client,
      );
}

/// A row of the `profiles` table. Passwords are NEVER part of this model:
/// they live hashed in the local-only `credentials` table.
class AppUser extends Entity {
  const AppUser({
    required this.id,
    required this.role,
    required this.username,
    required this.email,
    this.authUid,
    this.fullName = '',
    this.phone = '',
    this.city = '',
    this.address = '',
    this.profession = '',
    this.companyName = '',
    this.vatNumber = '',
    this.description = '',
    this.avatar,
    this.hourlyRate = 0,
    this.createdAt = '',
    this.updatedAt = '',
  });

  @override
  final String id;
  final String? authUid;
  final UserRole role;
  final String username;
  final String email;
  final String fullName;
  final String phone;
  final String city;
  final String address;
  final String profession;
  final String companyName;
  final String vatNumber;
  final String description;
  final String? avatar;
  final double hourlyRate;
  final String createdAt;
  final String updatedAt;

  /// Name shown in cards and headers.
  String get displayName {
    if (role == UserRole.company && companyName.isNotEmpty) return companyName;
    if (fullName.isNotEmpty) return fullName;
    return username;
  }

  String get headline => switch (role) {
        UserRole.company => description.isNotEmpty ? description : 'Agency',
        UserRole.freelancer => profession,
        UserRole.client => '',
      };

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
        id: str(m['id']),
        authUid: strOrNull(m['auth_uid']),
        role: UserRole.parse(m['role']),
        username: str(m['username']),
        email: str(m['email']),
        fullName: str(m['full_name']),
        phone: str(m['phone']),
        city: str(m['city']),
        address: str(m['address']),
        profession: str(m['profession']),
        companyName: str(m['company_name']),
        vatNumber: str(m['vat_number']),
        description: str(m['description']),
        avatar: strOrNull(m['avatar']),
        hourlyRate: toDouble(m['hourly_rate']),
        createdAt: str(m['created_at']),
        updatedAt: str(m['updated_at']),
      );

  @override
  Map<String, Object?> toMap() => {
        'id': id,
        'owner_id': id,
        'auth_uid': authUid,
        'role': role.name,
        'username': username,
        'email': email,
        'full_name': fullName,
        'phone': phone,
        'city': city,
        'address': address,
        'profession': profession,
        'company_name': companyName,
        'vat_number': vatNumber,
        'description': description,
        'avatar': avatar,
        'hourly_rate': hourlyRate,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  AppUser copyWith({
    String? authUid,
    String? fullName,
    String? phone,
    String? city,
    String? address,
    String? profession,
    String? companyName,
    String? vatNumber,
    String? description,
    String? avatar,
    double? hourlyRate,
    String? email,
    String? username,
  }) =>
      AppUser(
        id: id,
        role: role,
        authUid: authUid ?? this.authUid,
        username: username ?? this.username,
        email: email ?? this.email,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        city: city ?? this.city,
        address: address ?? this.address,
        profession: profession ?? this.profession,
        companyName: companyName ?? this.companyName,
        vatNumber: vatNumber ?? this.vatNumber,
        description: description ?? this.description,
        avatar: avatar ?? this.avatar,
        hourlyRate: hourlyRate ?? this.hourlyRate,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}
