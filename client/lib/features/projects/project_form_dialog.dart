import 'package:flutter/material.dart';

import '../../core/models/project.dart';

class ProjectFormResult {
  ProjectFormResult(this.project);
  final Project project;
}

Future<Project?> showProjectFormDialog(BuildContext context, {Project? existing}) {
  return showDialog<Project>(
    context: context,
    builder: (context) => _ProjectFormDialog(existing: existing),
  );
}

class _ProjectFormDialog extends StatefulWidget {
  const _ProjectFormDialog({this.existing});
  final Project? existing;

  @override
  State<_ProjectFormDialog> createState() => _ProjectFormDialogState();
}

class _ProjectFormDialogState extends State<_ProjectFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _advancePayment;
  late String _status;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _advancePayment = TextEditingController(text: e?.advancePayment ?? '0');
    _status = e?.status ?? projectStatuses.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _advancePayment.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final project = Project(
      id: widget.existing?.id ?? '',
      name: _name.text.trim(),
      location: _location.text.trim().isEmpty ? null : _location.text.trim(),
      status: _status,
      advancePayment: _advancePayment.text.trim().isEmpty ? '0' : _advancePayment.text.trim(),
    );
    Navigator.of(context).pop(project);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Proje' : 'Projeyi Düzenle'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Proje Adı'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _location,
                decoration: const InputDecoration(labelText: 'Konum'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Durum'),
                items: projectStatuses
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _status = v ?? _status),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _advancePayment,
                decoration: const InputDecoration(labelText: 'Avans Tutarı (TL)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
