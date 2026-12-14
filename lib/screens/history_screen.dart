import 'package:flutter/material.dart';
import '../models/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'Semua';
  final List<String> _filters = ['Semua', 'Hadir', 'Izin', 'Alpa'];

  @override
  Widget build(BuildContext context) {
    final filteredList = MockData.histories.where((item) {
      if (_filter == 'Semua') return true;
      if (_filter == 'Hadir') {
        return item.status == 'Hadir' || item.status == 'Terlambat';
      }
      return item.status == _filter;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Riwayat presensi',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              Row(
                children: _filters.map((f) {
                  final active = _filter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: active,
                      onSelected: (_) => setState(() => _filter = f),
                      selectedColor: AppColors.primaryYellow,
                      backgroundColor: AppColors.surface,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: filteredList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final item = filteredList[idx];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/history-detail',
                        arguments: item,
                      ),
                      child: InfoCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.courseName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Text(item.dateText,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            StatusPill(
                              text: item.status,
                              backgroundColor: _badgeColor(item.status),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _badgeColor(String status) {
    switch (status) {
      case 'Hadir':
        return AppColors.lightGreen;
      case 'Terlambat':
        return AppColors.softYellow;
      case 'Alpa':
        return AppColors.softRed;
      default:
        return AppColors.background;
    }
  }
}
