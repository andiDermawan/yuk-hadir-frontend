import 'package:flutter/material.dart';
import '../widgets.dart';
import 'main_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _nim = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _nim.dispose();
    _password.dispose();
    super.dispose();
  }

  // Belum ada backend: semua isian yang tidak kosong diterima.
  void _login() {
    if (!_form.currentState!.validate()) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const MainScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                children: [
                  const Logo(),
                  const SizedBox(height: 32),
                  AppField(
                      label: 'NIM',
                      icon: Icons.badge_outlined,
                      controller: _nim,
                      keyboard: TextInputType.text),
                  AppField(
                      label: 'Kata sandi',
                      icon: Icons.lock_outline,
                      controller: _password,
                      obscure: true),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: _login, child: const Text('Masuk')),
                  TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RegisterScreen())),
                    child: const Text('Belum punya akun? Daftar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
