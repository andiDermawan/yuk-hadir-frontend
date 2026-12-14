import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AttendanceCheckScreen extends StatelessWidget {
  const AttendanceCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Presensi')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pemrograman Mobile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              Container(
                height: 170,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.darkGreen,
                          width: 2,
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 52,
                      right: 125,
                      child: Icon(
                        Icons.location_on,
                        color: AppColors.darkGreen,
                        size: 32,
                      ),
                    ),
                    const Positioned(
                      left: 14,
                      bottom: 12,
                      child: Text(
                        'Area kampus',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              InfoCard(
                child: Column(
                  children: [
                    _statusRow(
                      icon: Icons.access_time,
                      title: 'Waktu sesuai jadwal',
                      subtitle: '08.12, dibuka sampai 09.40',
                      trailing: const Icon(Icons.check,
                          color: AppColors.oliveGreen),
                    ),
                    const Divider(height: 22),
                    _statusRow(
                      icon: Icons.location_on_outlined,
                      title: 'Di dalam radius kampus',
                      subtitle: '35 m dari titik pusat',
                      trailing: const Icon(Icons.check,
                          color: AppColors.oliveGreen),
                    ),
                    const Divider(height: 22),
                    _statusRow(
                      icon: Icons.face_retouching_natural,
                      title: 'Verifikasi wajah',
                      subtitle: 'Langkah berikutnya',
                      trailing: const StatusPill(
                        text: 'Menunggu',
                        backgroundColor: AppColors.softYellow,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/face-verify'),
                child: const Text('Verifikasi wajah'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/attendance-out-of-radius'),
                child: const Text('Contoh bila di luar radius'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Row(
      children: [
        Icon(icon, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14)),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
        trailing,
      ],
    );
  }
}
