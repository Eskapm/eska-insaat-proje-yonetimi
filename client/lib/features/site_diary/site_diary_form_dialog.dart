import 'package:flutter/material.dart';

import '../../core/models/project.dart';
import '../../core/models/site_diary.dart';

Future<SiteDiaryEntry?> showSiteDiaryFormDialog(
  BuildContext context, {
  required List<Project> projects,
  SiteDiaryEntry? existing,
  String? initialProjectId,
}) {
  return showDialog<SiteDiaryEntry>(
    context: context,
    builder: (context) => _SiteDiaryFormDialog(projects: projects, existing: existing, initialProjectId: initialProjectId),
  );
}

class _SiteDiaryFormDialog extends StatefulWidget {
  const _SiteDiaryFormDialog({required this.projects, this.existing, this.initialProjectId});
  final List<Project> projects;
  final SiteDiaryEntry? existing;
  final String? initialProjectId;

  @override
  State<_SiteDiaryFormDialog> createState() => _SiteDiaryFormDialogState();
}

class _SiteDiaryFormDialogState extends State<_SiteDiaryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _date;
  late final TextEditingController _weather;
  late final TextEditingController _workDone;
  late final TextEditingController _materialsUsed;
  late final TextEditingController _totalWorkers;
  late final TextEditingController _issues;
  late final TextEditingController _notes;
  String? _projectId;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId ?? (widget.projects.isNotEmpty ? widget.projects.first.id : null);
    _date = TextEditingController(text: e?.date ?? DateTime.now().toIso8601String().split('T').first);
    _weather = TextEditingController(text: e?.weather ?? '');
    _workDone = TextEditingController(text: e?.workDone ?? '');
    _materialsUsed = TextEditingController(text: e?.materialsUsed ?? '');
    _totalWorkers = TextEditingController(text: e?.totalWorkers?.toString() ?? '');
    _issues = TextEditingController(text: e?.issues ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    for (final c in [_date, _weather, _workDone, _materialsUsed, _totalWorkers, _issues, _notes]) {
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
    final entry = SiteDiaryEntry(
      id: widget.existing?.id ?? '',
      projectId: _projectId!,
      date: _date.text.trim(),
      weather: _weather.text.trim().isEmpty ? null : _weather.text.trim(),
      workDone: _workDone.text.trim(),
      materialsUsed: _materialsUsed.text.trim().isEmpty ? null : _materialsUsed.text.trim(),
      totalWorkers: int.tryParse(_totalWorkers.text.trim()),
      issues: _issues.text.trim().isEmpty ? null : _issues.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Şantiye Günlüğü' : 'Şantiye Günlüğünü Düzenle'),
      content: SizedBox(
        width: 460,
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
                      child: TextFormField(
                        controller: _date,
                        decoration:
                            const InputDecoration(labelText: 'Tarih', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: _pickDate,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _weather,
                        decoration: const InputDecoration(labelText: 'Hava Durumu'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _workDone,
                  decoration: const InputDecoration(labelText: 'Yapılan İşler'),
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _materialsUsed,
                  decoration: const InputDecoration(labelText: 'Kullanılan Malzemeler'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _totalWorkers,
                  decoration: const InputDecoration(labelText: 'Toplam İşçi Sayısı'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _issues,
                  decoration: const InputDecoration(labelText: 'Sorunlar / Aksaklıklar'),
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
