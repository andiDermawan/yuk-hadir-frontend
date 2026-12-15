import 'package:flutter/material.dart';
import 'theme.dart';

/// Ikon garis yang sama persis dengan desain (path SVG 24x24).
const _paths = <String, String>{
  'back': 'M15 5l-7 7 7 7',
  'next': 'M9 5l7 7-7 7',
  'home': 'M4 11l8-7 8 7v9h-5v-6H9v6H4z',
  'cal': 'M4 6h16v14H4zM4 10h16M8 3v5M16 3v5',
  'hist': 'M12 7v5l3 2M4 12a8 8 0 1 0 2.5-5.8M4 4v4h4',
  'user': 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21c1-4 4-6 8-6s7 2 8 6',
  'pin': 'M12 21s7-6 7-12a7 7 0 1 0-14 0c0 6 7 12 7 12zM12 11.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5z',
  'cam': 'M3 8h4l2-3h6l2 3h4v12H3zM12 17a4 4 0 1 0 0-8 4 4 0 0 0 0 8z',
  'check': 'M5 12.5l4.5 4.5L19 7',
  'x': 'M6 6l12 12M18 6L6 18',
  'clock': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 3',
  'bell': 'M6 16V10a6 6 0 0 1 12 0v6l2 2H4zM10 21h4',
  'gear': 'M4 7h10M18 7h2M4 17h4M12 17h8M16 5v4M10 15v4',
  'face': 'M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4M9 10v1M15 10v1M9 15c2 1.5 4 1.5 6 0',
  'shield': 'M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6z',
  'lock': 'M6 11h12v9H6zM9 11V8a3 3 0 0 1 6 0v3',
  'doc': 'M6 3h9l4 4v14H6zM14 3v5h5M9 13h7M9 17h7',
  'eye': 'M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z',
  'eye_off': 'M3 3l18 18M10.6 10.6a2 2 0 0 0 2.8 2.8M9.9 5.1A10.4 10.4 0 0 1 12 5c6 0 10 7 10 7a16.8 16.8 0 0 1-3.3 4.2M6.6 6.6C4 8.3 2 12 2 12s4 7 10 7c1.6 0 3.1-.4 4.4-1',
  'refresh': 'M20 11a8 8 0 0 0-14-4M4 4v4h4M4 13a8 8 0 0 0 14 4M20 20v-4h-4',
  'info': 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 11v5M12 8h.01',
  'logout': 'M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9',
};

class Ic extends StatelessWidget {
  const Ic(this.name,
      {super.key, this.size = 24, this.color = C.ink, this.width = 2});
  final String name;
  final double size;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _IconPainter(name, color, width)),
      );
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.name, this.color, this.width);
  final String name;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      parseSvgPath(_paths[name]!),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.name != name || old.color != color || old.width != width;
}

/// Pembaca path SVG sederhana: M L H V C S A Z (besar dan kecil).
Path parseSvgPath(String d) {
  final tokens = RegExp(r'[A-Za-z]|-?(?:\d*\.\d+|\d+)')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();
  final path = Path();
  var i = 0;
  var cmd = '';
  var cur = Offset.zero;
  var start = Offset.zero;
  Offset? lastControl;

  double n() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (RegExp(r'[A-Za-z]').hasMatch(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    Offset pt() {
      final p = Offset(n(), n());
      return rel ? cur + p : p;
    }

    switch (cmd.toUpperCase()) {
      case 'M':
        cur = pt();
        start = cur;
        path.moveTo(cur.dx, cur.dy);
        cmd = rel ? 'l' : 'L';
        lastControl = null;
      case 'L':
        cur = pt();
        path.lineTo(cur.dx, cur.dy);
        lastControl = null;
      case 'H':
        final x = n();
        cur = Offset(rel ? cur.dx + x : x, cur.dy);
        path.lineTo(cur.dx, cur.dy);
        lastControl = null;
      case 'V':
        final y = n();
        cur = Offset(cur.dx, rel ? cur.dy + y : y);
        path.lineTo(cur.dx, cur.dy);
        lastControl = null;
      case 'C':
        final a = pt(), b = pt(), end = pt();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
        lastControl = b;
        cur = end;
      case 'S':
        final a = lastControl == null ? cur : cur * 2 - lastControl;
        final b = pt(), end = pt();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
        lastControl = b;
        cur = end;
      case 'A':
        final rx = n(), ry = n(), rotation = n();
        final large = n() == 1, sweep = n() == 1;
        final end = pt();
        path.arcToPoint(end,
            radius: Radius.elliptical(rx, ry),
            rotation: rotation,
            largeArc: large,
            clockwise: sweep);
        lastControl = null;
        cur = end;
      case 'Z':
        path.close();
        cur = start;
        lastControl = null;
        cmd = '';
      default:
        i++;
    }
  }
  return path;
}
