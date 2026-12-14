import 'package:flutter/foundation.dart';

// Data contoh. Ganti dengan data dari backend nanti.
class Student {
  const Student(this.name, this.nim, this.email);
  final String name;
  final String nim;
  final String email;
}

class Course {
  const Course(this.name, this.time, this.room);
  final String name;
  final String time;
  final String room;
}

class Attendance {
  const Attendance(this.course, this.time, {this.photoPath});
  final String course;
  final DateTime time;
  final String? photoPath;
}

final student = ValueNotifier(
  const Student('Mahasiswa Contoh', '0000000000', 'contoh@kampus.ac.id'),
);

const courses = [
  Course('Pemrograman Mobile', '08.00 - 09.40', 'Lab 1'),
  Course('Basis Data', '10.00 - 11.40', 'Ruang 2.3'),
  Course('Rekayasa Perangkat Lunak', '13.00 - 14.40', 'Ruang 3.1'),
];

final history = ValueNotifier<List<Attendance>>([]);

bool isPresentToday(List<Attendance> items, String course) {
  final now = DateTime.now();
  return items.any((a) =>
      a.course == course &&
      a.time.year == now.year &&
      a.time.month == now.month &&
      a.time.day == now.day);
}

String formatDateTime(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)}/${t.year}, ${two(t.hour)}.${two(t.minute)}';
}
