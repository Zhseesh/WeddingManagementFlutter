import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingPage> _pages = [
    _OnboardingPage(
      illustration: _OnboardingIllustration.plan,
      title: 'Rencanakan\nPernikahan Impianmu',
      description:
          'Atur seluruh persiapan dari checklist, jadwal, hingga konsep pernikahan impianmu dalam satu tempat.',
    ),
    _OnboardingPage(
      illustration: _OnboardingIllustration.budget,
      title: 'Kelola Budget &\nVendor Mudah',
      description:
          'Pantau pengeluaran agar tidak over-budget dan kelola semua kontak vendor pernikahanmu secara praktis.',
    ),
    _OnboardingPage(
      illustration: _OnboardingIllustration.guests,
      title: 'Undangan & Daftar\nTamu Praktis',
      description:
          'Kirim undangan digital interaktif dan kelola RSVP tamu undangan secara real-time dari ponselmu.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish() {
    // Jangan panggil markOnboardingDone di sini!
    context.go('/setup-profile');
  }

  void _next() {
    if (_currentPage == _pages.length - 1) {
      _finish();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final isLast = _currentPage == _pages.length - 1;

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
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (context, i) =>
                      _OnboardingPageView(page: _pages[i]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                child: SizedBox(
                  height: 50,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: isLast
                        ? NeuButton(
                            key: const ValueKey('onboarding-start'),
                            label: 'Mulai Sekarang',
                            variant: NeuButtonVariant.primary,
                            expand: true,
                            minHeight: 50,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            onPressed: _finish,
                          )
                        : Row(
                            key: const ValueKey('onboarding-nav'),
                            children: [
                              NeuButton(
                                label: 'Lewati',
                                variant: NeuButtonVariant.surface,
                                minHeight: 50,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                onPressed: _finish,
                              ),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(_pages.length, (i) {
                                    final active = i == _currentPage;
                                    return AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: active
                                            ? palette.primary
                                            : palette.base,
                                        border: active
                                            ? null
                                            : Border.all(
                                                color: palette.line,
                                                width: 1.4,
                                              ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                              NeuButton(
                                label: 'Lanjut',
                                variant: NeuButtonVariant.primary,
                                minHeight: 50,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 10,
                                ),
                                onPressed: _next,
                              ),
                            ],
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
}

class _OnboardingPageView extends StatelessWidget {
  final _OnboardingPage page;

  const _OnboardingPageView({required this.page});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 280,
                  height: 272,
                  child: _buildIllustration(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 62),
            child: Align(
              alignment: Alignment.topCenter,
              child: Text(
                page.title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.18,
                  letterSpacing: -0.6,
                  color: palette.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: Alignment.topCenter,
                child: Text(
                  page.description,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    height: 1.55,
                    color: palette.muted,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildIllustration() {
    switch (page.illustration) {
      case _OnboardingIllustration.plan:
        return const _PlanIllustration();
      case _OnboardingIllustration.budget:
        return const _BudgetIllustration();
      case _OnboardingIllustration.guests:
        return const _GuestsIllustration();
    }
  }
}

class _PlanIllustration extends StatelessWidget {
  const _PlanIllustration();

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        NeuContainer(
          style: NeuStyle.extruded,
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          distance: 4,
          blur: 10,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              NeuContainer(
                style: NeuStyle.inset,
                radius: 10,
                width: 36,
                height: 36,
                color: palette.base,
                padding: const EdgeInsets.all(7),
                child: Center(child: _RingsMark(size: 14)),
              ),
              const SizedBox(width: 10),
              Text(
                'Wedding\nManagement',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                children: [
                  _CheckTask(label: 'Pesan Gedung', done: true),
                  SizedBox(height: 8),
                  _CheckTask(label: 'Pilih Katering', done: true),
                  SizedBox(height: 8),
                  _CheckTask(label: 'Fitting Gaun', done: false),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const _CountdownBadge(),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: 190,
          height: 78,
          child: CustomPaint(painter: _CouplePainter(color: palette.primary)),
        ),
      ],
    );
  }
}

class _CheckTask extends StatelessWidget {
  final String label;
  final bool done;

  const _CheckTask({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: NeuStyle.extruded,
      radius: 10,
      color: done ? palette.softPrimary : palette.base,
      distance: 2.5,
      blur: 6,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: done ? palette.primary : palette.base,
              borderRadius: BorderRadius.circular(4),
              border: done
                  ? null
                  : Border.all(
                      color: palette.muted.withValues(alpha: 0.6),
                      width: 1.4,
                    ),
            ),
            child: done
                ? Icon(LucideIcons.check, size: 11, color: palette.onPrimary)
                : null,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: palette.ink,
              ),
            ),
          ),
          if (done) Icon(LucideIcons.check, size: 12, color: palette.primary),
        ],
      ),
    );
  }
}

class _CountdownBadge extends StatelessWidget {
  const _CountdownBadge();

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: NeuStyle.extruded,
      radius: 18,
      width: 86,
      height: 86,
      padding: const EdgeInsets.all(6),
      distance: 3.5,
      blur: 9,
      child: CustomPaint(
        painter: _RingProgressPainter(
          progress: 0.72,
          track: palette.line,
          color: palette.primary,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '120',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: palette.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Hari Lagi',
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  color: palette.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetIllustration extends StatelessWidget {
  const _BudgetIllustration();

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _LogoBadge(),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 118,
              child: Column(
                children: [
                  NeuContainer(
                    style: NeuStyle.extruded,
                    radius: 14,
                    padding: const EdgeInsets.all(9),
                    distance: 3,
                    blur: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Budget Tracker',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: SizedBox(
                            width: 68,
                            height: 68,
                            child: CustomPaint(
                              painter: _DonutPainter(
                                progress: 0.62,
                                track: palette.line,
                                color: palette.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const _RatingCard(value: '4'),
                  const SizedBox(height: 6),
                  const _RatingCard(value: '3'),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  const _CategoryBar(
                    label: 'Gedung & Dekorasi',
                    progress: 0.78,
                  ),
                  const SizedBox(height: 8),
                  const _CategoryBar(label: 'Katering', progress: 0.58),
                  const SizedBox(height: 8),
                  const _CategoryBar(label: 'Fotografi', progress: 0.42),
                  const SizedBox(height: 8),
                  NeuContainer(
                    style: NeuStyle.extruded,
                    radius: 12,
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                    distance: 3,
                    blur: 8,
                    height: 70,
                    child: _MiniBarChart(color: palette.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RatingCard extends StatelessWidget {
  final String value;

  const _RatingCard({required this.value});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: NeuStyle.extruded,
      radius: 10,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      distance: 2.5,
      blur: 6,
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: palette.softPrimary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: palette.line,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(LucideIcons.star, size: 11, color: palette.primary),
          const SizedBox(width: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final String label;
  final double progress;

  const _CategoryBar({required this.label, required this.progress});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: NeuStyle.extruded,
      radius: 10,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      distance: 2.5,
      blur: 6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: palette.ink,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              color: palette.primary,
              backgroundColor: palette.line,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBarChart extends StatelessWidget {
  final Color color;

  const _MiniBarChart({required this.color});

  @override
  Widget build(BuildContext context) {
    const heights = [16.0, 26.0, 20.0, 32.0, 42.0];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(heights.length, (i) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Container(
              height: heights[i],
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.28 + i * 0.14),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _GuestsIllustration extends StatelessWidget {
  const _GuestsIllustration();

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _LogoBadge(),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _InvitationCard(),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  const _GuestStat(label: 'Hadir', value: '180'),
                  const SizedBox(height: 8),
                  const _GuestStat(label: 'Tidak Hadir', value: '15'),
                  const SizedBox(height: 8),
                  NeuContainer(
                    style: NeuStyle.extruded,
                    radius: 12,
                    padding: const EdgeInsets.all(8),
                    distance: 3,
                    blur: 8,
                    height: 86,
                    child: CustomPaint(
                      painter: _SeatingChartPainter(
                        line: palette.line,
                        dot: palette.primary.withValues(alpha: 0.38),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard();

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    Widget line(double width) {
      return Container(
        width: width,
        height: 2,
        decoration: BoxDecoration(
          color: palette.muted.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(99),
        ),
      );
    }

    return NeuContainer(
      style: NeuStyle.extruded,
      radius: 18,
      width: 104,
      height: 196,
      padding: const EdgeInsets.all(7),
      distance: 3.5,
      blur: 9,
      child: NeuContainer(
        style: NeuStyle.inset,
        radius: 12,
        color: palette.base,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          children: [
            _RingsMark(size: 13),
            const SizedBox(height: 8),
            line(34),
            const SizedBox(height: 4),
            line(24),
            const SizedBox(height: 10),
            Icon(LucideIcons.heart, size: 12, color: palette.primary),
            const SizedBox(height: 10),
            line(40),
            const SizedBox(height: 4),
            line(36),
            const SizedBox(height: 4),
            line(28),
            const Spacer(),
            Icon(
              LucideIcons.sparkles,
              size: 12,
              color: palette.primary.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuestStat extends StatelessWidget {
  final String label;
  final String value;

  const _GuestStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: NeuStyle.extruded,
      radius: 10,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      distance: 2.5,
      blur: 6,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: palette.ink,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: palette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoBadge extends StatelessWidget {
  const _LogoBadge();

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      style: NeuStyle.extruded,
      radius: 14,
      color: palette.softPrimary,
      padding: const EdgeInsets.all(9),
      distance: 3,
      blur: 8,
      child: const _RingsMark(size: 20),
    );
  }
}

class _RingsMark extends StatelessWidget {
  final double size;

  const _RingsMark({this.size = 22});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return SizedBox(
      width: size * 1.55,
      height: size,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.primary,
                  width: size * 0.13,
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.primary,
                  width: size * 0.13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color color;

  const _RingProgressPainter({
    required this.progress,
    required this.track,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 3;

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.track != track ||
        oldDelegate.color != color;
  }
}

class _DonutPainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color color;

  const _DonutPainter({
    required this.progress,
    required this.track,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 5;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.track != track ||
        oldDelegate.color != color;
  }
}

class _SeatingChartPainter extends CustomPainter {
  final Color line;
  final Color dot;

  const _SeatingChartPainter({required this.line, required this.dot});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final table = Path()
      ..moveTo(w * 0.34, h * 0.18)
      ..lineTo(w * 0.34, h * 0.55)
      ..quadraticBezierTo(w * 0.34, h * 0.72, w * 0.5, h * 0.72)
      ..quadraticBezierTo(w * 0.66, h * 0.72, w * 0.66, h * 0.55)
      ..lineTo(w * 0.66, h * 0.18);
    canvas.drawPath(
      table,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dotPaint = Paint()..color = dot;
    void drawDot(double x, double y) {
      canvas.drawCircle(Offset(w * x, h * y), 3.2, dotPaint);
    }

    for (var i = 0; i < 5; i++) {
      drawDot(0.2 + i * 0.15, 0.08);
    }
    drawDot(0.16, 0.3);
    drawDot(0.16, 0.52);
    drawDot(0.84, 0.3);
    drawDot(0.84, 0.52);
    for (var i = 0; i < 4; i++) {
      drawDot(0.29 + i * 0.14, 0.92);
    }
  }

  @override
  bool shouldRepaint(covariant _SeatingChartPainter oldDelegate) {
    return oldDelegate.line != line || oldDelegate.dot != dot;
  }
}

class _CouplePainter extends CustomPainter {
  final Color color;

  const _CouplePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width / 2;
    const figureY = 8.0;
    final groomX = cx - 14;
    final brideX = cx + 14;

    canvas.drawCircle(Offset(groomX, figureY + 8), 8, stroke);
    canvas.drawCircle(Offset(brideX, figureY + 8), 8, stroke);

    final groomBody = Path()
      ..moveTo(groomX - 8, figureY + 19)
      ..lineTo(groomX + 8, figureY + 19)
      ..lineTo(groomX + 7, figureY + 40)
      ..lineTo(groomX - 7, figureY + 40)
      ..close();
    canvas.drawPath(groomBody, stroke);
    canvas.drawLine(
      Offset(groomX - 4, figureY + 40),
      Offset(groomX - 5, figureY + 58),
      stroke,
    );
    canvas.drawLine(
      Offset(groomX + 4, figureY + 40),
      Offset(groomX + 5, figureY + 58),
      stroke,
    );
    canvas.drawLine(
      Offset(groomX + 8, figureY + 23),
      Offset(groomX + 18, figureY + 30),
      stroke,
    );

    final dress = Path()
      ..moveTo(brideX - 6, figureY + 19)
      ..lineTo(brideX + 6, figureY + 19)
      ..lineTo(brideX + 14, figureY + 58)
      ..lineTo(brideX - 14, figureY + 58)
      ..close();
    canvas.drawPath(dress, stroke);
    canvas.drawLine(
      Offset(brideX - 6, figureY + 23),
      Offset(brideX - 16, figureY + 30),
      stroke,
    );
    canvas.drawCircle(Offset(brideX - 12, figureY + 34), 5, stroke);

    _drawBranch(
      canvas,
      Offset(cx - 58, figureY + 56),
      Offset(cx - 80, figureY + 18),
      stroke,
      1,
    );
    _drawBranch(
      canvas,
      Offset(cx + 58, figureY + 56),
      Offset(cx + 80, figureY + 18),
      stroke,
      -1,
    );
  }

  void _drawBranch(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint stroke,
    double dir,
  ) {
    final control = Offset(
      start.dx + (end.dx - start.dx) * 0.2,
      (start.dy + end.dy) / 2,
    );
    final stem = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(stem, stroke);

    for (var i = 1; i <= 4; i++) {
      final t = i / 5;
      final x = start.dx + (end.dx - start.dx) * t;
      final y =
          (1 - t) * (1 - t) * start.dy +
          2 * (1 - t) * t * control.dy +
          t * t * end.dy;
      _drawLeaf(canvas, Offset(x - 4 * dir, y), -0.7 * dir, stroke);
      _drawLeaf(canvas, Offset(x + 4 * dir, y - 2), 0.7 * dir, stroke);
    }
  }

  void _drawLeaf(Canvas canvas, Offset center, double angle, Paint stroke) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 7, height: 3.4),
      stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CouplePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

enum _OnboardingIllustration { plan, budget, guests }

class _OnboardingPage {
  final _OnboardingIllustration illustration;
  final String title;
  final String description;

  const _OnboardingPage({
    required this.illustration,
    required this.title,
    required this.description,
  });
}
