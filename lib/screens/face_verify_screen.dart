import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_icons.dart';

class FaceVerifyScreen extends StatelessWidget {
  const FaceVerifyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi wajah')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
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
                      const Text(
                        'Posisikan wajah, lalu kedipkan mata',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Memeriksa identitas...',
                        style: TextStyle(
                          color: AppColors.lightGreen,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushReplacementNamed(
                    context, '/attendance-success'),
                icon: const Icon(Icons.check, size: 20),
                label: const Text('Contoh: cocok'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/face-verify-failed'),
                child: const Text('Contoh: tidak cocok'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
