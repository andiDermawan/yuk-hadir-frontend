import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';
import 'selfie_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: history,
      builder: (context, items, _) {
        final present =
            courses.where((c) => isPresentToday(items, c.name)).length;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Halo, ${student.value.name}!',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                      'Hadir hari ini: $present dari ${courses.length} kelas'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Jadwal Kuliah',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final course in courses)
              Card(
                color: Colors.white,
                child: ListTile(
                  title: Text(course.name),
                  subtitle: Text('${course.time} · ${course.room}'),
                  trailing: isPresentToday(items, course.name)
                      ? const Chip(
                          label: Text('Hadir'),
                          backgroundColor: AppColors.green)
                      : ActionChip(
                          label: const Text('Absen'),
                          backgroundColor: AppColors.yellow,
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      SelfieScreen(course: course))),
                        ),
                ),
              ),
          ],
        );
      },
    );
  }
}
