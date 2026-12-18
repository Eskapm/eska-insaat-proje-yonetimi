class ContractLineItem {
  final String? id;
  final String? contractId;
  final int sequenceNo;
  final String itemName;
  final String unit;
  final String quantity;
  final String unitPrice;
  final String total;

  ContractLineItem({
    this.id,
    this.contractId,
    required this.sequenceNo,
    required this.itemName,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });

  double get quantityValue => double.tryParse(quantity) ?? 0;
  double get unitPriceValue => double.tryParse(unitPrice) ?? 0;
  double get totalValue => double.tryParse(total) ?? 0;

  factory ContractLineItem.fromJson(Map<String, dynamic> json) => ContractLineItem(
        id: json['id'] as String?,
        contractId: json['contractId'] as String?,
        sequenceNo: json['sequenceNo'] != null ? (json['sequenceNo'] as num).toInt() : 0,
        itemName: json['itemName'] as String,
        unit: json['unit'] as String,
        quantity: json['quantity'] as String,
        unitPrice: json['unitPrice'] as String,
        total: json['total'] as String,
      );

  Map<String, dynamic> toJson() => {
        if (contractId != null) 'contractId': contractId,
        'sequenceNo': sequenceNo,
        'itemName': itemName,
        'unit': unit,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'total': total,
      };
}

class Contract {
  final String id;
  final String projectId;
  final String partyType;
  final String? relatedPartyId;
  final String? contractNumber;
  final String title;
  final String? contractType;
  final String totalAmount;
  final String? startDate;
  final String? endDate;
  final String? signDate;
  final String status;
  final String advancePaymentRate;
  final String advanceDeductionRate;
  final String retentionRate;
  final String profitMargin;
  final String? paymentMethod;
  final String? description;
  final String? terms;
  final String? notes;
  final bool isInvoiced;
  final int vatRate;
  final String subtotal;
  final String vatAmount;

  Contract({
    required this.id,
    required this.projectId,
    this.partyType = 'Müşteri',
    this.relatedPartyId,
    this.contractNumber,
    required this.title,
    this.contractType,
    required this.totalAmount,
    this.startDate,
    this.endDate,
    this.signDate,
    this.status = 'Taslak',
    this.advancePaymentRate = '0',
    this.advanceDeductionRate = '0',
    this.retentionRate = '0',
    this.profitMargin = '0',
    this.paymentMethod,
    this.description,
    this.terms,
    this.notes,
    this.isInvoiced = false,
    this.vatRate = 20,
    this.subtotal = '0',
    this.vatAmount = '0',
  });

  double get totalAmountValue => double.tryParse(totalAmount) ?? 0;
  bool get isBirimFiyatli => contractType == 'Birim Fiyatlı';

  factory Contract.fromJson(Map<String, dynamic> json) => Contract(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        partyType: (json['partyType'] as String?) ?? 'Müşteri',
        relatedPartyId: json['relatedPartyId'] as String?,
        contractNumber: json['contractNumber'] as String?,
        title: json['title'] as String,
        contractType: json['contractType'] as String?,
        totalAmount: json['totalAmount'] as String,
        startDate: json['startDate'] as String?,
        endDate: json['endDate'] as String?,
        signDate: json['signDate'] as String?,
        status: (json['status'] as String?) ?? 'Taslak',
        advancePaymentRate: (json['advancePaymentRate'] as String?) ?? '0',
        advanceDeductionRate: (json['advanceDeductionRate'] as String?) ?? '0',
        retentionRate: (json['retentionRate'] as String?) ?? '0',
        profitMargin: (json['profitMargin'] as String?) ?? '0',
        paymentMethod: json['paymentMethod'] as String?,
        description: json['description'] as String?,
        terms: json['terms'] as String?,
        notes: json['notes'] as String?,
        isInvoiced: (json['isInvoiced'] as String?) == 'true',
        vatRate: json['vatRate'] != null ? (json['vatRate'] as num).toInt() : 20,
        subtotal: (json['subtotal'] as String?) ?? '0',
        vatAmount: (json['vatAmount'] as String?) ?? '0',
      );

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'partyType': partyType,
        if (relatedPartyId != null) 'relatedPartyId': relatedPartyId,
        if (contractNumber != null) 'contractNumber': contractNumber,
        'title': title,
        if (contractType != null) 'contractType': contractType,
        'totalAmount': totalAmount,
        if (startDate != null) 'startDate': startDate,
        if (endDate != null) 'endDate': endDate,
        if (signDate != null) 'signDate': signDate,
        'status': status,
        'advancePaymentRate': advancePaymentRate,
        'advanceDeductionRate': advanceDeductionRate,
        'retentionRate': retentionRate,
        'profitMargin': profitMargin,
        if (paymentMethod != null) 'paymentMethod': paymentMethod,
        if (description != null) 'description': description,
        if (terms != null) 'terms': terms,
        if (notes != null) 'notes': notes,
        'isInvoiced': isInvoiced ? 'true' : 'false',
        'vatRate': vatRate,
        'subtotal': subtotal,
        'vatAmount': vatAmount,
      };
}

const contractTypes = ['Anahtar Teslim', 'Maliyet + Kar', 'Birim Fiyatlı'];
const contractStatuses = ['Taslak', 'Aktif', 'Tamamlandı', 'İptal'];
const contractPartyTypes = ['Müşteri', 'Taşeron/Tedarikçi'];
const paymentMethods = ['Nakit', 'Havale/EFT', 'Çek', 'Kredi Kartı'];
const vatRates = [0, 1, 10, 20];
