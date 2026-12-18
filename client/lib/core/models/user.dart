/// Müşteri hesaplarına açılabilecek modüller — sunucudaki customerModuleKeys ile birebir eşleşir.
const customerModuleKeys = [
  'puantaj',
  'santiye_defteri',
  'hakedis',
  'faturalar',
  'butce',
  'is_programi',
];

class AppUser {
  final String id;
  final String username;
  final String? fullName;
  final String? email;
  final String? companyName;
  final String? country;
  final String? city;
  final String role;
  final String? customerId;
  final List<String> visibleModules;

  AppUser({
    required this.id,
    required this.username,
    this.fullName,
    this.email,
    this.companyName,
    this.country,
    this.city,
    this.role = 'staff',
    this.customerId,
    this.visibleModules = const [],
  });

  bool get isCustomer => role == 'customer';
  bool get isStaff => !isCustomer;

  bool canSeeModule(String moduleKey) => isStaff || visibleModules.contains(moduleKey);

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        username: json['username'] as String,
        fullName: json['fullName'] as String?,
        email: json['email'] as String?,
        companyName: json['companyName'] as String?,
        country: json['country'] as String?,
        city: json['city'] as String?,
        role: json['role'] as String? ?? 'staff',
        customerId: json['customerId'] as String?,
        visibleModules: (json['visibleModules'] as List<dynamic>?)?.cast<String>() ?? const [],
      );
}
