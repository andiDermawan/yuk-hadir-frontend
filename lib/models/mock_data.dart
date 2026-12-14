class CourseItem {
  final String code;
  final String name;
  final String time;
  final String room;
  final String className;
  final String lecturer;
  final int sks;
  final String status;
  final int attendedCount;
  final int totalMeetings;

  const CourseItem({
    required this.code,
    required this.name,
    required this.time,
    required this.room,
    required this.className,
    required this.lecturer,
    required this.sks,
    required this.status,
    required this.attendedCount,
    required this.totalMeetings,
  });
}

class HistoryItem {
  final String id;
  final String courseName;
  final String dateText;
  final String fullDate;
  final String recordedTime;
  final String status;
  final String room;
  final String distanceText;
  final int meetingNumber;

  const HistoryItem({
    required this.id,
    required this.courseName,
    required this.dateText,
    required this.fullDate,
    required this.recordedTime,
    required this.status,
    required this.room,
    required this.distanceText,
    required this.meetingNumber,
  });
}

class MockData {
  static const String studentName = 'Mahasiswa Contoh';
  static const String studentNim = '0000000000';
  static const String studentProdi = 'Teknologi Informasi';
  static const String studentSemester = '5 (Ganjil 2026/2027)';
  static const String studentClass = 'A';
  static const String academicAdvisor = '[Nama dosen wali]';

  static const List<CourseItem> courses = [
    CourseItem(
      code: 'TI-501',
      name: 'Pemrograman Mobile',
      time: '08.00 - 09.40',
      room: 'Lab 1, Gedung Teknik',
      className: 'Kelas A',
      lecturer: '[Nama dosen]',
      sks: 3,
      status: 'Berlangsung',
      attendedCount: 12,
      totalMeetings: 13,
    ),
    CourseItem(
      code: 'TI-502',
      name: 'Basis Data',
      time: '10.00 - 11.40',
      room: 'Ruang 2.3',
      className: 'Kelas A',
      lecturer: 'Dr. Budi Santoso, M.Kom.',
      sks: 3,
      status: 'Akan datang',
      attendedCount: 11,
      totalMeetings: 12,
    ),
    CourseItem(
      code: 'TI-503',
      name: 'Rekayasa Perangkat Lunak',
      time: '13.00 - 14.40',
      room: 'Ruang 3.1',
      className: 'Kelas A',
      lecturer: 'Siti Rahmah, M.Cs.',
      sks: 3,
      status: 'Akan datang',
      attendedCount: 12,
      totalMeetings: 12,
    ),
  ];

  static const List<HistoryItem> histories = [
    HistoryItem(
      id: 'YH-20261214-0812',
      courseName: 'Pemrograman Mobile',
      dateText: '14 Des • 08.12',
      fullDate: 'Senin, 14 Des 2026',
      recordedTime: 'Tercatat 08.12 WITA',
      status: 'Hadir',
      room: 'Lab 1',
      distanceText: '35 m dari titik pusat',
      meetingNumber: 13,
    ),
    HistoryItem(
      id: 'YH-20261211-1002',
      courseName: 'Basis Data',
      dateText: '11 Des • 10.02',
      fullDate: 'Jumat, 11 Des 2026',
      recordedTime: 'Tercatat 10.02 WITA',
      status: 'Hadir',
      room: 'Ruang 2.3',
      distanceText: '28 m dari titik pusat',
      meetingNumber: 12,
    ),
    HistoryItem(
      id: 'YH-20261210-1320',
      courseName: 'Rekayasa Perangkat Lunak',
      dateText: '10 Des • 13.20',
      fullDate: 'Kamis, 10 Des 2026',
      recordedTime: 'Tercatat 13.20 WITA',
      status: 'Terlambat',
      room: 'Ruang 3.1',
      distanceText: '42 m dari titik pusat',
      meetingNumber: 12,
    ),
    HistoryItem(
      id: 'YH-20261209-0900',
      courseName: 'Jaringan Komputer',
      dateText: '9 Des',
      fullDate: 'Rabu, 9 Des 2026',
      recordedTime: 'Izin Terverifikasi',
      status: 'Izin',
      room: 'Lab Jaringan',
      distanceText: '-',
      meetingNumber: 11,
    ),
    HistoryItem(
      id: 'YH-20261204-1000',
      courseName: 'Basis Data',
      dateText: '4 Des',
      fullDate: 'Jumat, 4 Des 2026',
      recordedTime: 'Tidak ada catatan',
      status: 'Alpa',
      room: 'Ruang 2.3',
      distanceText: '-',
      meetingNumber: 11,
    ),
  ];
}
