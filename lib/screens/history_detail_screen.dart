import 'package:flutter/material.dart';
import '../models/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/custom_icons.dart';

class HistoryDetailScreen extends StatelessWidget {
  const HistoryDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final HistoryItem item =
        (ModalRoute.of(context)?.settings.arguments as HistoryItem?) ??
            MockData.histories[0];

    return Scaffold(
      appBar: AppBar(title: const Text('Detail presensi')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.darkGreen,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FaceScanLogo(size: 48, color: AppColors.lightGreen),
                    SizedBox(height: 10),
                    Text(
                      'Foto saat presensi',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusPill(
                      text: '${item.status} • Pertemuan ${item.meetingNumber}',
                      backgroundColor: AppColors.lightGreen,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      item.courseName,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      item.fullDate,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const Divider(height: 22),
                    _infoLine(item.recordedTime, 'Tepat waktu'),
                    const Divider(height: 18),
                    _infoLine('${item.room}, di dalam radius',
                        item.distanceText),
                    const Divider(height: 18),
                    _infoLine('Wajah cocok', 'Terverifikasi'),
                    const Divider(height: 18),
                    _infoLine('ID presensi', item.id),
                  ],
                ),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kembali ke riwayat'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoLine(String top, String bottom) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(top,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        Text(bottom,
            style:
                const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      ],
    );
  }
}
