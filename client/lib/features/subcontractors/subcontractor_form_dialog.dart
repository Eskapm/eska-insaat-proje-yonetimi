import 'package:flutter/material.dart';

import '../../core/models/subcontractor.dart';

Future<Subcontractor?> showSubcontractorFormDialog(BuildContext context, {Subcontractor? existing}) {
  return showDialog<Subcontractor>(
    context: context,
    builder: (context) => _SubcontractorFormDialog(existing: existing),
  );
}

class _SubcontractorFormDialog extends StatefulWidget {
  const _SubcontractorFormDialog({this.existing});
  final Subcontractor? existing;

  @override
  State<_SubcontractorFormDialog> createState() => _SubcontractorFormDialogState();
}

class _SubcontractorFormDialogState extends State<_SubcontractorFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _contactPerson;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _specialty;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _contactPerson = TextEditingController(text: e?.contactPerson ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _email = TextEditingController(text: e?.email ?? '');
    _address = TextEditingController(text: e?.address ?? '');
    _specialty = TextEditingController(text: e?.specialty ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _contactPerson, _phone, _email, _address, _specialty]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final subcontractor = Subcontractor(
      id: widget.existing?.id ?? '',
      name: _name.text.trim(),
      contactPerson: _contactPerson.text.trim().isEmpty ? null : _contactPerson.text.trim(),
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      email: _email.text.trim().isEmpty ? null : _email.text.trim(),
      address: _address.text.trim().isEmpty ? null : _address.text.trim(),
      specialty: _specialty.text.trim().isEmpty ? null : _specialty.text.trim(),
    );
    Navigator.of(context).pop(subcontractor);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Yeni Taşeron' : 'Taşeronu Düzenle'),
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
                decoration: const InputDecoration(labelText: 'Taşeron Adı'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _specialty,
                decoration: const InputDecoration(labelText: 'Uzmanlık Alanı'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contactPerson,
                decoration: const InputDecoration(labelText: 'Yetkili Kişi'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Telefon'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'E-posta'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                decoration: const InputDecoration(labelText: 'Adres'),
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
