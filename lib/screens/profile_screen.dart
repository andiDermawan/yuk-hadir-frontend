import 'package:flutter/material.dart';
import '../models/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profil',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              const Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: AppColors.lightGreen,
                      child: Icon(Icons.person_outline_rounded,
                          size: 40, color: AppColors.textPrimary),
                    ),
                    SizedBox(height: 10),
                    Text(
                      MockData.studentName,
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${MockData.studentNim} • NIM',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              InfoCard(
                child: Column(
                  children: [
                    _profileRow('Semester aktif', MockData.studentSemester),
                    const Divider(height: 22),
                    _profileRow('Program studi', MockData.studentProdi),
                    const Divider(height: 22),
                    _profileRow('Kelas', MockData.studentClass),
                    const Divider(height: 22),
                    _profileRow('Dosen wali', MockData.academicAdvisor),
                    const Divider(height: 22),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Data wajah',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textSecondary)),
                        StatusPill(
                          text: 'Sudah terdaftar',
                          backgroundColor: AppColors.lightGreen,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/settings'),
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Pengaturan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style:
                const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      ],
    );
  }
}
