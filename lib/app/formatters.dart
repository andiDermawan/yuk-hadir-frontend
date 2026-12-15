/// Helper pemformatan tanggal & waktu berbahasa Indonesia tanpa ketergantungan locale async.
abstract final class AppFmt {
  static const _days = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const _shortDays = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Ags',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String two(int n) => n.toString().padLeft(2, '0');

  /// Contoh: `08.12`
  static String timeDot(DateTime dt) {
    final local = dt.toLocal();
    return '${two(local.hour)}.${two(local.minute)}';
  }

  /// Contoh: `Senin, 14 Des 2026`
  static String fullDate(DateTime dt) {
    final local = dt.toLocal();
    final day = _days[(local.weekday - 1).clamp(0, 6)];
    final month = _months[(local.month - 1).clamp(0, 11)];
    return '$day, ${local.day} $month ${local.year}';
  }

  /// Contoh: `14 Des`
  static String shortDate(DateTime dt) {
    final local = dt.toLocal();
    final month = _months[(local.month - 1).clamp(0, 11)];
    return '${local.day} $month';
  }

  /// Contoh: `14 Des · 08.12`
  static String shortDateTime(DateTime dt) => '${shortDate(dt)} · ${timeDot(dt)}';

  /// Contoh: `Sen`
  static String shortWeekday(DateTime dt) =>
      _shortDays[(dt.toLocal().weekday - 1).clamp(0, 6)];

  /// Contoh: `24 KB` atau `1.2 MB`
  static String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
