import 'package:flutter/material.dart';

import '../../core/models/budget_item.dart';
import '../../core/models/project.dart';
import '../../core/models/transaction.dart' show isGrubuOptions, rayicGrubuOptions;

Future<BudgetItem?> showBudgetItemFormDialog(
  BuildContext context, {
  required List<Project> projects,
  BudgetItem? existing,
  String? initialProjectId,
}) {
  return showDialog<BudgetItem>(
    context: context,
    builder: (context) => _BudgetItemFormDialog(projects: projects, existing: existing, initialProjectId: initialProjectId),
  );
}

class _BudgetItemFormDialog extends StatefulWidget {
  const _BudgetItemFormDialog({required this.projects, this.existing, this.initialProjectId});
  final List<Project> projects;
  final BudgetItem? existing;
  final String? initialProjectId;

  @override
  State<_BudgetItemFormDialog> createState() => _BudgetItemFormDialogState();
}

class _BudgetItemFormDialogState extends State<_BudgetItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _quantity;
  late final TextEditingController _unit;
  late final TextEditingController _unitPrice;
  late final TextEditingController _startDate;
  late final TextEditingController _endDate;
  late final TextEditingController _progress;
  late final TextEditingController _actualQuantity;
  late final TextEditingController _actualUnitPrice;
  String? _projectId;
  late String _isGrubu;
  late String _rayicGrubu;
  late String _status;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId ?? (widget.projects.isNotEmpty ? widget.projects.first.id : null);
    _name = TextEditingController(text: e?.name ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _quantity = TextEditingController(text: e?.quantity ?? '');
    _unit = TextEditingController(text: e?.unit ?? '');
    _unitPrice = TextEditingController(text: e?.unitPrice ?? '');
    _startDate = TextEditingController(text: e?.startDate ?? '');
    _endDate = TextEditingController(text: e?.endDate ?? '');
    _progress = TextEditingController(text: e?.progress.toString() ?? '0');
    _actualQuantity = TextEditingController(text: e?.actualQuantity ?? '');
    _actualUnitPrice = TextEditingController(text: e?.actualUnitPrice ?? '');
    _isGrubu = e?.isGrubu ?? isGrubuOptions.first;
    _rayicGrubu = e?.rayicGrubu ?? rayicGrubuOptions.first;
    _status = e?.status ?? budgetItemStatuses.first;
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _quantity, _unit, _unitPrice, _startDate, _endDate, _progress, _actualQuantity, _actualUnitPrice]) {
      c.dispose();
    }
    super.dispose();
  }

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
    if (_projectId == null) return;
    final item = BudgetItem(
      id: widget.existing?.id ?? '',
      projectId: _projectId!,
      name: _name.text.trim(),
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      quantity: _quantity.text.trim(),
      unit: _unit.text.trim(),
      unitPrice: _unitPrice.text.trim(),
      isGrubu: _isGrubu,
      rayicGrubu: _rayicGrubu,
      startDate: _startDate.text.trim().isEmpty ? null : _startDate.text.trim(),
      endDate: _endDate.text.trim().isEmpty ? null : _endDate.text.trim(),
      status: _status,
      progress: int.tryParse(_progress.text.trim()) ?? 0,
      actualQuantity: _actualQuantity.text.trim().isEmpty ? null : _actualQuantity.text.trim(),
      actualUnitPrice: _actualUnitPrice.text.trim().isEmpty ? null : _actualUnitPrice.text.trim(),
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Bütçe Kalemi' : 'Bütçe Kalemini Düzenle'),
      content: SizedBox(
        width: 480,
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
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Kalem Adı'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _isGrubu,
                        decoration: const InputDecoration(labelText: 'İş Grubu'),
                        items: isGrubuOptions.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                        onChanged: (v) => setState(() => _isGrubu = v ?? _isGrubu),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _rayicGrubu,
                        decoration: const InputDecoration(labelText: 'Rayiç Grubu'),
                        items: rayicGrubuOptions.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                        onChanged: (v) => setState(() => _rayicGrubu = v ?? _rayicGrubu),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantity,
                        decoration: const InputDecoration(labelText: 'Miktar'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _unit,
                        decoration: const InputDecoration(labelText: 'Birim'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _unitPrice,
                        decoration: const InputDecoration(labelText: 'Birim Fiyat'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startDate,
                        decoration:
                            const InputDecoration(labelText: 'Başlangıç', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_startDate),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _endDate,
                        decoration:
                            const InputDecoration(labelText: 'Bitiş', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_endDate),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Durum'),
                        items: budgetItemStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) => setState(() => _status = v ?? _status),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _progress,
                        decoration: const InputDecoration(labelText: 'İlerleme (%)'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _actualQuantity,
                        decoration: const InputDecoration(labelText: 'Gerçekleşen Miktar'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _actualUnitPrice,
                        decoration: const InputDecoration(labelText: 'Gerçekleşen Birim Fiyat'),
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
