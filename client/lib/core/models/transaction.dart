class AppTransaction {
  final String id;
  final String projectId;
  final String type; // "Gelir" | "Gider"
  final String amount;
  final String date;
  final String? description;
  final String isGrubu;
  final String rayicGrubu;
  final String? invoiceNumber;
  final String? progressPaymentId;

  AppTransaction({
    required this.id,
    required this.projectId,
    required this.type,
    required this.amount,
    required this.date,
    this.description,
    required this.isGrubu,
    required this.rayicGrubu,
    this.invoiceNumber,
    this.progressPaymentId,
  });

  factory AppTransaction.fromJson(Map<String, dynamic> json) => AppTransaction(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        type: json['type'] as String,
        amount: json['amount'] as String,
        date: json['date'] as String,
        description: json['description'] as String?,
        isGrubu: json['isGrubu'] as String,
        rayicGrubu: json['rayicGrubu'] as String,
        invoiceNumber: json['invoiceNumber'] as String?,
        progressPaymentId: json['progressPaymentId'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'type': type,
        'amount': amount,
        'date': date,
        if (description != null) 'description': description,
        'isGrubu': isGrubu,
        'rayicGrubu': rayicGrubu,
        if (invoiceNumber != null) 'invoiceNumber': invoiceNumber,
      };
}

const isGrubuOptions = [
  'Kaba İmalat',
  'İnce İmalat',
  'Mekanik Tesisat',
  'Elektrik Tesisat',
  'Çevre Düzenlemesi ve Altyapı',
  'Genel Giderler ve Endirekt Giderler',
];

const rayicGrubuOptions = [
  'Malzeme',
  'İşçilik',
  'Makine Ekipman',
  'Paket',
  'Genel Giderler ve Endirekt Giderler',
];
