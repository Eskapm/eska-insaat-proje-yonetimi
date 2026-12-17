class BudgetItem {
  final String id;
  final String projectId;
  final String name;
  final String? description;
  final String quantity;
  final String unit;
  final String unitPrice;
  final String isGrubu;
  final String rayicGrubu;
  final String? startDate;
  final String? endDate;
  final String status;
  final int progress;
  final String? actualQuantity;
  final String? actualUnitPrice;

  BudgetItem({
    required this.id,
    required this.projectId,
    required this.name,
    this.description,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.isGrubu,
    required this.rayicGrubu,
    this.startDate,
    this.endDate,
    this.status = 'Başlamadı',
    this.progress = 0,
    this.actualQuantity,
    this.actualUnitPrice,
  });

  double get quantityValue => double.tryParse(quantity) ?? 0;
  double get unitPriceValue => double.tryParse(unitPrice) ?? 0;
  double get plannedTotal => quantityValue * unitPriceValue;
  double get actualQuantityValue => double.tryParse(actualQuantity ?? '') ?? 0;
  double get actualUnitPriceValue => double.tryParse(actualUnitPrice ?? '') ?? 0;
  double get actualTotal => actualQuantityValue * actualUnitPriceValue;

  factory BudgetItem.fromJson(Map<String, dynamic> json) => BudgetItem(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        quantity: json['quantity'] as String,
        unit: json['unit'] as String,
        unitPrice: json['unitPrice'] as String,
        isGrubu: json['isGrubu'] as String,
        rayicGrubu: json['rayicGrubu'] as String,
        startDate: json['startDate'] as String?,
        endDate: json['endDate'] as String?,
        status: (json['status'] as String?) ?? 'Başlamadı',
        progress: json['progress'] != null ? (json['progress'] as num).toInt() : 0,
        actualQuantity: json['actualQuantity'] as String?,
        actualUnitPrice: json['actualUnitPrice'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'name': name,
        if (description != null) 'description': description,
        'quantity': quantity,
        'unit': unit,
        'unitPrice': unitPrice,
        'isGrubu': isGrubu,
        'rayicGrubu': rayicGrubu,
        if (startDate != null) 'startDate': startDate,
        if (endDate != null) 'endDate': endDate,
        'status': status,
        'progress': progress,
        if (actualQuantity != null) 'actualQuantity': actualQuantity,
        if (actualUnitPrice != null) 'actualUnitPrice': actualUnitPrice,
      };
}

const budgetItemStatuses = ['Başlamadı', 'Devam Ediyor', 'Tamamlandı'];
