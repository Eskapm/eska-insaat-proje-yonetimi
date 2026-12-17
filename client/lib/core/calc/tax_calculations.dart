// Türk Vergi Sistemi Hesaplamaları — 2025 yılı vergi oranları.
//
// server/src/lib/taxCalculations.ts ile birebir aynı formülleri kullanır;
// bu dosya yalnızca Raporlar ekranındaki UI tarafı özet/gösterim amaçlıdır.

double calculateKDV(double amount, [double rate = 20]) => amount * rate / 100;

class IncomeTaxBracket {
  const IncomeTaxBracket({required this.min, required this.max, required this.rate});
  final double min;
  final double? max;
  final double rate;
}

const incomeTaxBrackets2025 = [
  IncomeTaxBracket(min: 0, max: 158000, rate: 15),
  IncomeTaxBracket(min: 158000, max: 330000, rate: 20),
  IncomeTaxBracket(min: 330000, max: 800000, rate: 27),
  IncomeTaxBracket(min: 800000, max: 4300000, rate: 35),
  IncomeTaxBracket(min: 4300000, max: null, rate: 40),
];

class IncomeTaxBracketDetail {
  IncomeTaxBracketDetail({required this.bracket, required this.income, required this.rate, required this.tax});
  final int bracket;
  final double income;
  final double rate;
  final double tax;
}

class IncomeTaxResult {
  IncomeTaxResult({required this.tax, required this.netIncome, required this.effectiveRate, required this.bracketDetails});
  final double tax;
  final double netIncome;
  final double effectiveRate;
  final List<IncomeTaxBracketDetail> bracketDetails;
}

IncomeTaxResult calculateIncomeTax(double income) {
  var totalTax = 0.0;
  final bracketDetails = <IncomeTaxBracketDetail>[];

  for (var i = 0; i < incomeTaxBrackets2025.length; i++) {
    final bracket = incomeTaxBrackets2025[i];
    final nextBracket = i + 1 < incomeTaxBrackets2025.length ? incomeTaxBrackets2025[i + 1] : null;

    if (income <= bracket.min) break;

    final bracketIncome =
        [income - bracket.min, nextBracket != null ? nextBracket.min - bracket.min : income - bracket.min].reduce((a, b) => a < b ? a : b);

    final bracketTax = bracketIncome * bracket.rate / 100;
    totalTax += bracketTax;

    bracketDetails.add(IncomeTaxBracketDetail(bracket: i + 1, income: bracketIncome, rate: bracket.rate, tax: bracketTax));

    if (bracket.max == null || income <= bracket.max!) break;
  }

  return IncomeTaxResult(
    tax: totalTax,
    netIncome: income - totalTax,
    effectiveRate: income > 0 ? totalTax / income * 100 : 0,
    bracketDetails: bracketDetails,
  );
}

double calculateCorporateTax(double profit, [double rate = 25]) => profit * rate / 100;

double calculateAdvanceTax(double quarterlyProfit) => calculateCorporateTax(quarterlyProfit, 25);

class TaxLineItem {
  const TaxLineItem({required this.amount, this.hasKDV = true});
  final double amount;
  final bool hasKDV;
}

class KdvSummary {
  KdvSummary({required this.collected, required this.paid, required this.netPayable});
  final double collected;
  final double paid;
  final double netPayable;
}

class TaxSummary {
  TaxSummary({
    required this.grossIncome,
    required this.grossExpense,
    required this.profit,
    required this.kdv,
    required this.incomeTaxAmount,
    required this.incomeTaxEffectiveRate,
    required this.corporateTax,
    required this.totalTaxBurden,
    required this.netProfit,
  });

  final double grossIncome;
  final double grossExpense;
  final double profit;
  final KdvSummary kdv;
  final double incomeTaxAmount;
  final double incomeTaxEffectiveRate;
  final double corporateTax;
  final double totalTaxBurden;
  final double netProfit;
}

TaxSummary calculateTaxSummary(
  List<TaxLineItem> incomes,
  List<TaxLineItem> expenses, {
  bool isCompany = true,
}) {
  final grossIncome = incomes.fold<double>(0, (sum, item) => sum + item.amount);
  final incomeKDV = incomes.fold<double>(0, (sum, item) => sum + (item.hasKDV ? calculateKDV(item.amount) : 0));

  final grossExpense = expenses.fold<double>(0, (sum, item) => sum + item.amount);
  final expenseKDV = expenses.fold<double>(0, (sum, item) => sum + (item.hasKDV ? calculateKDV(item.amount) : 0));

  final netKDV = incomeKDV - expenseKDV;
  final profit = grossIncome - grossExpense;

  var incomeTax = 0.0;
  var effectiveRate = 0.0;
  var corporateTax = 0.0;

  if (isCompany) {
    corporateTax = calculateCorporateTax(profit);
  } else {
    final result = calculateIncomeTax(profit);
    incomeTax = result.tax;
    effectiveRate = result.effectiveRate;
  }

  final totalTaxBurden = netKDV + (isCompany ? corporateTax : incomeTax);
  final netProfit = profit - totalTaxBurden;

  return TaxSummary(
    grossIncome: grossIncome,
    grossExpense: grossExpense,
    profit: profit,
    kdv: KdvSummary(collected: incomeKDV, paid: expenseKDV, netPayable: netKDV),
    incomeTaxAmount: incomeTax,
    incomeTaxEffectiveRate: effectiveRate,
    corporateTax: corporateTax,
    totalTaxBurden: totalTaxBurden,
    netProfit: netProfit,
  );
}
