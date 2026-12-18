import 'contact_person.dart';

class Customer {
  final String id;
  final String? name;
  final String? companyName;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final String? address;
  final List<ContactPerson> contacts;

  Customer({
    required this.id,
    this.name,
    this.companyName,
    this.contactPerson,
    this.phone,
    this.email,
    this.address,
    this.contacts = const [],
  });

  /// Dropdown/liste gösteriminde kullanılan görünen ad — referans uygulamadaki
  /// `companyName ? (name ? "${companyName} (${name})" : companyName) : name` kuralı.
  String get displayName {
    final n = name?.trim();
    final c = companyName?.trim();
    if (c != null && c.isNotEmpty) {
      return (n != null && n.isNotEmpty) ? '$c ($n)' : c;
    }
    return n ?? '';
  }

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: json['id'] as String,
        name: json['name'] as String?,
        companyName: json['companyName'] as String?,
        contactPerson: json['contactPerson'] as String?,
        phone: json['phone'] as String?,
        email: json['email'] as String?,
        address: json['address'] as String?,
        contacts: (json['contacts'] as List?)
                ?.map((e) => ContactPerson.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        if (name != null) 'name': name,
        if (companyName != null) 'companyName': companyName,
        if (contactPerson != null) 'contactPerson': contactPerson,
        if (phone != null) 'phone': phone,
        if (email != null) 'email': email,
        if (address != null) 'address': address,
        'contacts': contacts.map((c) => c.toJson()).toList(),
      };
}
