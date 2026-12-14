import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_icons.dart';

class FaceScanScreen extends StatefulWidget {
  const FaceScanScreen({super.key});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  int _step = 2;

  String get _instruction {
    switch (_step) {
      case 1:
        return 'Hadapkan wajah lurus ke depan';
      case 2:
        return 'Tengok sedikit ke kiri';
      default:
        return 'Tengok sedikit ke kanan';
    }
  }

  void _capture() {
    if (_step < 3) {
      setState(() => _step++);
    } else {
      Navigator.pushReplacementNamed(context, '/face-registered');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pendaftaran wajah')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final active = (index + 1) <= _step;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 48,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.oliveGreen
                          : AppColors.borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.darkGreen,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 200,
                        height: 250,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppColors.oliveGreen,
                            width: 3,
                          ),
                          borderRadius: BorderRadius.circular(120),
                        ),
                        alignment: Alignment.center,
                        child: const FaceScanLogo(
                          size: 64,
                          color: AppColors.lightGreen,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _instruction,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Langkah $_step dari 3: depan, kiri, kanan',
                        style: const TextStyle(
                          color: AppColors.lightGreen,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _capture,
                child: const Text('Ambil foto'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
