import '../models/transaction.dart';

/// Hakediş formüllerinin istemci tarafı önizlemesi.
///
/// Bu, yalnızca kullanıcıya anlık önizleme göstermek içindir — gerçek ve
/// kesin değerler kayıt sırasında sunucuda yeniden hesaplanır
/// (server/src/lib/hakedis.ts), istemciden gelen değerlere güvenilmez.
class RemainingAdvance {
  final double total;
  final double used;
  double get remaining => total - used;

  RemainingAdvance({required this.total, required this.used});
}

class ProgressPaymentPreview {
  final double amount;
  final double receivedAmount;
  final double grossAmount;
  final double advanceDeductionRate;
  final double advanceDeduction;
  final double netPayment;

  ProgressPaymentPreview({
    required this.amount,
    required this.receivedAmount,
    required this.grossAmount,
    required this.advanceDeductionRate,
    required this.advanceDeduction,
    required this.netPayment,
  });
}

double sumExpenseAmount(List<AppTransaction> transactions) => transactions
    .where((t) => t.type == 'Gider')
    .fold(0.0, (sum, t) => sum + (double.tryParse(t.amount) ?? 0));

double sumIncomeAmount(List<AppTransaction> transactions) => transactions
    .where((t) => t.type == 'Gelir')
    .fold(0.0, (sum, t) => sum + (double.tryParse(t.amount) ?? 0));

ProgressPaymentPreview computeProgressPaymentPreview({
  required List<AppTransaction> selectedTransactions,
  required double contractorFeeRate,
  required double advanceDeductionRate,
  required RemainingAdvance remainingAdvance,
}) {
  final amount = sumExpenseAmount(selectedTransactions);
  final receivedAmount = sumIncomeAmount(selectedTransactions);
  final grossAmount = amount + (amount * contractorFeeRate / 100);
  final effectiveRate = remainingAdvance.remaining <= 0 ? 0.0 : advanceDeductionRate;
  final advanceDeduction = grossAmount * (effectiveRate / 100);
  final netPayment = grossAmount - advanceDeduction;

  return ProgressPaymentPreview(
    amount: amount,
    receivedAmount: receivedAmount,
    grossAmount: grossAmount,
    advanceDeductionRate: effectiveRate,
    advanceDeduction: advanceDeduction,
    netPayment: netPayment,
  );
}
