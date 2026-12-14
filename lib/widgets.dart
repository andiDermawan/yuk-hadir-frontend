import 'package:flutter/material.dart';
import 'theme.dart';

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.amber,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.yellow, width: size / 9),
          ),
          child: Icon(Icons.how_to_reg, size: size / 2, color: AppColors.ink),
        ),
        const SizedBox(height: 12),
        const Text('YUKHADIR!',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
        const Text('Absen selfie, cepat dan mudah'),
      ],
    );
  }
}

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    required this.icon,
    required this.controller,
    this.obscure = false,
    this.keyboard,
    this.validator,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        validator: validator ??
            (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null,
        decoration:
            InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      ),
    );
  }
}
