/**
 * Hakediş (ilerleme ödemesi) hesaplama mantığı.
 *
 * Bu değerler eskiden yalnızca istemci tarafında (React formunda) hesaplanıp
 * sunucuya olduğu gibi gönderiliyordu — yani bir kullanıcı isteği elle
 * değiştirerek gerçek formülle uyuşmayan brüt/net tutarlar kaydedebilirdi.
 * Burada aynı formüller sunucu tarafında yeniden hesaplanır ve istemciden
 * gelen değerler yok sayılır; sadece girdi alanları (contractorFeeRate,
 * advanceDeductionRate, transactionIds) dikkate alınır.
 */

export interface TransactionAmount {
  id: string;
  type: "Gelir" | "Gider" | string;
  amount: string | number;
}

export interface RemainingAdvanceInput {
  /** Projenin toplam avans tutarı */
  totalAdvance: number;
  /** Bu hakediş dışındaki diğer hakedişlerde kullanılmış avans kesintileri toplamı */
  usedAdvance: number;
}

export interface RemainingAdvance {
  total: number;
  used: number;
  remaining: number;
}

export function calculateRemainingAdvance({ totalAdvance, usedAdvance }: RemainingAdvanceInput): RemainingAdvance {
  return {
    total: totalAdvance,
    used: usedAdvance,
    remaining: totalAdvance - usedAdvance,
  };
}

/** Seçilen transaction'lardan Gider toplamı (= hakediş Brüt Tutar'ın baz tutarı) */
export function sumExpenseAmount(transactions: TransactionAmount[]): number {
  return transactions
    .filter((t) => t.type === "Gider")
    .reduce((sum, t) => sum + Number(t.amount), 0);
}

/** Seçilen transaction'lardan Gelir toplamı (= Tahsil Edilen Tutar) */
export function sumIncomeAmount(transactions: TransactionAmount[]): number {
  return transactions
    .filter((t) => t.type === "Gelir")
    .reduce((sum, t) => sum + Number(t.amount), 0);
}

export interface ProgressPaymentCalcInput {
  /** Seçilen transaction'ların tamamı (yalnızca ilgili türden olanlar toplanır) */
  selectedTransactions: TransactionAmount[];
  contractorFeeRate: number;
  advanceDeductionRate: number;
  remainingAdvance: RemainingAdvance;
}

export interface ProgressPaymentCalcResult {
  amount: number;
  receivedAmount: number;
  grossAmount: number;
  advanceDeductionRate: number;
  advanceDeduction: number;
  netPayment: number;
}

export function computeProgressPayment({
  selectedTransactions,
  contractorFeeRate,
  advanceDeductionRate,
  remainingAdvance,
}: ProgressPaymentCalcInput): ProgressPaymentCalcResult {
  const amount = sumExpenseAmount(selectedTransactions);
  const receivedAmount = sumIncomeAmount(selectedTransactions);

  const grossAmount = amount + (amount * contractorFeeRate) / 100;

  // Kalan avans yoksa kesinti oranı sıfırlanır (istemcideki davranışla aynı)
  const effectiveAdvanceDeductionRate = remainingAdvance.remaining <= 0 ? 0 : advanceDeductionRate;
  const advanceDeduction = grossAmount * (effectiveAdvanceDeductionRate / 100);
  const netPayment = grossAmount - advanceDeduction;

  return {
    amount,
    receivedAmount,
    grossAmount,
    advanceDeductionRate: effectiveAdvanceDeductionRate,
    advanceDeduction,
    netPayment,
  };
}
