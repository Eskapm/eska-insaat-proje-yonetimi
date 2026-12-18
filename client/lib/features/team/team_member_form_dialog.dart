import 'package:flutter/material.dart';

import '../../core/models/customer.dart';
import '../../core/models/team_member.dart';

Future<TeamMemberInput?> showTeamMemberFormDialog(
  BuildContext context, {
  required List<Customer> customers,
  TeamMember? existing,
}) {
  return showDialog<TeamMemberInput>(
    context: context,
    builder: (context) => _TeamMemberFormDialog(customers: customers, existing: existing),
  );
}

class _TeamMemberFormDialog extends StatefulWidget {
  const _TeamMemberFormDialog({required this.customers, this.existing});
  final List<Customer> customers;
  final TeamMember? existing;

  @override
  State<_TeamMemberFormDialog> createState() => _TeamMemberFormDialogState();
}

class _TeamMemberFormDialogState extends State<_TeamMemberFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _fullName;
  late final TextEditingController _email;
  late String _role;
  String? _customerId;
  late Set<String> _visibleModules;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _username = TextEditingController(text: e?.username ?? '');
    _password = TextEditingController();
    _fullName = TextEditingController(text: e?.fullName ?? '');
    _email = TextEditingController(text: e?.email ?? '');
    _role = e?.role ?? 'staff';
    _customerId = e?.customerId;
    _visibleModules = {...(e?.visibleModules ?? const [])};
  }

  @override
  void dispose() {
    for (final c in [_username, _password, _fullName, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_role == 'customer' && _customerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Müşteri hesabı için bir müşteri seçmelisiniz')));
      return;
    }
    Navigator.of(context).pop(TeamMemberInput(
      username: _username.text.trim(),
      password: _password.text.trim().isEmpty ? null : _password.text.trim(),
      fullName: _fullName.text.trim(),
      email: _email.text.trim().isEmpty ? null : _email.text.trim(),
      role: _role,
      customerId: _role == 'customer' ? _customerId : null,
      visibleModules: _role == 'customer' ? _visibleModules.toList() : const [],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return AlertDialog(
      title: Text(isEditing ? 'Hesabı Düzenle' : 'Yeni Hesap'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _username,
                  decoration: const InputDecoration(labelText: 'Kullanıcı Adı'),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'En az 3 karakter' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: isEditing ? 'Yeni Şifre (değiştirmek için doldurun)' : 'Şifre',
                  ),
                  validator: (v) {
                    if (!isEditing && (v == null || v.length < 8)) return 'En az 8 karakter';
                    if (isEditing && v != null && v.isNotEmpty && v.length < 8) return 'En az 8 karakter';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fullName,
                  decoration: const InputDecoration(labelText: 'Ad Soyad'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'E-posta'),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'staff', label: Text('Personel'), icon: Icon(Icons.badge_outlined)),
                    ButtonSegment(value: 'customer', label: Text('Müşteri Girişi'), icon: Icon(Icons.person_pin_outlined)),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() => _role = s.first),
                ),
                if (_role == 'customer') ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _customerId,
                    decoration: const InputDecoration(labelText: 'Bağlı Olduğu Müşteri'),
                    items: widget.customers
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.displayName)))
                        .toList(),
                    onChanged: (v) => setState(() => _customerId = v),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Görebileceği Modüller', style: Theme.of(context).textTheme.labelLarge),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: moduleLabels.entries.map((entry) {
                      final selected = _visibleModules.contains(entry.key);
                      return FilterChip(
                        label: Text(entry.value),
                        selected: selected,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _visibleModules.add(entry.key);
                          } else {
                            _visibleModules.remove(entry.key);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Müşteri bu hesapla sadece kendi projesini ve seçtiğiniz modülleri görüntüler; '
                    'hiçbir değişiklik yapamaz, yalnızca öneri/yorum yazabilir.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                  ),
                ],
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
