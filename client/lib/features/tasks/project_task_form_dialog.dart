import 'package:flutter/material.dart';

import '../../core/models/project.dart';
import '../../core/models/project_task.dart';

Future<ProjectTask?> showProjectTaskFormDialog(
  BuildContext context, {
  required List<Project> projects,
  ProjectTask? existing,
  String? initialProjectId,
}) {
  return showDialog<ProjectTask>(
    context: context,
    builder: (context) => _ProjectTaskFormDialog(projects: projects, existing: existing, initialProjectId: initialProjectId),
  );
}

class _ProjectTaskFormDialog extends StatefulWidget {
  const _ProjectTaskFormDialog({required this.projects, this.existing, this.initialProjectId});
  final List<Project> projects;
  final ProjectTask? existing;
  final String? initialProjectId;

  @override
  State<_ProjectTaskFormDialog> createState() => _ProjectTaskFormDialogState();
}

class _ProjectTaskFormDialogState extends State<_ProjectTaskFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _startDate;
  late final TextEditingController _dueDate;
  late final TextEditingController _progress;
  late final TextEditingController _assignedTo;
  late final TextEditingController _newChecklistItem;
  String? _projectId;
  late String _status;
  late String _priority;
  late List<ChecklistItem> _checklist;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _projectId = e?.projectId ?? widget.initialProjectId;
    _title = TextEditingController(text: e?.title ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _startDate = TextEditingController(text: e?.startDate ?? '');
    _dueDate = TextEditingController(text: e?.dueDate ?? '');
    _progress = TextEditingController(text: e?.progress.toString() ?? '0');
    _assignedTo = TextEditingController(text: e?.assignedTo ?? '');
    _newChecklistItem = TextEditingController();
    _status = e?.status ?? taskStatuses.first;
    _priority = e?.priority ?? 'Orta';
    _checklist = List.of(e?.checklist ?? []);
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _startDate, _dueDate, _progress, _assignedTo, _newChecklistItem]) {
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

  void _addChecklistItem() {
    final text = _newChecklistItem.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _checklist = [..._checklist, ChecklistItem(id: UniqueKey().toString(), text: text)];
      _newChecklistItem.clear();
    });
  }

  void _toggleChecklistItem(int index, bool? value) {
    setState(() {
      _checklist = [..._checklist];
      _checklist[index] = _checklist[index].copyWith(completed: value ?? false);
    });
  }

  void _removeChecklistItem(int index) {
    setState(() {
      _checklist = [..._checklist]..removeAt(index);
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final task = ProjectTask(
      id: widget.existing?.id ?? '',
      projectId: _projectId,
      title: _title.text.trim(),
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      startDate: _startDate.text.trim().isEmpty ? null : _startDate.text.trim(),
      dueDate: _dueDate.text.trim().isEmpty ? null : _dueDate.text.trim(),
      status: _status,
      priority: _priority,
      progress: int.tryParse(_progress.text.trim()) ?? 0,
      assignedTo: _assignedTo.text.trim().isEmpty ? null : _assignedTo.text.trim(),
      checklist: _checklist,
    );
    Navigator.of(context).pop(task);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Görev' : 'Görevi Düzenle'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Görev Başlığı'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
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
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Durum'),
                        items: taskStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) => setState(() => _status = v ?? _status),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _priority,
                        decoration: const InputDecoration(labelText: 'Öncelik'),
                        items: taskPriorities.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                        onChanged: (v) => setState(() => _priority = v ?? _priority),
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
                        controller: _dueDate,
                        decoration:
                            const InputDecoration(labelText: 'Bitiş Tarihi', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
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
                        controller: _progress,
                        decoration: const InputDecoration(labelText: 'İlerleme (%)'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _assignedTo,
                        decoration: const InputDecoration(labelText: 'Atanan Kişi'),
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
                const SizedBox(height: 16),
                const Align(alignment: Alignment.centerLeft, child: Text('Kontrol Listesi', style: TextStyle(fontWeight: FontWeight.w600))),
                const SizedBox(height: 6),
                ..._checklist.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return Row(
                    children: [
                      Checkbox(value: item.completed, onChanged: (v) => _toggleChecklistItem(index, v)),
                      Expanded(
                        child: Text(
                          item.text,
                          style: item.completed
                              ? const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)
                              : null,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => _removeChecklistItem(index),
                      ),
                    ],
                  );
                }),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _newChecklistItem,
                        decoration: const InputDecoration(labelText: 'Yeni alt görev ekle'),
                        onFieldSubmitted: (_) => _addChecklistItem(),
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.add), onPressed: _addChecklistItem),
                  ],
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
