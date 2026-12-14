import 'package:flutter/material.dart';
import '../models/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CourseItem course =
        (ModalRoute.of(context)?.settings.arguments as CourseItem?) ??
            MockData.courses[0];
    final bool isOngoing = course.status == 'Berlangsung';

    return Scaffold(
      appBar: AppBar(title: const Text('Detail perkuliahan')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                course.name,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '${course.code} • ${course.sks} SKS • ${course.className}',
                style: const TextStyle(
                    fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              InfoCard(
                child: Column(
                  children: [
                    _detailRow(Icons.person_outline, 'Dosen pengampu',
                        course.lecturer),
                    const Divider(height: 24),
                    _detailRow(Icons.access_time, 'Senin, ${course.time}',
                        'Presensi dibuka selama jam kuliah'),
                    const Divider(height: 24),
                    _detailRow(Icons.location_on_outlined, course.room,
                        'Radius presensi 100 m'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              InfoCard(
                color: AppColors.lightGreen.withValues(alpha: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kehadiranmu',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text(
                      '${course.attendedCount} dari ${course.totalMeetings} pertemuan (92%). Minimal 75%.',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: isOngoing
                    ? () => Navigator.pushNamed(context, '/attendance-check')
                    : null,
                child: Text(
                  isOngoing ? 'Presensi' : 'Di luar jadwal (Tombol nonaktif)',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/history-detail'),
                child: const Text('Lihat riwayat'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Icon(icon, size: 22, color: AppColors.textPrimary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14)),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}
