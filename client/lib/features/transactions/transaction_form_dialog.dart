import 'package:flutter/material.dart';

import '../../core/models/project.dart';
import '../../core/models/transaction.dart';

Future<AppTransaction?> showTransactionFormDialog(
  BuildContext context, {
  required List<Project> projects,
  AppTransaction? existing,
  String? initialProjectId,
}) {
  return showDialog<AppTransaction>(
    context: context,
    builder: (context) => _TransactionFormDialog(
      projects: projects,
      existing: existing,
      initialProjectId: initialProjectId,
    ),
  );
}

class _TransactionFormDialog extends StatefulWidget {
  const _TransactionFormDialog({required this.projects, this.existing, this.initialProjectId});
  final List<Project> projects;
  final AppTransaction? existing;
  final String? initialProjectId;

  @override
  State<_TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<_TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _date;
  late final TextEditingController _description;
  late final TextEditingController _invoiceNumber;
  String? _projectId;
  late String _type;
  late String _isGrubu;
  late String _rayicGrubu;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId ?? (widget.projects.isNotEmpty ? widget.projects.first.id : null);
    _type = e?.type ?? 'Gider';
    _amount = TextEditingController(text: e?.amount ?? '');
    _date = TextEditingController(text: e?.date ?? DateTime.now().toIso8601String().split('T').first);
    _description = TextEditingController(text: e?.description ?? '');
    _invoiceNumber = TextEditingController(text: e?.invoiceNumber ?? '');
    _isGrubu = e?.isGrubu ?? isGrubuOptions.first;
    _rayicGrubu = e?.rayicGrubu ?? rayicGrubuOptions.first;
  }

  @override
  void dispose() {
    for (final c in [_amount, _date, _description, _invoiceNumber]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_date.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date.text = picked.toIso8601String().split('T').first);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null) return;
    final transaction = AppTransaction(
      id: widget.existing?.id ?? '',
      projectId: _projectId!,
      type: _type,
      amount: _amount.text.trim(),
      date: _date.text.trim(),
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      isGrubu: _isGrubu,
      rayicGrubu: _rayicGrubu,
      invoiceNumber: _invoiceNumber.text.trim().isEmpty ? null : _invoiceNumber.text.trim(),
      progressPaymentId: widget.existing?.progressPaymentId,
    );
    Navigator.of(context).pop(transaction);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni İşlem' : 'İşlemi Düzenle'),
      content: SizedBox(
        width: 440,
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
                      initialValue: _type,
                      decoration: const InputDecoration(labelText: 'Tür'),
                      items: const [
                        DropdownMenuItem(value: 'Gelir', child: Text('Gelir')),
                        DropdownMenuItem(value: 'Gider', child: Text('Gider')),
                      ],
                      onChanged: (v) => setState(() => _type = v ?? _type),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _amount,
                      decoration: const InputDecoration(labelText: 'Tutar'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _date,
                decoration: const InputDecoration(labelText: 'Tarih', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                readOnly: true,
                onTap: _pickDate,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _isGrubu,
                decoration: const InputDecoration(labelText: 'İş Grubu'),
                items: isGrubuOptions.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                onChanged: (v) => setState(() => _isGrubu = v ?? _isGrubu),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _rayicGrubu,
                decoration: const InputDecoration(labelText: 'Rayiç Grubu'),
                items: rayicGrubuOptions.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                onChanged: (v) => setState(() => _rayicGrubu = v ?? _rayicGrubu),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _invoiceNumber,
                decoration: const InputDecoration(labelText: 'Fatura No'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Açıklama'),
                maxLines: 2,
              ),
            ],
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
