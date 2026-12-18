import 'package:flutter/material.dart';

import '../../core/models/contract.dart';
import '../../core/models/payment_plan.dart';
import '../../core/models/project.dart';

Future<PaymentPlan?> showPaymentPlanFormDialog(
  BuildContext context, {
  required List<Project> projects,
  required List<Contract> contracts,
  PaymentPlan? existing,
  String? initialProjectId,
}) {
  return showDialog<PaymentPlan>(
    context: context,
    builder: (context) => _PaymentPlanFormDialog(
      projects: projects,
      contracts: contracts,
      existing: existing,
      initialProjectId: initialProjectId,
    ),
  );
}

class _PaymentPlanFormDialog extends StatefulWidget {
  const _PaymentPlanFormDialog({required this.projects, required this.contracts, this.existing, this.initialProjectId});
  final List<Project> projects;
  final List<Contract> contracts;
  final PaymentPlan? existing;
  final String? initialProjectId;

  @override
  State<_PaymentPlanFormDialog> createState() => _PaymentPlanFormDialogState();
}

class _PaymentPlanFormDialogState extends State<_PaymentPlanFormDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _projectId;
  String? _contractId;
  late final TextEditingController _title;
  late String _type;
  late final TextEditingController _plannedAmount;
  late final TextEditingController _actualAmount;
  late final TextEditingController _plannedDate;
  late final TextEditingController _actualDate;
  late String _status;
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId ?? (widget.projects.isNotEmpty ? widget.projects.first.id : null);
    _contractId = e?.contractId;
    _title = TextEditingController(text: e?.title ?? '');
    _type = e?.type ?? paymentPlanTypes.first;
    _plannedAmount = TextEditingController(text: e?.plannedAmount ?? '');
    _actualAmount = TextEditingController(text: e?.actualAmount ?? '0');
    _plannedDate = TextEditingController(text: e?.plannedDate ?? '');
    _actualDate = TextEditingController(text: e?.actualDate ?? '');
    _status = e?.status ?? paymentPlanStatuses.first;
    _description = TextEditingController(text: e?.description ?? '');
  }

  @override
  void dispose() {
    for (final c in [_title, _plannedAmount, _actualAmount, _plannedDate, _actualDate, _description]) {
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

  List<Contract> get _projectContracts => widget.contracts.where((c) => c.projectId == _projectId).toList();

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null) return;
    final plan = PaymentPlan(
      id: widget.existing?.id ?? '',
      projectId: _projectId!,
      contractId: _contractId,
      title: _title.text.trim(),
      type: _type,
      plannedAmount: _plannedAmount.text.trim(),
      actualAmount: _actualAmount.text.trim().isEmpty ? '0' : _actualAmount.text.trim(),
      plannedDate: _plannedDate.text.trim(),
      actualDate: _actualDate.text.trim().isEmpty ? null : _actualDate.text.trim(),
      status: _status,
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
    );
    Navigator.of(context).pop(plan);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Ödeme Planı' : 'Ödeme Planını Düzenle'),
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
                  onChanged: (v) => setState(() {
                    _projectId = v;
                    _contractId = null;
                  }),
                  validator: (v) => v == null ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _contractId,
                  decoration: const InputDecoration(labelText: 'Sözleşme (Opsiyonel)'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                    ..._projectContracts.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.title))),
                  ],
                  onChanged: (v) => setState(() => _contractId = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Başlık'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _type,
                        decoration: const InputDecoration(labelText: 'Tür'),
                        items: paymentPlanTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (v) => setState(() => _type = v ?? _type),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Durum'),
                        items: paymentPlanStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) => setState(() => _status = v ?? _status),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _plannedAmount,
                        decoration: const InputDecoration(labelText: 'Planlanan Tutar'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _actualAmount,
                        decoration: const InputDecoration(labelText: 'Gerçekleşen Tutar'),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _plannedDate,
                        decoration:
                            const InputDecoration(labelText: 'Planlanan Tarih', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_plannedDate),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _actualDate,
                        decoration:
                            const InputDecoration(labelText: 'Gerçekleşen Tarih', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_actualDate),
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
