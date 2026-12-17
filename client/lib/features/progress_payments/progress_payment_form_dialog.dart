import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/calc/hakedis_calc.dart';
import '../../core/models/progress_payment.dart';
import '../../core/models/project.dart';
import '../../core/models/transaction.dart';

Future<ProgressPayment?> showProgressPaymentFormDialog(
  BuildContext context, {
  required List<Project> projects,
  required List<AppTransaction> allTransactions,
  required List<ProgressPayment> allPayments,
  ProgressPayment? existing,
  String? initialProjectId,
}) {
  return showDialog<ProgressPayment>(
    context: context,
    builder: (context) => _ProgressPaymentFormDialog(
      projects: projects,
      allTransactions: allTransactions,
      allPayments: allPayments,
      existing: existing,
      initialProjectId: initialProjectId,
    ),
  );
}

class _ProgressPaymentFormDialog extends StatefulWidget {
  const _ProgressPaymentFormDialog({
    required this.projects,
    required this.allTransactions,
    required this.allPayments,
    this.existing,
    this.initialProjectId,
  });

  final List<Project> projects;
  final List<AppTransaction> allTransactions;
  final List<ProgressPayment> allPayments;
  final ProgressPayment? existing;
  final String? initialProjectId;

  @override
  State<_ProgressPaymentFormDialog> createState() => _ProgressPaymentFormDialogState();
}

class _ProgressPaymentFormDialogState extends State<_ProgressPaymentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);

  late final TextEditingController _description;
  late final TextEditingController _contractorFeeRate;
  late final TextEditingController _advanceDeductionRate;
  late final TextEditingController _paymentNumber;

  String? _projectId;
  DateTime _date = DateTime.now();
  String _status = progressPaymentStatuses.first;
  final Set<String> _selectedTransactionIds = {};

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId ?? (widget.projects.isNotEmpty ? widget.projects.first.id : null);
    _date = e != null ? (DateTime.tryParse(e.date) ?? DateTime.now()) : DateTime.now();
    _status = e?.status ?? progressPaymentStatuses.first;
    _description = TextEditingController(text: e?.description ?? '');
    _contractorFeeRate = TextEditingController(text: e?.contractorFeeRate ?? '0');
    _advanceDeductionRate = TextEditingController(text: e?.advanceDeductionRate ?? '0');
    _paymentNumber = TextEditingController(text: '${e?.paymentNumber ?? _nextPaymentNumber(_projectId)}');
    _selectedTransactionIds.addAll(e?.transactionIds ?? const []);

    _contractorFeeRate.addListener(() => setState(() {}));
    _advanceDeductionRate.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _description.dispose();
    _contractorFeeRate.dispose();
    _advanceDeductionRate.dispose();
    _paymentNumber.dispose();
    super.dispose();
  }

  int _nextPaymentNumber(String? projectId) {
    if (projectId == null) return 1;
    final existingCount = widget.allPayments.where((p) => p.projectId == projectId).length;
    return existingCount + 1;
  }

  List<AppTransaction> get _projectTransactions {
    if (_projectId == null) return const [];
    return widget.allTransactions
        .where((t) =>
            t.projectId == _projectId &&
            (t.progressPaymentId == null || t.progressPaymentId == widget.existing?.id))
        .toList();
  }

  RemainingAdvance get _remainingAdvance {
    final project = widget.projects.where((p) => p.id == _projectId).firstOrNull;
    final totalAdvance = double.tryParse(project?.advancePayment ?? '0') ?? 0;
    final usedAdvance = widget.allPayments
        .where((p) => p.projectId == _projectId && p.id != widget.existing?.id)
        .fold(0.0, (sum, p) => sum + p.advanceDeductionValue);
    return RemainingAdvance(total: totalAdvance, used: usedAdvance);
  }

  ProgressPaymentPreview get _preview {
    final selected = _projectTransactions.where((t) => _selectedTransactionIds.contains(t.id)).toList();
    return computeProgressPaymentPreview(
      selectedTransactions: selected,
      contractorFeeRate: double.tryParse(_contractorFeeRate.text.replaceAll(',', '.')) ?? 0,
      advanceDeductionRate: double.tryParse(_advanceDeductionRate.text.replaceAll(',', '.')) ?? 0,
      remainingAdvance: _remainingAdvance,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null) return;

    final payment = ProgressPayment(
      id: widget.existing?.id ?? '',
      projectId: _projectId!,
      paymentNumber: int.tryParse(_paymentNumber.text) ?? 1,
      date: DateFormat('yyyy-MM-dd').format(_date),
      description: _description.text.trim(),
      transactionIds: _selectedTransactionIds.toList(),
      contractorFeeRate: _contractorFeeRate.text.trim().isEmpty ? '0' : _contractorFeeRate.text.trim(),
      advanceDeductionRate: _advanceDeductionRate.text.trim().isEmpty ? '0' : _advanceDeductionRate.text.trim(),
      status: _status,
    );
    Navigator.of(context).pop(payment);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _remainingAdvance;
    final preview = _preview;
    final transactions = _projectTransactions;

    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Hakediş' : 'Hakedişi Düzenle'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _projectId,
                  decoration: const InputDecoration(labelText: 'Proje'),
                  items: widget.projects
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) => setState(() {
                    _projectId = v;
                    _selectedTransactionIds.clear();
                    _paymentNumber.text = '${_nextPaymentNumber(v)}';
                  }),
                  validator: (v) => v == null ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _paymentNumber,
                        decoration: const InputDecoration(labelText: 'Hakediş No'),
                        keyboardType: TextInputType.number,
                        validator: (v) => (v == null || int.tryParse(v) == null) ? 'Geçersiz' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Tarih'),
                          child: Text(DateFormat('dd.MM.yyyy').format(_date)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 16),
                Text('İlgili İşlemler', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: transactions.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Bu projede bağlanabilecek işlem yok'),
                        )
                      : ListView(
                          shrinkWrap: true,
                          children: transactions.map((t) {
                            final isIncome = t.type == 'Gelir';
                            return CheckboxListTile(
                              dense: true,
                              value: _selectedTransactionIds.contains(t.id),
                              onChanged: (checked) => setState(() {
                                if (checked == true) {
                                  _selectedTransactionIds.add(t.id);
                                } else {
                                  _selectedTransactionIds.remove(t.id);
                                }
                              }),
                              title: Text(
                                '${_currency.format(double.tryParse(t.amount) ?? 0)}  •  ${t.description ?? t.isGrubu}',
                                style: const TextStyle(fontSize: 13),
                              ),
                              secondary: Icon(
                                isIncome ? Icons.arrow_upward : Icons.arrow_downward,
                                color: isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                                size: 18,
                              ),
                            );
                          }).toList(),
                        ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _contractorFeeRate,
                        decoration: const InputDecoration(labelText: 'Müteahhitlik Oranı (%)'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _advanceDeductionRate,
                        decoration: InputDecoration(
                          labelText: 'Avans Kesinti Oranı (%)',
                          helperText: remaining.remaining <= 0 ? 'Proje avansı tükenmiştir' : null,
                        ),
                        enabled: remaining.remaining > 0,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                  ],
                ),
                if (remaining.total > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      children: [
                        _kv('Toplam Avans', _currency.format(remaining.total)),
                        _kv('Kullanılan', '-${_currency.format(remaining.used)}'),
                        _kv('Kalan Avans', _currency.format(remaining.remaining), bold: true),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Durum'),
                  items: progressPaymentStatuses
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setState(() => _status = v ?? _status),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Column(
                    children: [
                      _kv('Harcama Tutarı', _currency.format(preview.amount)),
                      _kv('Brüt Tutar', _currency.format(preview.grossAmount), bold: true),
                      _kv('Avans Kesintisi', '-${_currency.format(preview.advanceDeduction)}'),
                      _kv('Net Ödeme', _currency.format(preview.netPayment), bold: true),
                      _kv('Tahsil Edilen', _currency.format(preview.receivedAmount)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(onPressed: _submit, child: const Text('Kaydet')),
      ],
    );
  }

  Widget _kv(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
          Text(
            value,
            style: TextStyle(fontSize: 12.5, fontWeight: bold ? FontWeight.bold : FontWeight.normal),
          ),
        ],
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
