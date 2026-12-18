import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/contract.dart';
import '../../core/models/customer.dart';
import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';

class ContractFormResult {
  ContractFormResult(this.contract, this.lineItems);
  final Contract contract;
  final List<ContractLineItem> lineItems;
}

Future<ContractFormResult?> showContractFormDialog(
  BuildContext context, {
  required List<Project> projects,
  required List<Customer> customers,
  required List<Subcontractor> subcontractors,
  Contract? existing,
  List<ContractLineItem> existingLineItems = const [],
  String? initialProjectId,
}) {
  return showDialog<ContractFormResult>(
    context: context,
    builder: (context) => _ContractFormDialog(
      projects: projects,
      customers: customers,
      subcontractors: subcontractors,
      existing: existing,
      existingLineItems: existingLineItems,
      initialProjectId: initialProjectId,
    ),
  );
}

class _ContractFormDialog extends StatefulWidget {
  const _ContractFormDialog({
    required this.projects,
    required this.customers,
    required this.subcontractors,
    this.existing,
    this.existingLineItems = const [],
    this.initialProjectId,
  });

  final List<Project> projects;
  final List<Customer> customers;
  final List<Subcontractor> subcontractors;
  final Contract? existing;
  final List<ContractLineItem> existingLineItems;
  final String? initialProjectId;

  @override
  State<_ContractFormDialog> createState() => _ContractFormDialogState();
}

class _ContractFormDialogState extends State<_ContractFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);

  String? _projectId;
  late String _partyType;
  String? _relatedPartyId;
  late final TextEditingController _contractNumber;
  late final TextEditingController _title;
  String? _contractType;
  late final TextEditingController _totalAmount;
  late final TextEditingController _signDate;
  late String _status;
  late final TextEditingController _profitMargin;
  late final TextEditingController _advancePaymentRate;
  late final TextEditingController _advanceDeductionRate;
  late final TextEditingController _retentionRate;
  String? _paymentMethod;
  late final TextEditingController _description;
  late final TextEditingController _terms;
  late final TextEditingController _notes;

  bool _isInvoiced = false;
  int _vatRate = 20;
  late List<ContractLineItem> _lineItems;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId ?? (widget.projects.isNotEmpty ? widget.projects.first.id : null);
    _partyType = e?.partyType ?? contractPartyTypes.first;
    _relatedPartyId = e?.relatedPartyId;
    _contractNumber = TextEditingController(text: e?.contractNumber ?? '');
    _title = TextEditingController(text: e?.title ?? '');
    _contractType = e?.contractType;
    _totalAmount = TextEditingController(text: e?.totalAmount ?? '');
    _signDate = TextEditingController(text: e?.signDate ?? '');
    _status = e?.status ?? contractStatuses.first;
    _profitMargin = TextEditingController(text: e?.profitMargin ?? '0');
    _advancePaymentRate = TextEditingController(text: e?.advancePaymentRate ?? '0');
    _advanceDeductionRate = TextEditingController(text: e?.advanceDeductionRate ?? '0');
    _retentionRate = TextEditingController(text: e?.retentionRate ?? '0');
    _paymentMethod = e?.paymentMethod;
    _description = TextEditingController(text: e?.description ?? '');
    _terms = TextEditingController(text: e?.terms ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _isInvoiced = e?.isInvoiced ?? false;
    _vatRate = e?.vatRate ?? 20;
    _lineItems = List.of(widget.existingLineItems);
  }

  @override
  void dispose() {
    for (final c in [
      _contractNumber,
      _title,
      _totalAmount,
      _signDate,
      _profitMargin,
      _advancePaymentRate,
      _advanceDeductionRate,
      _retentionRate,
      _description,
      _terms,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isBirimFiyatli => _contractType == 'Birim Fiyatlı';

  double get _subtotal => _lineItems.fold<double>(0, (sum, i) => sum + i.totalValue);
  double get _vatAmount => _isInvoiced ? _subtotal * _vatRate / 100 : 0;
  double get _grandTotal => _subtotal + _vatAmount;

  Future<void> _pickDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => controller.text = picked.toIso8601String().split('T').first);
  }

  void _addLineItem() {
    setState(() {
      _lineItems = [
        ..._lineItems,
        ContractLineItem(sequenceNo: _lineItems.length + 1, itemName: '', unit: '', quantity: '0', unitPrice: '0', total: '0'),
      ];
    });
  }

  void _removeLineItem(int index) {
    setState(() {
      final updated = List.of(_lineItems)..removeAt(index);
      _lineItems = [for (var i = 0; i < updated.length; i++) _withSequence(updated[i], i + 1)];
    });
  }

  ContractLineItem _withSequence(ContractLineItem item, int seq) => ContractLineItem(
        id: item.id,
        contractId: item.contractId,
        sequenceNo: seq,
        itemName: item.itemName,
        unit: item.unit,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        total: item.total,
      );

  void _updateLineItem(int index, {String? itemName, String? unit, String? quantity, String? unitPrice}) {
    setState(() {
      final current = _lineItems[index];
      final newQuantity = quantity ?? current.quantity;
      final newUnitPrice = unitPrice ?? current.unitPrice;
      final total = (double.tryParse(newQuantity) ?? 0) * (double.tryParse(newUnitPrice) ?? 0);
      _lineItems = [
        ..._lineItems.sublist(0, index),
        ContractLineItem(
          id: current.id,
          contractId: current.contractId,
          sequenceNo: current.sequenceNo,
          itemName: itemName ?? current.itemName,
          unit: unit ?? current.unit,
          quantity: newQuantity,
          unitPrice: newUnitPrice,
          total: total.toStringAsFixed(2),
        ),
        ..._lineItems.sublist(index + 1),
      ];
    });
  }

  List<dynamic> get _relatedPartyOptions => _partyType == 'Müşteri' ? widget.customers : widget.subcontractors;

  String _relatedPartyLabel(dynamic party) => party is Customer ? party.displayName : (party as Subcontractor).name;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null) return;

    final totalAmount = _isBirimFiyatli ? _grandTotal.toStringAsFixed(2) : _totalAmount.text.trim();

    final contract = Contract(
      id: widget.existing?.id ?? '',
      projectId: _projectId!,
      partyType: _partyType,
      relatedPartyId: _relatedPartyId,
      contractNumber: _contractNumber.text.trim().isEmpty ? null : _contractNumber.text.trim(),
      title: _title.text.trim(),
      contractType: _contractType,
      totalAmount: totalAmount.isEmpty ? '0' : totalAmount,
      signDate: _signDate.text.trim().isEmpty ? null : _signDate.text.trim(),
      status: _status,
      advancePaymentRate: _advancePaymentRate.text.trim().isEmpty ? '0' : _advancePaymentRate.text.trim(),
      advanceDeductionRate: _advanceDeductionRate.text.trim().isEmpty ? '0' : _advanceDeductionRate.text.trim(),
      retentionRate: _retentionRate.text.trim().isEmpty ? '0' : _retentionRate.text.trim(),
      profitMargin: _profitMargin.text.trim().isEmpty ? '0' : _profitMargin.text.trim(),
      paymentMethod: _paymentMethod,
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      terms: _terms.text.trim().isEmpty ? null : _terms.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      isInvoiced: _isInvoiced,
      vatRate: _vatRate,
      subtotal: _isBirimFiyatli ? _subtotal.toStringAsFixed(2) : '0',
      vatAmount: _isBirimFiyatli ? _vatAmount.toStringAsFixed(2) : '0',
    );

    Navigator.of(context).pop(ContractFormResult(contract, _isBirimFiyatli ? _lineItems : const []));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Sözleşme' : 'Sözleşmeyi Düzenle'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _projectId,
                  decoration: const InputDecoration(labelText: 'Proje'),
                  items: widget.projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
                  onChanged: (v) => setState(() => _projectId = v),
                  validator: (v) => v == null ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _partyType,
                        decoration: const InputDecoration(labelText: 'Sözleşme Tarafı'),
                        items: contractPartyTypes.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                        onChanged: (v) => setState(() {
                          _partyType = v ?? _partyType;
                          _relatedPartyId = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _relatedPartyId,
                        decoration: InputDecoration(labelText: _partyType == 'Müşteri' ? 'Müşteri' : 'Taşeron/Tedarikçi'),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                          ..._relatedPartyOptions.map(
                            (p) => DropdownMenuItem<String?>(value: p.id as String, child: Text(_relatedPartyLabel(p))),
                          ),
                        ],
                        onChanged: (v) => setState(() => _relatedPartyId = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _contractNumber,
                        decoration: const InputDecoration(labelText: 'Sözleşme No'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _title,
                        decoration: const InputDecoration(labelText: 'Sözleşme Başlığı'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _contractType,
                  decoration: const InputDecoration(labelText: 'Sözleşme Türü'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                    ...contractTypes.map((t) => DropdownMenuItem<String?>(value: t, child: Text(t))),
                  ],
                  onChanged: (v) => setState(() => _contractType = v),
                ),
                const SizedBox(height: 12),
                if (_isBirimFiyatli) _buildLineItemsEditor() else _buildAmountField(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _signDate,
                        decoration:
                            const InputDecoration(labelText: 'İmza Tarihi', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_signDate),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Durum'),
                        items: contractStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) => setState(() => _status = v ?? _status),
                      ),
                    ),
                  ],
                ),
                if (_contractType == 'Maliyet + Kar') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _profitMargin,
                    decoration: const InputDecoration(labelText: 'Kar Marjı (%)'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _advancePaymentRate,
                        decoration: const InputDecoration(labelText: 'Avans Oranı (%)'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _advanceDeductionRate,
                        decoration: const InputDecoration(labelText: 'Avans Kesinti Oranı (%)'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _retentionRate,
                        decoration: const InputDecoration(labelText: 'Teminat Kesinti Oranı (%)'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(labelText: 'Ödeme Yöntemi'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                    ...paymentMethods.map((m) => DropdownMenuItem<String?>(value: m, child: Text(m))),
                  ],
                  onChanged: (v) => setState(() => _paymentMethod = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _terms,
                  decoration: const InputDecoration(labelText: 'Sözleşme Maddeleri'),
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

  Widget _buildAmountField() {
    return TextFormField(
      controller: _totalAmount,
      decoration: const InputDecoration(labelText: 'Sözleşme Bedeli (TL)'),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
    );
  }

  Widget _buildLineItemsEditor() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('İş Kalemleri', style: TextStyle(fontWeight: FontWeight.w600))),
              TextButton.icon(onPressed: _addLineItem, icon: const Icon(Icons.add, size: 18), label: const Text('Kalem Ekle')),
            ],
          ),
          for (var i = 0; i < _lineItems.length; i++) _buildLineItemRow(i),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            value: _isInvoiced,
            title: const Text('İş Faturalı'),
            onChanged: (v) => setState(() => _isInvoiced = v ?? false),
          ),
          if (_isInvoiced)
            DropdownButtonFormField<int>(
              initialValue: _vatRate,
              decoration: const InputDecoration(labelText: 'KDV Oranı (%)'),
              items: vatRates.map((r) => DropdownMenuItem(value: r, child: Text('%$r'))).toList(),
              onChanged: (v) => setState(() => _vatRate = v ?? _vatRate),
            ),
          const Divider(height: 24),
          _summaryRow('Ara Toplam', _subtotal),
          if (_isInvoiced) _summaryRow('KDV Tutarı', _vatAmount),
          _summaryRow('Genel Toplam', _grandTotal, bold: true),
        ],
      ),
    );
  }

  Widget _buildLineItemRow(int index) {
    final item = _lineItems[index];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 28, child: Text('${item.sequenceNo}')),
          Expanded(
            flex: 3,
            child: TextFormField(
              initialValue: item.itemName,
              decoration: const InputDecoration(labelText: 'İş Kalemi', isDense: true),
              onChanged: (v) => _updateLineItem(index, itemName: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 1,
            child: TextFormField(
              initialValue: item.unit,
              decoration: const InputDecoration(labelText: 'Birim', isDense: true),
              onChanged: (v) => _updateLineItem(index, unit: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 1,
            child: TextFormField(
              initialValue: item.quantity,
              decoration: const InputDecoration(labelText: 'Miktar', isDense: true),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => _updateLineItem(index, quantity: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 1,
            child: TextFormField(
              initialValue: item.unitPrice,
              decoration: const InputDecoration(labelText: 'B.Fiyat', isDense: true),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => _updateLineItem(index, unitPrice: v),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 90,
            child: Text(_currency.format(item.totalValue), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12.5)),
          ),
          IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => _removeLineItem(index)),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(_currency.format(value), style: style),
        ],
      ),
    );
  }
}
