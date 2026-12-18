class PaymentPlan {
  final String id;
  final String projectId;
  final String? contractId;
  final String title;
  final String type;
  final String plannedAmount;
  final String actualAmount;
  final String plannedDate;
  final String? actualDate;
  final String status;
  final String? description;
  final String? transactionId;

  PaymentPlan({
    required this.id,
    required this.projectId,
    this.contractId,
    required this.title,
    required this.type,
    required this.plannedAmount,
    this.actualAmount = '0',
    required this.plannedDate,
    this.actualDate,
    this.status = 'Bekliyor',
    this.description,
    this.transactionId,
  });

  double get plannedAmountValue => double.tryParse(plannedAmount) ?? 0;
  double get actualAmountValue => double.tryParse(actualAmount) ?? 0;

  factory PaymentPlan.fromJson(Map<String, dynamic> json) => PaymentPlan(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        contractId: json['contractId'] as String?,
        title: json['title'] as String,
        type: json['type'] as String,
        plannedAmount: json['plannedAmount'] as String,
        actualAmount: (json['actualAmount'] as String?) ?? '0',
        plannedDate: json['plannedDate'] as String,
        actualDate: json['actualDate'] as String?,
        status: (json['status'] as String?) ?? 'Bekliyor',
        description: json['description'] as String?,
        transactionId: json['transactionId'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        if (contractId != null) 'contractId': contractId,
        'title': title,
        'type': type,
        'plannedAmount': plannedAmount,
        'actualAmount': actualAmount,
        'plannedDate': plannedDate,
        if (actualDate != null) 'actualDate': actualDate,
        'status': status,
        if (description != null) 'description': description,
        if (transactionId != null) 'transactionId': transactionId,
      };
}

const paymentPlanTypes = ['Gelir', 'Gider'];
const paymentPlanStatuses = ['Bekliyor', 'Ödendi', 'Gecikmiş', 'İptal'];
