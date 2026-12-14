import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PermissionScreen extends StatelessWidget {
  const PermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Izin akses')),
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
                    color: AppColors.lightGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.shield_outlined, size: 40),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Izinkan dua akses ini',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tanpa keduanya presensi tidak bisa dilakukan.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              const InfoCard(
                child: Row(
                  children: [
                    Icon(Icons.camera_alt_outlined, size: 28),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Kamera',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          Text('Untuk memindai wajah',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    StatusPill(
                      text: 'Wajib',
                      backgroundColor: AppColors.softYellow,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const InfoCard(
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 28),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Lokasi akurat',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          Text('Dicek hanya saat presensi',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    StatusPill(
                      text: 'Wajib',
                      backgroundColor: AppColors.softYellow,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/face-guide'),
                child: const Text('Izinkan akses'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
