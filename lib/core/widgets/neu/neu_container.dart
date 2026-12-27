import 'package:material_ui/material_ui.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';

enum NeuStyle { extruded, flat, concave, inset }

/// Permukaan Neumorphic: timbul, datar, cekung (inset), atau concave.
///
/// `extruded` memakai bayangan ganda standar dari NeuPalette. `inset` dan
/// `concave` menggambar inner shadow lewat [CustomPainter] karena BoxShadow
/// Flutter tidak mendukung inset.
class NeuContainer extends StatelessWidget {
  final Widget? child;
  final NeuStyle style;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final double distance;
  final double blur;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final bool accentShadow;

  const NeuContainer({
    super.key,
    this.child,
    this.style = NeuStyle.extruded,
    this.radius = 18,
    this.padding,
    this.margin,
    this.color,
    this.distance = 5,
    this.blur = 12,
    this.onTap,
    this.width,
    this.height,
    this.accentShadow = false,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final bg = color ?? neu.base;
    final r = BorderRadius.circular(radius);

    final content = Padding(
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );

    Widget surface;
    switch (style) {
      case NeuStyle.extruded:
        surface = DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: r,
            border: neu.isDark
                ? Border.all(
                    color: neu.lightShadow.withValues(alpha: 0.35),
                    width: 1,
                  )
                : null,
            boxShadow: neu.extrudedShadows(
              distance: distance,
              blur: blur,
              accent: accentShadow ? neu.primary : null,
            ),
          ),
          child: content,
        );
      case NeuStyle.flat:
        surface = DecoratedBox(
          decoration: BoxDecoration(color: bg, borderRadius: r),
          child: content,
        );
      case NeuStyle.inset:
      case NeuStyle.concave:
        surface = CustomPaint(
          foregroundPainter: _InsetShadowPainter(
            radius: radius,
            dark: neu.darkShadow.withValues(alpha: neu.darkShadow.a * 0.85),
            light: neu.lightShadow,
            distance: style == NeuStyle.concave ? distance * 0.6 : distance,
            blur: blur * 0.6,
            // concave: bayangan di luar (seperti cembung terbalik).
            inner: style == NeuStyle.inset,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: bg, borderRadius: r),
            child: content,
          ),
        );
    }

    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }
    if (width != null || height != null) {
      surface = SizedBox(width: width, height: height, child: surface);
    }
    if (onTap != null) {
      surface = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: surface,
        ),
      );
    }
    return surface;
  }
}

class _InsetShadowPainter extends CustomPainter {
  final double radius;
  final Color dark;
  final Color light;
  final double distance;
  final double blur;
  final bool inner;

  const _InsetShadowPainter({
    required this.radius,
    required this.dark,
    required this.light,
    required this.distance,
    required this.blur,
    required this.inner,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    if (!inner) {
      // Concave: bayangan luar terang di kiri-atas, gelap di kanan-bawah.
      final p = Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      canvas.save();
      canvas.clipPath(Path()..addRect(Offset.zero & size));
      p.color = light;
      canvas.drawRRect(rrect.shift(Offset(-distance, -distance)), p);
      p.color = dark;
      canvas.drawRRect(rrect.shift(Offset(distance, distance)), p);
      canvas.restore();
      return;
    }

    final outer = Path()..addRRect(rrect);
    // Inner shadow: gelap masuk dari kiri-atas, terang dari kanan-bawah.
    _drawBand(canvas, outer, rrect, dark, const Offset(1, 1));
    _drawBand(canvas, outer, rrect, light, const Offset(-1, -1));
  }

  void _drawBand(
    Canvas canvas,
    Path outer,
    RRect rrect,
    Color color,
    Offset dir,
  ) {
    final shifted = Path()
      ..addRRect(rrect.shift(Offset(dir.dx * distance * 2, dir.dy * distance * 2)));
    final band = Path.combine(PathOperation.difference, outer, shifted);
    canvas.save();
    canvas.clipPath(outer);
    canvas.drawPath(
      band,
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InsetShadowPainter old) =>
      old.radius != radius ||
      old.dark != dark ||
      old.light != light ||
      old.distance != distance ||
      old.blur != blur ||
      old.inner != inner;
}
