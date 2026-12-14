import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_icons.dart';
import '../widgets/common_widgets.dart';

class FaceGuideScreen extends StatefulWidget {
  const FaceGuideScreen({super.key});

  @override
  State<FaceGuideScreen> createState() => _FaceGuideScreenState();
}

class _FaceGuideScreenState extends State<FaceGuideScreen> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar wajah')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.softYellow,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const FaceScanLogo(size: 42),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Siapkan wajahmu',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              InfoCard(
                child: Column(
                  children: [
                    _guideRow('Cari tempat yang terang'),
                    const Divider(height: 20),
                    _guideRow('Lepas masker dan kacamata gelap'),
                    const Divider(height: 20),
                    _guideRow('Pegang ponsel sejajar wajah'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Data wajah dipakai hanya untuk presensi. Kamu bisa minta dihapus lewat bagian akademik.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const Spacer(),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.textPrimary,
                value: _agreed,
                onChanged: (val) => setState(() => _agreed = val ?? false),
                title: const Text(
                  'Saya setuju data wajah disimpan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _agreed
                    ? () => Navigator.pushNamed(context, '/face-scan')
                    : null,
                child: const Text('Mulai pindai'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _guideRow(String text) {
    return Row(
      children: [
        const Icon(Icons.check_box, color: AppColors.oliveGreen, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
