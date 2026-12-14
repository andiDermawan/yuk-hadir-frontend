import 'package:flutter/material.dart';
import '../data.dart';
import '../widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nim = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _nim, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _register() {
    if (!_form.currentState!.validate()) return;
    student.value =
        Student(_name.text.trim(), _nim.text.trim(), _email.text.trim());
    history.value = [];
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun dibuat. Silakan masuk.')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              AppField(
                  label: 'Nama lengkap',
                  icon: Icons.person_outline,
                  controller: _name),
              AppField(
                  label: 'NIM', icon: Icons.badge_outlined, controller: _nim),
              AppField(
                label: 'Email',
                icon: Icons.mail_outline,
                controller: _email,
                keyboard: TextInputType.emailAddress,
                validator: (v) => (v ?? '').contains('@')
                    ? null
                    : 'Masukkan email yang benar',
              ),
              AppField(
                label: 'Kata sandi',
                icon: Icons.lock_outline,
                controller: _password,
                obscure: true,
                validator: (v) =>
                    (v ?? '').length >= 6 ? null : 'Minimal 6 karakter',
              ),
              AppField(
                label: 'Ulangi kata sandi',
                icon: Icons.lock_outline,
                controller: _confirm,
                obscure: true,
                validator: (v) =>
                    v == _password.text ? null : 'Kata sandi tidak sama',
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _register, child: const Text('Daftar')),
            ],
          ),
        ),
      ),
    );
  }
}
