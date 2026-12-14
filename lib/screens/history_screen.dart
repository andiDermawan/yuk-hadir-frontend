import 'dart:io';
import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: history,
      builder: (context, items, _) {
        if (items.isEmpty) {
          return const Center(child: Text('Belum ada riwayat absen.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final a = items[i];
            return Card(
              color: Colors.white,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.mint,
                  backgroundImage: a.photoPath == null
                      ? null
                      : FileImage(File(a.photoPath!)),
                ),
                title: Text(a.course),
                subtitle: Text(formatDateTime(a.time)),
                trailing:
                    const Icon(Icons.check_circle, color: AppColors.green),
              ),
            );
          },
        );
      },
    );
  }
}
