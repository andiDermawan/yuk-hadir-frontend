import 'package:flutter/material.dart';
import 'icons.dart';
import 'nav.dart';
import 'theme.dart';

export 'icons.dart';
export 'nav.dart';
export 'theme.dart';

class T extends StatelessWidget {
  const T(this.text,
      {super.key,
      this.size = 14,
      this.weight = FontWeight.w400,
      this.color = C.ink,
      this.align,
      this.height = 1.45});
  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final TextAlign? align;
  final double height;

  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: align,
      style: TextStyle(
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: height));
}

const bold = FontWeight.w800;
const semi = FontWeight.w600;

T h1(String text, [double size = 26]) =>
    T(text, size: size, weight: bold, height: 1.25);

T center(String text,
        {double size = 14,
        Color color = C.muted,
        FontWeight weight = FontWeight.w400}) =>
    T(text,
        size: size, color: color, weight: weight, align: TextAlign.center);

List<Widget> spaced(List<Widget> children, double gap) => [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(height: gap, width: gap),
        children[i],
      ],
    ];

/// Kerangka halaman: bar atas, isi, dan menu bawah. Isi bisa digulir
/// bila layar HP lebih pendek dari desain.
class Screen extends StatelessWidget {
  const Screen(
      {super.key,
      required this.children,
      this.title,
      this.back,
      this.nav,
      this.gap = 14,
      this.padding = const EdgeInsets.fromLTRB(24, 20, 24, 24)});
  final List<Widget> children;
  final String? title;
  final String? back;
  final Widget? nav;
  final double gap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: nav == null,
        child: Column(
          children: [
            if (title != null) _TopBar(title!, back),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: padding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: spaced(children, gap),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: nav,
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar(this.title, this.back);
  final String title;
  final String? back;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: back == null
                    ? null
                    : IconButton(
                        tooltip: 'Kembali',
                        onPressed: () => go(context, back!),
                        icon: const Ic('back'),
                      ),
              ),
              Expanded(
                  child: T(title,
                      size: 18, weight: bold, align: TextAlign.center)),
              const SizedBox(width: 44),
            ],
          ),
        ),
      );
}

const gapFill = Spacer();

class Btn extends StatelessWidget {
  const Btn(this.label, this.onTap,
      {super.key, this.color = C.amber, this.border, this.icon});
  const Btn.outline(this.label, this.onTap,
      {super.key, this.border = C.green, this.icon})
      : color = C.white;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color? border;
  final String? icon;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border!, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Ic(icon!, size: 20),
                  const SizedBox(width: 8),
                ],
                T(label, size: 16, weight: bold),
              ],
            ),
          ),
        ),
      );
}

class TextLink extends StatelessWidget {
  const TextLink(this.label, this.onTap,
      {super.key, this.size = 13, this.height = 44});
  final String label;
  final VoidCallback onTap;
  final double size;
  final double height;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Center(
              child: T(label,
                  size: size, weight: semi, color: C.darkGreen)),
        ),
      );
}

class AppCard extends StatelessWidget {
  const AppCard(this.children,
      {super.key,
      this.color = C.white,
      this.border = C.line,
      this.padding = 14,
      this.gap = 6});
  final List<Widget> children;
  final Color color;
  final Color border;
  final double padding;
  final double gap;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: spaced(children, gap),
        ),
      );
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.icon, this.title,
      {super.key,
      this.sub = '',
      this.trailing,
      this.iconColor = C.ink,
      this.onTap});
  final String icon;
  final String title;
  final String sub;
  final Widget? trailing;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Ic(icon, size: 22, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    T(title, weight: semi),
                    if (sub.isNotEmpty) T(sub, size: 12, color: C.muted),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), trailing!],
            ],
          ),
        ),
      );
}

const checkMark = Ic('check', size: 22, color: C.darkGreen, width: 3);
const chevron = Ic('next', size: 18);

class Pill extends StatelessWidget {
  const Pill(this.label, [this.color = C.mint, Key? key]) : super(key: key);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(999)),
        child: T(label, size: 12, weight: semi),
      );
}

Widget left(Widget child) =>
    Align(alignment: Alignment.centerLeft, child: child);

class Circle extends StatelessWidget {
  const Circle(this.icon, this.color,
      {super.key, this.size = 112, this.iconColor = C.ink});
  final String icon;
  final Color color;
  final double size;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Ic(icon, size: size / 2, color: iconColor),
        ),
      );
}

/// Kotak tinggi berwarna mint berisi ikon besar (pengganti foto).
class Preview extends StatelessWidget {
  const Preview(this.icon, this.label,
      {super.key, required this.height, required this.iconSize});
  final String icon;
  final String label;
  final double height;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
            color: C.mint, borderRadius: BorderRadius.circular(18)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Ic(icon, size: iconSize, color: C.darkGreen, width: 1),
            const SizedBox(height: 8),
            T(label, size: 12, weight: semi),
          ],
        ),
      );
}

class Camera extends StatelessWidget {
  const Camera(this.label, this.progress, {super.key, this.ring = C.green});
  final String label;
  final String progress;
  final Color ring;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: C.dark, borderRadius: BorderRadius.circular(24)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 220,
              height: 280,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                shape: OvalBorder(side: BorderSide(color: ring, width: 5)),
              ),
              child: const Ic('face', size: 120, color: C.mint, width: 1),
            ),
            const SizedBox(height: 18),
            T(label,
                size: 15,
                weight: semi,
                color: C.white,
                align: TextAlign.center),
            const SizedBox(height: 18),
            T(progress, size: 13, color: C.mint),
          ],
        ),
      );
}

class Labeled extends StatelessWidget {
  const Labeled(this.label, this.child, {super.key});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [T(label, weight: semi), const SizedBox(height: 6), child],
      );
}

class Field extends StatelessWidget {
  const Field(this.label, this.hint,
      {super.key,
      this.controller,
      this.password = false,
      this.lines = 1,
      this.keyboard});
  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool password;
  final int lines;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) => Labeled(
        label,
        TextField(
          controller: controller,
          obscureText: password,
          maxLines: lines,
          keyboardType: keyboard,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(hintText: hint),
        ),
      );
}

class Select extends StatefulWidget {
  const Select(this.label, this.options, {super.key});
  final String label;
  final List<String> options;

  @override
  State<Select> createState() => _SelectState();
}

class _SelectState extends State<Select> {
  late String value = widget.options.first;

  @override
  Widget build(BuildContext context) => Labeled(
        widget.label,
        InputDecorator(
          decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 12)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items: [
                for (final o in widget.options)
                  DropdownMenuItem(value: o, child: T(o)),
              ],
              onChanged: (v) => setState(() => value = v!),
            ),
          ),
        ),
      );
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.route);
  final String label;
  final String icon;
  final String route;
}

class BottomMenu extends StatelessWidget {
  const BottomMenu._(this._items, this.current);
  const BottomMenu.student(String current) : this._(_student, current);
  const BottomMenu.lecturer(String current) : this._(_lecturer, current);
  final List<_NavItem> _items;
  final String current;

  static const _student = [
    _NavItem('Beranda', 'home', 'Beranda'),
    _NavItem('Jadwal', 'cal', 'Jadwal'),
    _NavItem('Izin', 'doc', 'IzinSakit'),
    _NavItem('Riwayat', 'hist', 'Riwayat'),
    _NavItem('Profil', 'user', 'Profil'),
  ];
  static const _lecturer = [
    _NavItem('Kelas', 'cal', 'DosenKelas'),
    _NavItem('Surat (2)', 'doc', 'ReviewSurat'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: C.white,
          border: Border(top: BorderSide(color: C.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 14),
            child: Row(
              children: [
                for (final item in _items)
                  Expanded(
                    child: InkWell(
                      onTap: item.label == current
                          ? null
                          : () => go(context, item.route),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: item.label == current
                                  ? C.mint
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Ic(item.icon, size: 22),
                          ),
                          const SizedBox(height: 2),
                          T(item.label,
                              size: 12,
                              weight: item.label == current
                                  ? bold
                                  : FontWeight.w400),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}
