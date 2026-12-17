import 'package:flutter/material.dart';

import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';
import '../../core/models/timesheet.dart';
import '../../core/models/transaction.dart' show isGrubuOptions;

Future<Timesheet?> showTimesheetFormDialog(
  BuildContext context, {
  required List<Project> projects,
  required List<Subcontractor> subcontractors,
  Timesheet? existing,
  String? initialProjectId,
}) {
  return showDialog<Timesheet>(
    context: context,
    builder: (context) => _TimesheetFormDialog(
      projects: projects,
      subcontractors: subcontractors,
      existing: existing,
      initialProjectId: initialProjectId,
    ),
  );
}

class _TimesheetFormDialog extends StatefulWidget {
  const _TimesheetFormDialog({
    required this.projects,
    required this.subcontractors,
    this.existing,
    this.initialProjectId,
  });
  final List<Project> projects;
  final List<Subcontractor> subcontractors;
  final Timesheet? existing;
  final String? initialProjectId;

  @override
  State<_TimesheetFormDialog> createState() => _TimesheetFormDialogState();
}

class _TimesheetFormDialogState extends State<_TimesheetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _date;
  late final TextEditingController _workerCount;
  late final TextEditingController _hours;
  late final TextEditingController _notes;
  String? _projectId;
  String? _subcontractorId;
  late String _isGrubu;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId ?? (widget.projects.isNotEmpty ? widget.projects.first.id : null);
    _subcontractorId = e?.subcontractorId;
    _date = TextEditingController(text: e?.date ?? DateTime.now().toIso8601String().split('T').first);
    _workerCount = TextEditingController(text: e?.workerCount.toString() ?? '');
    _hours = TextEditingController(text: e?.hours ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _isGrubu = e?.isGrubu ?? isGrubuOptions.first;
  }

  @override
  void dispose() {
    for (final c in [_date, _workerCount, _hours, _notes]) {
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
    if (picked != null) setState(() => _date.text = picked.toIso8601String().split('T').first);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null) return;
    final timesheet = Timesheet(
      id: widget.existing?.id ?? '',
      projectId: _projectId!,
      subcontractorId: _subcontractorId,
      date: _date.text.trim(),
      isGrubu: _isGrubu,
      workerCount: int.tryParse(_workerCount.text.trim()) ?? 0,
      hours: _hours.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    Navigator.of(context).pop(timesheet);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Puantaj Kaydı' : 'Puantaj Kaydını Düzenle'),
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
              DropdownButtonFormField<String?>(
                initialValue: _subcontractorId,
                decoration: const InputDecoration(labelText: 'Taşeron (opsiyonel)'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                  ...widget.subcontractors.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.name))),
                ],
                onChanged: (v) => setState(() => _subcontractorId = v),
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
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _workerCount,
                      decoration: const InputDecoration(labelText: 'İşçi Sayısı'),
                      keyboardType: TextInputType.number,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _hours,
                      decoration: const InputDecoration(labelText: 'Çalışma Saati'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                    ),
                  ),
                ],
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
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(onPressed: _submit, child: const Text('Kaydet')),
      ],
    );
  }
}
