import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _notifItem(
            icon: Icons.access_time_rounded,
            bgColor: AppColors.softYellow,
            title: 'Kelas dimulai',
            subtitle: 'Pemrograman Mobile, pukul 08.00',
          ),
          const SizedBox(height: 12),
          _notifItem(
            icon: Icons.check_circle_outline_rounded,
            bgColor: AppColors.lightGreen,
            title: 'Presensi tercatat',
            subtitle: 'Basis Data, kemarin 10.02',
          ),
          const SizedBox(height: 12),
          _notifItem(
            icon: Icons.meeting_room_outlined,
            bgColor: AppColors.surface,
            title: 'Ruang berubah',
            subtitle: 'RPL pindah ke Ruang 3.1',
          ),
        ],
      ),
    );
  }

  Widget _notifItem({
    required IconData icon,
    required Color bgColor,
    required String title,
    required String subtitle,
  }) {
    return InfoCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
