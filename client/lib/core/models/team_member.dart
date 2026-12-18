class TeamMember {
  final String id;
  final String username;
  final String? fullName;
  final String? email;
  final String role;
  final String? customerId;
  final List<String> visibleModules;

  TeamMember({
    required this.id,
    required this.username,
    this.fullName,
    this.email,
    required this.role,
    this.customerId,
    this.visibleModules = const [],
  });

  bool get isCustomer => role == 'customer';

  factory TeamMember.fromJson(Map<String, dynamic> json) => TeamMember(
        id: json['id'] as String,
        username: json['username'] as String,
        fullName: json['fullName'] as String?,
        email: json['email'] as String?,
        role: json['role'] as String? ?? 'staff',
        customerId: json['customerId'] as String?,
        visibleModules: (json['visibleModules'] as List<dynamic>?)?.cast<String>() ?? const [],
      );
}

/// Takım Yönetimi ekranından yeni hesap oluşturma/güncelleme için girdi.
class TeamMemberInput {
  final String username;
  final String? password; // güncellemede boş bırakılırsa şifre değişmez
  final String fullName;
  final String? email;
  final String role;
  final String? customerId;
  final List<String> visibleModules;

  TeamMemberInput({
    required this.username,
    this.password,
    required this.fullName,
    this.email,
    required this.role,
    this.customerId,
    this.visibleModules = const [],
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        if (password != null && password!.isNotEmpty) 'password': password,
        'fullName': fullName,
        'email': email ?? '',
        'role': role,
        if (role == 'customer') 'customerId': customerId,
        if (role == 'customer') 'visibleModules': visibleModules,
      };
}

const moduleLabels = {
  'puantaj': 'Puantaj',
  'santiye_defteri': 'Şantiye Defteri',
  'hakedis': 'Hakediş',
  'faturalar': 'Faturalar',
  'butce': 'Bütçe & Keşif',
  'is_programi': 'İş Programı',
};
