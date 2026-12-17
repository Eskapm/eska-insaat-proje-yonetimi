class Invoice {
  final String id;
  final String invoiceNumber;
  final String type; // "Alış" | "Satış"
  final String? projectId;
  final String? customerId;
  final String? subcontractorId;
  final String date;
  final String? dueDate;
  final String subtotal;
  final String taxRate;
  final String taxAmount;
  final String total;
  final String status;
  final String paidAmount;
  final String? description;
  final String? notes;

  Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.type,
    this.projectId,
    this.customerId,
    this.subcontractorId,
    required this.date,
    this.dueDate,
    required this.subtotal,
    this.taxRate = '20',
    required this.taxAmount,
    required this.total,
    this.status = 'Ödenmedi',
    this.paidAmount = '0',
    this.description,
    this.notes,
  });

  double get subtotalValue => double.tryParse(subtotal) ?? 0;
  double get taxAmountValue => double.tryParse(taxAmount) ?? 0;
  double get totalValue => double.tryParse(total) ?? 0;
  double get paidAmountValue => double.tryParse(paidAmount) ?? 0;
  double get balanceValue => totalValue - paidAmountValue;

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        id: json['id'] as String,
        invoiceNumber: json['invoiceNumber'] as String,
        type: json['type'] as String,
        projectId: json['projectId'] as String?,
        customerId: json['customerId'] as String?,
        subcontractorId: json['subcontractorId'] as String?,
        date: json['date'] as String,
        dueDate: json['dueDate'] as String?,
        subtotal: json['subtotal'] as String,
        taxRate: (json['taxRate'] as String?) ?? '20',
        taxAmount: json['taxAmount'] as String,
        total: json['total'] as String,
        status: (json['status'] as String?) ?? 'Ödenmedi',
        paidAmount: (json['paidAmount'] as String?) ?? '0',
        description: json['description'] as String?,
        notes: json['notes'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'invoiceNumber': invoiceNumber,
        'type': type,
        if (projectId != null) 'projectId': projectId,
        if (customerId != null) 'customerId': customerId,
        if (subcontractorId != null) 'subcontractorId': subcontractorId,
        'date': date,
        if (dueDate != null) 'dueDate': dueDate,
        'subtotal': subtotal,
        'taxRate': taxRate,
        'taxAmount': taxAmount,
        'total': total,
        'status': status,
        'paidAmount': paidAmount,
        if (description != null) 'description': description,
        if (notes != null) 'notes': notes,
      };
}

const invoiceTypes = ['Alış', 'Satış'];
const invoiceStatuses = ['Ödenmedi', 'Kısmi Ödendi', 'Ödendi'];
const invoiceTaxRates = ['1', '10', '20'];
