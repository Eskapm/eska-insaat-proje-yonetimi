class ProgressPayment {
  final String id;
  final String projectId;
  final int paymentNumber;
  final String date;
  final String description;
  final String? workCompleted;
  final List<String> transactionIds;
  final String amount;
  final String contractorFeeRate;
  final String? grossAmount;
  final String advanceDeductionRate;
  final String? advanceDeduction;
  final String? netPayment;
  final String receivedAmount;
  final String status;
  final String? customerId;
  final String? linkedTransactionId;
  final String? dueDate;
  final String? notes;
  final DateTime? createdAt;

  ProgressPayment({
    required this.id,
    required this.projectId,
    required this.paymentNumber,
    required this.date,
    required this.description,
    this.workCompleted,
    this.transactionIds = const [],
    this.amount = '0',
    this.contractorFeeRate = '0',
    this.grossAmount,
    this.advanceDeductionRate = '0',
    this.advanceDeduction,
    this.netPayment,
    this.receivedAmount = '0',
    this.status = 'Bekliyor',
    this.customerId,
    this.linkedTransactionId,
    this.dueDate,
    this.notes,
    this.createdAt,
  });

  double get grossAmountValue => double.tryParse(grossAmount ?? amount) ?? 0;
  double get netPaymentValue => double.tryParse(netPayment ?? amount) ?? 0;
  double get receivedAmountValue => double.tryParse(receivedAmount) ?? 0;
  double get advanceDeductionValue => double.tryParse(advanceDeduction ?? '0') ?? 0;
  double get balanceValue => netPaymentValue - receivedAmountValue;
  bool get isApproved => linkedTransactionId != null;

  factory ProgressPayment.fromJson(Map<String, dynamic> json) => ProgressPayment(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        paymentNumber: json['paymentNumber'] as int,
        date: json['date'] as String,
        description: json['description'] as String? ?? '',
        workCompleted: json['workCompleted'] as String?,
        transactionIds: (json['transactionIds'] as List?)?.map((e) => e as String).toList() ?? const [],
        amount: (json['amount'] as String?) ?? '0',
        contractorFeeRate: (json['contractorFeeRate'] as String?) ?? '0',
        grossAmount: json['grossAmount'] as String?,
        advanceDeductionRate: (json['advanceDeductionRate'] as String?) ?? '0',
        advanceDeduction: json['advanceDeduction'] as String?,
        netPayment: json['netPayment'] as String?,
        receivedAmount: (json['receivedAmount'] as String?) ?? '0',
        status: json['status'] as String? ?? 'Bekliyor',
        customerId: json['customerId'] as String?,
        linkedTransactionId: json['linkedTransactionId'] as String?,
        dueDate: json['dueDate'] as String?,
        notes: json['notes'] as String?,
        createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null,
      );

  /// Sunucuya gönderilecek alanlar: amount/grossAmount/advanceDeduction/
  /// netPayment/receivedAmount sunucuda yeniden hesaplandığı için gönderilmez.
  Map<String, dynamic> toRequestJson() => {
        'projectId': projectId,
        'paymentNumber': paymentNumber,
        'date': date,
        'description': description,
        if (workCompleted != null) 'workCompleted': workCompleted,
        'transactionIds': transactionIds,
        'contractorFeeRate': contractorFeeRate,
        'advanceDeductionRate': advanceDeductionRate,
        'status': status,
        if (customerId != null) 'customerId': customerId,
        if (dueDate != null) 'dueDate': dueDate,
        if (notes != null) 'notes': notes,
      };
}

const progressPaymentStatuses = ['Bekliyor', 'Kısmi Ödendi', 'Ödendi'];
