/// Müşteri/taşeron firmalarının birden çok yetkilisi için iletişim kişisi.
class ContactPerson {
  final String name;
  final String? phone;
  final String? email;
  final String? title;

  ContactPerson({
    required this.name,
    this.phone,
    this.email,
    this.title,
  });

  factory ContactPerson.fromJson(Map<String, dynamic> json) => ContactPerson(
        name: json['name'] as String,
        phone: json['phone'] as String?,
        email: json['email'] as String?,
        title: json['title'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        if (phone != null) 'phone': phone,
        if (email != null) 'email': email,
        if (title != null) 'title': title,
      };
}
