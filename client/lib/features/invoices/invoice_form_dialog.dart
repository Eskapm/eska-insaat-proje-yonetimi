import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/customer.dart';
import '../../core/models/invoice.dart';
import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';

Future<Invoice?> showInvoiceFormDialog(
  BuildContext context, {
  required List<Project> projects,
  required List<Customer> customers,
  required List<Subcontractor> subcontractors,
  Invoice? existing,
}) {
  return showDialog<Invoice>(
    context: context,
    builder: (context) => _InvoiceFormDialog(
      projects: projects,
      customers: customers,
      subcontractors: subcontractors,
      existing: existing,
    ),
  );
}

class _InvoiceFormDialog extends StatefulWidget {
  const _InvoiceFormDialog({
    required this.projects,
    required this.customers,
    required this.subcontractors,
    this.existing,
  });
  final List<Project> projects;
  final List<Customer> customers;
  final List<Subcontractor> subcontractors;
  final Invoice? existing;

  @override
  State<_InvoiceFormDialog> createState() => _InvoiceFormDialogState();
}

class _InvoiceFormDialogState extends State<_InvoiceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _invoiceNumber;
  late final TextEditingController _date;
  late final TextEditingController _dueDate;
  late final TextEditingController _subtotal;
  late final TextEditingController _paidAmount;
  late final TextEditingController _description;
  late final TextEditingController _notes;
  String? _projectId;
  String? _customerId;
  String? _subcontractorId;
  late String _type;
  late String _taxRate;
  late String _status;

  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId;
    _customerId = e?.customerId;
    _subcontractorId = e?.subcontractorId;
    _type = e?.type ?? 'Satış';
    _invoiceNumber = TextEditingController(text: e?.invoiceNumber ?? '');
    _date = TextEditingController(text: e?.date ?? DateTime.now().toIso8601String().split('T').first);
    _dueDate = TextEditingController(text: e?.dueDate ?? '');
    _subtotal = TextEditingController(text: e?.subtotal ?? '');
    _paidAmount = TextEditingController(text: e?.paidAmount ?? '0');
    _description = TextEditingController(text: e?.description ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _taxRate = e?.taxRate ?? '20';
    _status = e?.status ?? 'Ödenmedi';
    _subtotal.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_invoiceNumber, _date, _dueDate, _subtotal, _paidAmount, _description, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _subtotalValue => double.tryParse(_subtotal.text.trim().replaceAll(',', '.')) ?? 0;
  double get _taxRateValue => double.tryParse(_taxRate) ?? 0;
  double get _taxAmountValue => _subtotalValue * _taxRateValue / 100;
  double get _totalValue => _subtotalValue + _taxAmountValue;

  Future<void> _pickDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => controller.text = picked.toIso8601String().split('T').first);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final invoice = Invoice(
      id: widget.existing?.id ?? '',
      invoiceNumber: _invoiceNumber.text.trim(),
      type: _type,
      projectId: _projectId,
      customerId: _type == 'Satış' ? _customerId : null,
      subcontractorId: _type == 'Alış' ? _subcontractorId : null,
      date: _date.text.trim(),
      dueDate: _dueDate.text.trim().isEmpty ? null : _dueDate.text.trim(),
      subtotal: _subtotalValue.toStringAsFixed(2),
      taxRate: _taxRate,
      taxAmount: _taxAmountValue.toStringAsFixed(2),
      total: _totalValue.toStringAsFixed(2),
      status: _status,
      paidAmount: _paidAmount.text.trim().isEmpty ? '0' : _paidAmount.text.trim(),
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    Navigator.of(context).pop(invoice);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Fatura' : 'Faturayı Düzenle'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _invoiceNumber,
                        decoration: const InputDecoration(labelText: 'Fatura No'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _type,
                        decoration: const InputDecoration(labelText: 'Tür'),
                        items: invoiceTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (v) => setState(() => _type = v ?? _type),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _projectId,
                  decoration: const InputDecoration(labelText: 'Proje (opsiyonel)'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                    ...widget.projects.map((p) => DropdownMenuItem<String?>(value: p.id, child: Text(p.name))),
                  ],
                  onChanged: (v) => setState(() => _projectId = v),
                ),
                const SizedBox(height: 12),
                if (_type == 'Satış')
                  DropdownButtonFormField<String?>(
                    initialValue: _customerId,
                    decoration: const InputDecoration(labelText: 'Müşteri'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                      ...widget.customers.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.displayName))),
                    ],
                    onChanged: (v) => setState(() => _customerId = v),
                  )
                else
                  DropdownButtonFormField<String?>(
                    initialValue: _subcontractorId,
                    decoration: const InputDecoration(labelText: 'Taşeron'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                      ...widget.subcontractors.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.name))),
                    ],
                    onChanged: (v) => setState(() => _subcontractorId = v),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _date,
                        decoration:
                            const InputDecoration(labelText: 'Tarih', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_date),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _dueDate,
                        decoration: const InputDecoration(
                          labelText: 'Vade Tarihi',
                          suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                        readOnly: true,
                        onTap: () => _pickDate(_dueDate),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _subtotal,
                        decoration: const InputDecoration(labelText: 'Tutar (KDV Hariç)'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _taxRate,
                        decoration: const InputDecoration(labelText: 'KDV Oranı (%)'),
                        items: invoiceTaxRates.map((r) => DropdownMenuItem(value: r, child: Text('%$r'))).toList(),
                        onChanged: (v) => setState(() => _taxRate = v ?? _taxRate),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('KDV Tutarı: ${_currency.format(_taxAmountValue)}', style: const TextStyle(fontSize: 12.5)),
                      Text(
                        'Toplam: ${_currency.format(_totalValue)}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Ödeme Durumu'),
                        items: invoiceStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) => setState(() => _status = v ?? _status),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _paidAmount,
                        decoration: const InputDecoration(labelText: 'Ödenen Tutar'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(labelText: 'Notlar'),
                  maxLines: 2,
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
}
