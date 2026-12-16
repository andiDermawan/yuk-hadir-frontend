import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'domain/models/attendance_session.dart';
import 'icons.dart';
import 'nav.dart';
import 'theme.dart';

export 'icons.dart';
export 'nav.dart';
export 'theme.dart';

class T extends StatelessWidget {
  const T(
    this.text, {
    super.key,
    this.size = 14,
    this.weight = FontWeight.w400,
    this.color = C.ink,
    this.align,
    this.height = 1.45,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final TextAlign? align;
  final double height;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: align,
        maxLines: maxLines,
        overflow: overflow,
        style: TextStyle(
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: height,
        ),
      );
}

const bold = FontWeight.w800;
const semi = FontWeight.w600;

T h1(String text, [double size = 24]) =>
    T(text, size: size, weight: bold, height: 1.25);

T center(
  String text, {
  double size = 14,
  Color color = C.muted,
  FontWeight weight = FontWeight.w400,
}) =>
    T(text, size: size, color: color, weight: weight, align: TextAlign.center);

List<Widget> spaced(List<Widget> children, double gap) => [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(height: gap, width: gap),
        children[i],
      ],
    ];

/// Kerangka halaman: bar atas, isi, dan menu bawah. Isi bisa digulir
/// bila layar HP lebih pendek dari desain, serta mendukung tarik-untuk-muat-ulang.
class Screen extends StatelessWidget {
  const Screen({
    super.key,
    required this.children,
    this.title,
    this.back,
    this.nav,
    this.trailing,
    this.onRefresh,
    this.gap = 14,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
  });

  final List<Widget> children;
  final String? title;
  final String? back;
  final Widget? nav;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final double gap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scrollChild = LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: onRefresh != null
            ? const AlwaysScrollableScrollPhysics()
            : null,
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
    );

    return Scaffold(
      body: SafeArea(
        bottom: nav == null,
        child: Column(
          children: [
            if (title != null) _TopBar(title!, back, trailing: trailing),
            Expanded(
              child: onRefresh != null
                  ? RefreshIndicator(
                      color: C.darkGreen,
                      backgroundColor: C.white,
                      onRefresh: onRefresh!,
                      child: scrollChild,
                    )
                  : scrollChild,
            ),
          ],
        ),
      ),
      bottomNavigationBar: nav,
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar(this.title, this.back, {this.trailing});
  final String title;
  final String? back;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: C.paper,
          border: Border(bottom: BorderSide(color: C.borderSoft)),
        ),
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: back == null
                  ? null
                  : Material(
                      color: C.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: C.line),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => go(context, back!),
                        child: const Tooltip(
                          message: 'Kembali',
                          child: Center(child: Ic('back', size: 20)),
                        ),
                      ),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: T(
                  title,
                  size: 17,
                  weight: bold,
                  align: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            SizedBox(width: 44, height: 44, child: trailing),
          ],
        ),
      );
}

const gapFill = Spacer();

class Btn extends StatelessWidget {
  const Btn(
    this.label,
    this.onTap, {
    super.key,
    this.color = C.amber,
    this.border,
    this.icon,
    this.textColor = C.ink,
    this.isLoading = false,
  }) : _isOutline = false;

  const Btn.outline(
    this.label,
    this.onTap, {
    super.key,
    this.border = C.green,
    this.icon,
    this.textColor = C.ink,
    this.isLoading = false,
  })  : color = C.white,
        _isOutline = true;

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color? border;
  final String? icon;
  final Color textColor;
  final bool isLoading;
  final bool _isOutline;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null || isLoading;
    return Opacity(
      opacity: disabled ? 0.58 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: (!disabled && !_isOutline)
              ? const [
                  BoxShadow(
                    color: C.shadow,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: border == null
                ? BorderSide.none
                : BorderSide(color: border!, width: 1.6),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: disabled ? null : onTap,
            child: SizedBox(
              height: 50,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isLoading) ...[
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ] else if (icon != null) ...[
                      Ic(icon!, size: 19, color: textColor),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: bold,
                          color: textColor,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TextLink extends StatelessWidget {
  const TextLink(
    this.label,
    this.onTap, {
    super.key,
    this.size = 13,
    this.height = 44,
    this.color = C.darkGreen,
  });

  final String label;
  final VoidCallback onTap;
  final double size;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Center(
                child: T(label, size: size, weight: semi, color: color),
              ),
            ),
          ),
        ),
      );
}

class AppCard extends StatelessWidget {
  const AppCard(
    this.children, {
    super.key,
    this.color = C.white,
    this.border = C.line,
    this.padding = 14,
    this.gap = 8,
    this.radius = 16,
    this.divided = false,
    this.onTap,
  });

  final List<Widget> children;
  final Color color;
  final Color border;
  final double padding;
  final double gap;
  final double radius;
  final bool divided;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        if (divided) {
          items.add(Padding(
            padding: EdgeInsets.symmetric(vertical: gap / 2),
            child: const Divider(height: 1, color: C.borderSoft),
          ));
        } else if (gap > 0) {
          items.add(SizedBox(height: gap));
        }
      }
      items.add(children[i]);
    }

    final body = Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: color == C.white
            ? const [
                BoxShadow(
                  color: C.shadow,
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: onTap,
                child: body,
              )
            : body,
      ),
    );
  }
}

/// Banner info/peringatan yang ramah dibaca dengan ikon kontekstual.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner(
    this.message, {
    super.key,
    this.icon = 'info',
    this.color = C.amberSoft,
    this.border = C.yellow,
    this.iconColor = C.inkSoft,
    this.textColor = C.ink,
    this.onTap,
    this.trailing,
  });

  final String message;
  final String icon;
  final Color color;
  final Color border;
  final Color iconColor;
  final Color textColor;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => AppCard(
        color: color,
        border: border,
        padding: 12,
        onTap: onTap,
        [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Ic(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: T(message, size: 13, color: textColor, height: 1.4),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ],
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: T(title, size: 15, weight: bold, color: C.ink)),
          ?trailing,
        ],
      );
}

class InfoRow extends StatelessWidget {
  const InfoRow(
    this.icon,
    this.title, {
    super.key,
    this.sub = '',
    this.trailing,
    this.iconColor = C.ink,
    this.badgeBg,
    this.onTap,
  });

  final String icon;
  final String title;
  final String sub;
  final Widget? trailing;
  final Color iconColor;
  final Color? badgeBg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final iconWidget = badgeBg != null
        ? Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Ic(icon, size: 20, color: iconColor),
          )
        : SizedBox(
            width: 28,
            height: 28,
            child: Center(child: Ic(icon, size: 21, color: iconColor)),
          );

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            iconWidget,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  T(title, size: 14, weight: semi, height: 1.35),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    T(sub, size: 12, color: C.muted, height: 1.35),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: content,
    );
  }
}

const checkMark = Ic('check', size: 20, color: C.darkGreen, width: 2.8);
const chevron = Ic('next', size: 17, color: C.muted);

class Pill extends StatelessWidget {
  const Pill(
    this.label, [
    this.color = C.mint,
    Key? key,
    this.textColor = C.ink,
    this.dotColor,
  ]) : super(key: key);

  final String label;
  final Color color;
  final Color textColor;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: T(
                label,
                size: 11.5,
                weight: semi,
                color: textColor,
                height: 1.2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}

Widget left(Widget child) =>
    Align(alignment: Alignment.centerLeft, child: child);

class AvatarBadge extends StatelessWidget {
  const AvatarBadge(
    this.name, {
    super.key,
    this.size = 46,
    this.color = C.mint,
    this.textColor = C.darkGreen,
  });

  final String name;
  final double size;
  final Color color;
  final Color textColor;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: C.white, width: 2),
          boxShadow: const [
            BoxShadow(color: C.shadow, blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: T(
          _initials,
          size: size * 0.36,
          weight: bold,
          color: textColor,
          height: 1,
        ),
      );
}

class Circle extends StatelessWidget {
  const Circle(
    this.icon,
    this.color, {
    super.key,
    this.size = 112,
    this.iconColor = C.ink,
    this.haloColor,
  });

  final String icon;
  final Color color;
  final double size;
  final Color iconColor;
  final Color? haloColor;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          padding: haloColor != null ? const EdgeInsets.all(10) : EdgeInsets.zero,
          decoration: haloColor != null
              ? BoxDecoration(color: haloColor, shape: BoxShape.circle)
              : null,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Ic(icon, size: size * 0.48, color: iconColor),
          ),
        ),
      );
}

/// Kotak tinggi berwarna mint berisi ikon besar (pengganti foto/pratinjau berkas).
class Preview extends StatelessWidget {
  const Preview(
    this.icon,
    this.label, {
    super.key,
    required this.height,
    required this.iconSize,
    this.subtitle,
    this.onTap,
  });

  final String icon;
  final String label;
  final double height;
  final double iconSize;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Material(
          color: C.mintSoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: C.mint, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: C.mint,
                      shape: BoxShape.circle,
                    ),
                    child: Ic(
                      icon,
                      size: iconSize * 0.65,
                      color: C.darkGreen,
                      width: 1.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  T(
                    label,
                    size: 13,
                    weight: semi,
                    align: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    T(subtitle!, size: 12, color: C.muted, align: TextAlign.center),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}

class Camera extends StatelessWidget {
  const Camera(
    this.label,
    this.progress, {
    super.key,
    this.ring = C.green,
    this.controller,
    this.progressValue,
    this.warning,
    this.isBusy = false,
  });

  final String label;
  final String progress;
  final Color ring;
  final CameraController? controller;
  final double? progressValue;
  final String? warning;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final hasCamera = controller != null && controller!.value.isInitialized;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: C.dark,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: ring.withAlpha(110), width: 1.5),
        ),
        child: Stack(
          children: [
            if (hasCamera)
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller!.value.previewSize?.height ?? 480,
                    height: controller!.value.previewSize?.width ?? 640,
                    child: CameraPreview(controller!),
                  ),
                ),
              ),
            if (hasCamera)
              Positioned.fill(
                child: Container(color: Colors.black.withAlpha(90)),
              ),
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(110),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: T(
                        progress,
                        size: 12,
                        weight: semi,
                        color: C.mint,
                        align: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: 210,
                      height: 264,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        shape: OvalBorder(
                          side: BorderSide(color: ring, width: 4.5),
                        ),
                      ),
                      child: isBusy
                          ? const CircularProgressIndicator(color: C.mint)
                          : hasCamera
                              ? null
                              : const Ic('face',
                                  size: 108, color: C.mint, width: 1.3),
                    ),
                    if (progressValue != null) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: 210,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progressValue!.clamp(0.0, 1.0),
                            minHeight: 7,
                            color: ring,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(120),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: T(
                        label,
                        size: 14.5,
                        weight: semi,
                        color: C.white,
                        align: TextAlign.center,
                      ),
                    ),
                    if (warning != null && warning!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: C.amber.withAlpha(45),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: C.yellow.withAlpha(160)),
                        ),
                        child: T(
                          warning!,
                          size: 12,
                          weight: semi,
                          color: C.yellow,
                          align: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Labeled extends StatelessWidget {
  const Labeled(this.label, this.child, {super.key, this.helper});
  final String label;
  final Widget child;
  final String? helper;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          T(label, size: 13.5, weight: semi, color: C.inkSoft),
          const SizedBox(height: 6),
          child,
          if (helper != null) ...[
            const SizedBox(height: 4),
            T(helper!, size: 12, color: C.muted),
          ],
        ],
      );
}

class Field extends StatefulWidget {
  const Field(
    this.label,
    this.hint, {
    super.key,
    this.controller,
    this.password = false,
    this.lines = 1,
    this.keyboard,
    this.prefixIcon,
    this.textInputAction,
    this.onSubmitted,
    this.helper,
  });

  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool password;
  final int lines;
  final TextInputType? keyboard;
  final String? prefixIcon;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final String? helper;

  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  late bool _obscure = widget.password;

  @override
  Widget build(BuildContext context) => Labeled(
        widget.label,
        TextField(
          controller: widget.controller,
          obscureText: widget.password && _obscure,
          maxLines: widget.password ? 1 : widget.lines,
          keyboardType: widget.keyboard,
          textInputAction: widget.textInputAction,
          onSubmitted: widget.onSubmitted,
          style: const TextStyle(fontSize: 14, color: C.ink),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.prefixIcon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 14, right: 10),
                    child: Ic(widget.prefixIcon!, size: 19, color: C.muted),
                  ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: widget.password
                ? IconButton(
                    tooltip: _obscure ? 'Tampilkan sandi' : 'Sembunyikan sandi',
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Ic(
                      _obscure ? 'eye' : 'eye_off',
                      size: 19,
                      color: C.muted,
                    ),
                  )
                : null,
          ),
        ),
        helper: widget.helper,
      );
}

class Select extends StatefulWidget {
  const Select(
    this.label,
    this.options, {
    super.key,
    this.value,
    this.onChanged,
  });

  final String label;
  final List<String> options;
  final String? value;
  final ValueChanged<String>? onChanged;

  @override
  State<Select> createState() => _SelectState();
}

class _SelectState extends State<Select> {
  late String? _value = widget.value ??
      (widget.options.isNotEmpty ? widget.options.first : null);

  @override
  void didUpdateWidget(covariant Select oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != null && widget.options.contains(widget.value)) {
      _value = widget.value;
    } else if (_value == null || !widget.options.contains(_value)) {
      _value = widget.options.isNotEmpty ? widget.options.first : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeValue =
        widget.value != null && widget.options.contains(widget.value)
            ? widget.value
            : (widget.options.contains(_value)
                ? _value
                : (widget.options.isNotEmpty ? widget.options.first : null));
    return Labeled(
      widget.label,
      InputDecorator(
        decoration: const InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: activeValue,
            isExpanded: true,
            dropdownColor: C.white,
            borderRadius: BorderRadius.circular(14),
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: C.muted),
            items: [
              for (final o in widget.options)
                DropdownMenuItem(
                  value: o,
                  child: T(o, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: widget.options.isEmpty
                ? null
                : (v) {
                    if (v == null) return;
                    setState(() => _value = v);
                    widget.onChanged?.call(v);
                  },
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(
    this.label,
    this.icon,
    this.route, {
    this.keyId,
    this.badgeCount = 0,
  });

  final String label;
  final String icon;
  final String route;
  final String? keyId;
  final int badgeCount;
}

class BottomMenu extends StatelessWidget {
  const BottomMenu._(this._items, this.current);
  const BottomMenu.student(String current) : this._(_student, current);
  BottomMenu.lecturer(String current, {int pendingLeaves = 0})
      : this._(_lecturerItems(pendingLeaves), current);

  final List<_NavItem> _items;
  final String current;

  static const _student = [
    _NavItem('Beranda', 'home', 'Beranda'),
    _NavItem('Jadwal', 'cal', 'Jadwal'),
    _NavItem('Izin', 'doc', 'IzinSakit'),
    _NavItem('Riwayat', 'hist', 'Riwayat'),
    _NavItem('Profil', 'user', 'Profil'),
  ];

  static List<_NavItem> _lecturerItems(int pendingLeaves) => [
        const _NavItem('Kelas', 'cal', 'DosenKelas', keyId: 'Kelas'),
        _NavItem(
          'Surat',
          'doc',
          'ReviewSurat',
          keyId: 'Surat',
          badgeCount: pendingLeaves,
        ),
      ];

  bool _isCurrent(_NavItem item) =>
      item.label == current ||
      item.keyId == current ||
      (item.keyId == 'Surat' && current.startsWith('Surat'));

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: C.white,
          border: Border(top: BorderSide(color: C.borderSoft)),
          boxShadow: [
            BoxShadow(
              color: C.shadow,
              blurRadius: 12,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
            child: Row(
              children: [
                for (final item in _items)
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _isCurrent(item)
                            ? null
                            : () => go(context, item.route),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    width: 54,
                                    height: 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: _isCurrent(item)
                                          ? C.mint
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Ic(
                                      item.icon,
                                      size: 21,
                                      color: _isCurrent(item)
                                          ? C.darkGreen
                                          : C.muted,
                                      width: _isCurrent(item) ? 2.2 : 1.8,
                                    ),
                                  ),
                                  if (item.badgeCount > 0)
                                    Positioned(
                                      right: 4,
                                      top: -2,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: C.orange,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: C.white,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: T(
                                          item.badgeCount > 99
                                              ? '99+'
                                              : '${item.badgeCount}',
                                          size: 10,
                                          weight: bold,
                                          color: C.white,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              T(
                                item.label,
                                size: 11.5,
                                weight: _isCurrent(item) ? bold : semi,
                                color:
                                    _isCurrent(item) ? C.darkGreen : C.muted,
                                height: 1.2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// Dialog konfirmasi aksi penting dengan gaya visual YUKHADIR.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
  Color confirmColor = C.amber,
  Color confirmTextColor = C.ink,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: C.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: C.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            T(title, size: 18, weight: bold),
            const SizedBox(height: 8),
            T(message, size: 13.5, color: C.muted),
            const SizedBox(height: 18),
            Btn(
              confirmLabel,
              () => Navigator.of(ctx).pop(true),
              color: confirmColor,
              textColor: confirmTextColor,
            ),
            const SizedBox(height: 8),
            Btn.outline(
              cancelLabel,
              () => Navigator.of(ctx).pop(false),
              border: C.line,
              textColor: C.inkSoft,
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

Color attendanceStatusBgColor(AttendanceStatus status) => switch (status) {
      AttendanceStatus.hadir => C.mint,
      AttendanceStatus.terlambat ||
      AttendanceStatus.izin ||
      AttendanceStatus.sakit =>
        C.amberSoft,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.badSoft,
    };

Color attendanceStatusDotColor(AttendanceStatus status) => switch (status) {
      AttendanceStatus.hadir => C.darkGreen,
      AttendanceStatus.terlambat ||
      AttendanceStatus.izin ||
      AttendanceStatus.sakit =>
        C.amber,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.red,
    };
