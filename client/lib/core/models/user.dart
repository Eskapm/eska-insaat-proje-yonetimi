class AppUser {
  final String id;
  final String username;
  final String? fullName;
  final String? email;
  final String? companyName;
  final String? country;
  final String? city;

  AppUser({
    required this.id,
    required this.username,
    this.fullName,
    this.email,
    this.companyName,
    this.country,
    this.city,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        username: json['username'] as String,
        fullName: json['fullName'] as String?,
        email: json['email'] as String?,
        companyName: json['companyName'] as String?,
        country: json['country'] as String?,
        city: json['city'] as String?,
      );
}
