import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/services/notification_service.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import '../../../app/app_init.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _splashDuration = Duration(milliseconds: 2800);

  late final AnimationController _controller;
  late final Animation<double> _outlineProgress;
  late final Animation<double> _outlineOpacity;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _weddingFade;
  late final Animation<Offset> _weddingSlide;
  late final Animation<double> _managementFade;
  late final Animation<Offset> _managementSlide;
  late final Animation<double> _progressFade;
  late final Animation<double> _progressValue;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _splashDuration)
      ..forward();

    _outlineProgress = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.214, curve: Curves.easeInOutCubic),
      ),
    );
    _outlineOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.26, 0.43, curve: Curves.easeIn),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.214, 0.43, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.82, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.214, 0.5, curve: Curves.easeOutBack),
      ),
    );
    _weddingFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.43, 0.643, curve: Curves.easeOut),
    );
    _weddingSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.43, 0.643, curve: Curves.easeOutCubic),
      ),
    );
    _managementFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.643, 0.857, curve: Curves.easeOut),
    );
    _managementSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.643, 0.857, curve: Curves.easeOutCubic),
      ),
    );
    _progressFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.82, 0.93, curve: Curves.easeOut),
    );
    _progressValue = Tween<double>(begin: 0, end: 0.78).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.857, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _bootstrap();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final startedAt = DateTime.now();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    try {
      final state = await ref.read(appInitProvider.future);
      final elapsed = DateTime.now().difference(startedAt);
      final remaining = _splashDuration - elapsed;
      if (remaining > Duration.zero) {
        await Future<void>.delayed(remaining);
      }
      if (!mounted) return;
      switch (state) {
        case AppInitState.needsOnboarding:
          NotificationService.instance.consumePendingPayload();
          context.go('/onboarding');
        case AppInitState.needsSetup:
          NotificationService.instance.consumePendingPayload();
          context.go('/setup-profile');
        case AppInitState.ready:
          final payload = NotificationService.instance.consumePendingPayload();
          if (payload != null) {
            NotificationService.instance.handlePayload(payload);
          }
          context.go('/app');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Inisialisasi gagal: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            palette.isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness:
            palette.isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: palette.base,
        systemNavigationBarDividerColor: palette.base,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness:
            palette.isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final backdropProgress =
                    (_controller.value / 0.4).clamp(0.0, 1.0);
                return CustomPaint(
                  painter: _SplashBackdropPainter(
                    progress: backdropProgress,
                    color: palette.primary,
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 156,
                    height: 156,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        FadeTransition(
                          opacity: _outlineOpacity,
                          child: AnimatedBuilder(
                            animation: _outlineProgress,
                            builder: (context, _) {
                              return CustomPaint(
                                size: const Size(156, 156),
                                painter: _LogoOutlinePainter(
                                  progress: _outlineProgress.value,
                                  color: palette.primary,
                                ),
                              );
                            },
                          ),
                        ),
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: NeuContainer(
                              style: NeuStyle.extruded,
                              radius: 36,
                              color: palette.base,
                              distance: 6,
                              blur: 11,
                              padding: const EdgeInsets.all(8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(28),
                                child: Image.asset(
                                  'assets/icon/app_icon.png',
                                  width: 140,
                                  height: 140,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SlideTransition(
                    position: _weddingSlide,
                    child: FadeTransition(
                      opacity: _weddingFade,
                      child: Text(
                        'Wedding',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: palette.primary,
                              letterSpacing: -0.5,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  SlideTransition(
                    position: _managementSlide,
                    child: FadeTransition(
                      opacity: _managementFade,
                      child: Text(
                        'Management',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: palette.muted,
                              letterSpacing: 1.4,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 44),
                child: FadeTransition(
                  opacity: _progressFade,
                  child: AnimatedBuilder(
                    animation: _progressValue,
                    builder: (context, _) {
                      return SizedBox(
                        width: 140,
                        height: 4,
                        child: LinearProgressIndicator(
                          value: _progressValue.value,
                          minHeight: 4,
                          color: palette.primary,
                          backgroundColor: palette.primary.withValues(
                            alpha: 0.16,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _LogoOutlinePainter extends CustomPainter {
  final double progress;
  final Color color;

  const _LogoOutlinePainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;

    final paths = <Path>[
      Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(62.5, 35.9, 31, 29),
            const Radius.circular(8),
          ),
        ),
      Path()
        ..moveTo(68, 30)
        ..lineTo(68, 38),
      Path()
        ..moveTo(88, 30)
        ..lineTo(88, 38),
      Path()
        ..moveTo(78, 54.5)
        ..cubicTo(74, 51, 70, 47.5, 70, 43.5)
        ..cubicTo(70, 40.5, 72.5, 38.5, 75, 38.5)
        ..cubicTo(76.5, 38.5, 77.5, 39.5, 78, 40.8)
        ..cubicTo(78.5, 39.5, 79.5, 38.5, 81, 38.5)
        ..cubicTo(83.5, 38.5, 86, 40.5, 86, 43.5)
        ..cubicTo(86, 47.5, 82, 51, 78, 54.5)
        ..close(),
      Path()
        ..addOval(
          Rect.fromCircle(center: const Offset(64.3, 98.3), radius: 20),
        ),
      Path()
        ..addOval(
          Rect.fromCircle(center: const Offset(91.7, 98.3), radius: 20),
        ),
    ];

    final metrics = paths.expand((path) => path.computeMetrics()).toList();
    final total = metrics.fold<double>(0, (sum, metric) => sum + metric.length);
    var remaining = total * p;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final metric in metrics) {
      if (remaining <= 0) break;
      final length = metric.length < remaining ? metric.length : remaining;
      canvas.drawPath(metric.extractPath(0, length), stroke);
      remaining -= length;
    }

    final sparkleOpacity = ((p - 0.55) / 0.45).clamp(0.0, 1.0);
    if (sparkleOpacity > 0) {
      _drawSparkle(
        canvas,
        const Offset(122, 62),
        6,
        color,
        sparkleOpacity,
      );
      _drawSparkle(
        canvas,
        const Offset(33, 118),
        4.5,
        color,
        sparkleOpacity * 0.75,
      );
    }
  }

  void _drawSparkle(
    Canvas canvas,
    Offset center,
    double radius,
    Color sparkleColor,
    double opacity,
  ) {
    final inner = radius * 0.2;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy - inner,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy + inner,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy + inner,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy - inner,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = sparkleColor.withValues(alpha: opacity)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _LogoOutlinePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _SplashBackdropPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _SplashBackdropPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;

    final paint = Paint()
      ..color = color.withValues(alpha: 0.10 * p)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final topCurve = Path()
      ..moveTo(-size.width * 0.08, size.height * 0.18)
      ..cubicTo(
        size.width * 0.2,
        size.height * 0.15,
        size.width * 0.32,
        size.height * 0.28,
        size.width * 0.42,
        size.height * 0.46,
      );
    final bottomCurve = Path()
      ..moveTo(size.width * 1.08, size.height * 0.72)
      ..cubicTo(
        size.width * 0.8,
        size.height * 0.68,
        size.width * 0.68,
        size.height * 0.82,
        size.width * 0.58,
        size.height * 0.98,
      );
    canvas.drawPath(topCurve, paint);
    canvas.drawPath(bottomCurve, paint);

    final softPaint = Paint()
      ..color = color.withValues(alpha: 0.06 * p)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.98, size.height * 0.12),
        radius: size.width * 0.42,
      ),
      2.2,
      0.75,
      false,
      softPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
