class Project {
  final String id;
  final String name;
  final String? location;
  final String? area;
  final String? startDate;
  final String? endDate;
  final String status;
  final String? description;
  final String? notes;
  final String? customerId;
  final String? contractId;
  final String? contractType;
  final String? contractAmount;
  final String? profitMargin;
  final String? advanceDeductionRate;
  final String advancePayment;
  final DateTime? createdAt;

  Project({
    required this.id,
    required this.name,
    this.location,
    this.area,
    this.startDate,
    this.endDate,
    required this.status,
    this.description,
    this.notes,
    this.customerId,
    this.contractId,
    this.contractType,
    this.contractAmount,
    this.profitMargin,
    this.advanceDeductionRate,
    this.advancePayment = '0',
    this.createdAt,
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as String,
        name: json['name'] as String,
        location: json['location'] as String?,
        area: json['area'] as String?,
        startDate: json['startDate'] as String?,
        endDate: json['endDate'] as String?,
        status: json['status'] as String? ?? 'Planlama',
        description: json['description'] as String?,
        notes: json['notes'] as String?,
        customerId: json['customerId'] as String?,
        contractId: json['contractId'] as String?,
        contractType: json['contractType'] as String?,
        contractAmount: json['contractAmount'] as String?,
        profitMargin: json['profitMargin'] as String?,
        advanceDeductionRate: json['advanceDeductionRate'] as String?,
        advancePayment: (json['advancePayment'] as String?) ?? '0',
        createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        if (location != null) 'location': location,
        if (area != null) 'area': area,
        if (startDate != null) 'startDate': startDate,
        if (endDate != null) 'endDate': endDate,
        'status': status,
        if (description != null) 'description': description,
        if (notes != null) 'notes': notes,
        if (customerId != null) 'customerId': customerId,
        if (contractId != null) 'contractId': contractId,
        if (contractType != null) 'contractType': contractType,
        if (contractAmount != null) 'contractAmount': contractAmount,
        if (profitMargin != null) 'profitMargin': profitMargin,
        if (advanceDeductionRate != null) 'advanceDeductionRate': advanceDeductionRate,
        'advancePayment': advancePayment,
      };
}

const projectStatuses = ['Planlama', 'Devam Ediyor', 'Tamamlandı', 'Askıda'];
