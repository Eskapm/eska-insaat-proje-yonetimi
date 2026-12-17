import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_state.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _companyName = TextEditingController();
  final _country = TextEditingController(text: 'Türkiye');
  final _city = TextEditingController();
  final _invitationCode = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    for (final c in [_username, _password, _fullName, _email, _companyName, _country, _city, _invitationCode]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final auth = context.read<AuthState>();
    final ok = await auth.register(
      username: _username.text.trim(),
      password: _password.text,
      fullName: _fullName.text.trim(),
      email: _email.text.trim(),
      companyName: _companyName.text.trim(),
      country: _country.text.trim(),
      city: _city.text.trim(),
      invitationCode: _invitationCode.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kayıt başarılı. Şimdi giriş yapabilirsiniz.')),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.lastError ?? 'Kayıt başarısız')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hesap Oluştur')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _invitationCode,
                        decoration: const InputDecoration(
                          labelText: 'Davet Kodu',
                          helperText: 'Şirketinizden aldığınız davet kodu',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _fullName,
                        decoration: const InputDecoration(labelText: 'Ad Soyad'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _username,
                        decoration: const InputDecoration(labelText: 'Kullanıcı adı'),
                        validator: (v) => (v == null || v.trim().length < 3) ? 'En az 3 karakter' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _email,
                        decoration: const InputDecoration(labelText: 'E-posta'),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) =>
                            (v == null || !v.contains('@')) ? 'Geçerli bir e-posta girin' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _password,
                        decoration: const InputDecoration(labelText: 'Şifre'),
                        obscureText: true,
                        validator: (v) => (v == null || v.length < 8) ? 'En az 8 karakter' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _companyName,
                        decoration: const InputDecoration(labelText: 'Şirket adı (opsiyonel)'),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _country,
                              decoration: const InputDecoration(labelText: 'Ülke'),
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu' : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _city,
                              decoration: const InputDecoration(labelText: 'Şehir'),
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        child: _submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Kayıt Ol'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
