import 'package:eska_proje_yonetim/core/calc/hakedis_calc.dart';
import 'package:eska_proje_yonetim/core/models/progress_payment.dart';
import 'package:eska_proje_yonetim/core/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

AppTransaction _tx({required String type, required String amount}) => AppTransaction(
      id: 'tx-$type-$amount',
      projectId: 'p1',
      type: type,
      amount: amount,
      date: '2026-01-01',
      isGrubu: 'Kaba İmalat',
      rayicGrubu: 'Malzeme',
    );

void main() {
  group('computeProgressPaymentPreview', () {
    test('matches the server-computed values for a normal payment', () {
      // Sunucuda aynı girdilerle gerçekten oluşturulmuş bir hakediş kaydının
      // sonucu (bkz. server/src/lib/hakedis.ts testleri): Gider 50.000,
      // Gelir 20.000, müteahhitlik %10, avans kesinti %20, kalan avans 10.000.
      final preview = computeProgressPaymentPreview(
        selectedTransactions: [
          _tx(type: 'Gider', amount: '50000'),
          _tx(type: 'Gelir', amount: '20000'),
        ],
        contractorFeeRate: 10,
        advanceDeductionRate: 20,
        remainingAdvance: RemainingAdvance(total: 10000, used: 0),
      );

      expect(preview.amount, 50000);
      expect(preview.receivedAmount, 20000);
      expect(preview.grossAmount, 55000);
      expect(preview.advanceDeductionRate, 20);
      expect(preview.advanceDeduction, 11000);
      expect(preview.netPayment, 44000);
    });

    test('forces the advance deduction rate to 0 once the advance is used up', () {
      final preview = computeProgressPaymentPreview(
        selectedTransactions: [_tx(type: 'Gider', amount: '30000')],
        contractorFeeRate: 0,
        advanceDeductionRate: 50,
        remainingAdvance: RemainingAdvance(total: 10000, used: 11000),
      );

      expect(preview.advanceDeductionRate, 0);
      expect(preview.advanceDeduction, 0);
      expect(preview.netPayment, preview.grossAmount);
    });

    test('ignores transactions that are not selected', () {
      final preview = computeProgressPaymentPreview(
        selectedTransactions: const [],
        contractorFeeRate: 15,
        advanceDeductionRate: 10,
        remainingAdvance: RemainingAdvance(total: 0, used: 0),
      );

      expect(preview.amount, 0);
      expect(preview.grossAmount, 0);
      expect(preview.netPayment, 0);
    });
  });

  group('ProgressPayment.fromJson', () {
    test('parses a real API response and derives the balance correctly', () {
      final payment = ProgressPayment.fromJson({
        'id': 'f3898a1b-c264-426c-9b37-3a75ba6a73af',
        'projectId': '398617fe-30e5-4763-8d22-ce60533147ed',
        'paymentNumber': 1,
        'date': '2026-01-05',
        'description': '1. Hakedis',
        'transactionIds': ['a', 'b'],
        'amount': '50000.00',
        'contractorFeeRate': '10.00',
        'grossAmount': '55000.00',
        'advanceDeductionRate': '20.00',
        'advanceDeduction': '11000.00',
        'netPayment': '44000.00',
        'receivedAmount': '20000.00',
        'status': 'Bekliyor',
      });

      expect(payment.grossAmountValue, 55000);
      expect(payment.netPaymentValue, 44000);
      expect(payment.receivedAmountValue, 20000);
      expect(payment.balanceValue, 24000);
    });

    test('toRequestJson omits the server-computed fields', () {
      final payment = ProgressPayment(
        id: '',
        projectId: 'p1',
        paymentNumber: 2,
        date: '2026-02-01',
        description: 'Test',
        transactionIds: const ['a'],
        contractorFeeRate: '5',
        advanceDeductionRate: '0',
      );

      final json = payment.toRequestJson();
      for (final field in ['amount', 'grossAmount', 'advanceDeduction', 'netPayment', 'receivedAmount']) {
        expect(json.containsKey(field), isFalse, reason: '$field istemciden gönderilmemeli');
      }
      expect(json['projectId'], 'p1');
      expect(json['transactionIds'], ['a']);
    });
  });
}
