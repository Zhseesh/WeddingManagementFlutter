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
      icon: LucideIcons.heart,
      title: 'Rencanakan Pernikahan Impian',
      description: 'Kelola anggaran, vendor, hingga persiapan administrasi KUA dalam satu aplikasi.',
    ),
    _OnboardingPage(
      icon: LucideIcons.wallet,
      title: 'Kelola Anggaran dengan Mudah',
      description: 'Catat pemasukan, pengeluaran, dan pantau sisa anggaran secara real-time.',
    ),
    _OnboardingPage(
      icon: LucideIcons.listChecks,
      title: 'Pantau Semua Persiapan',
      description: 'Lacak vendor, cicilan, lamaran, seserahan, dan checklist dalam satu tempat.',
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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: NeuButton(
                  label: 'Lewati',
                  variant: NeuButtonVariant.soft,
                  minHeight: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  onPressed: _finish,
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, i) {
                  final page = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        NeuContainer(
                          style: NeuStyle.inset,
                          radius: 52,
                          width: 104,
                          height: 104,
                          color: palette.softPrimary,
                          distance: 4,
                          blur: 8,
                          child: Icon(page.icon, size: 48, color: palette.primary),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          page.description,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: palette.muted),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: active ? palette.primary : palette.line,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  NeuButton(
                    label: _currentPage == _pages.length - 1 ? 'Mulai' : 'Lanjut',
                    variant: NeuButtonVariant.primary,
                    expand: true,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage {
  final IconData icon;
  final String title;
  final String description;
  const _OnboardingPage({required this.icon, required this.title, required this.description});
}
