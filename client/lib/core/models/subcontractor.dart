import 'contact_person.dart';

class Subcontractor {
  final String id;
  final String name;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final String? address;
  final String? specialty;
  final List<ContactPerson> contacts;

  Subcontractor({
    required this.id,
    required this.name,
    this.contactPerson,
    this.phone,
    this.email,
    this.address,
    this.specialty,
    this.contacts = const [],
  });

  factory Subcontractor.fromJson(Map<String, dynamic> json) => Subcontractor(
        id: json['id'] as String,
        name: json['name'] as String,
        contactPerson: json['contactPerson'] as String?,
        phone: json['phone'] as String?,
        email: json['email'] as String?,
        address: json['address'] as String?,
        specialty: json['specialty'] as String?,
        contacts: (json['contacts'] as List?)
                ?.map((e) => ContactPerson.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        if (contactPerson != null) 'contactPerson': contactPerson,
        if (phone != null) 'phone': phone,
        if (email != null) 'email': email,
        if (address != null) 'address': address,
        if (specialty != null) 'specialty': specialty,
        'contacts': contacts.map((c) => c.toJson()).toList(),
      };
}
