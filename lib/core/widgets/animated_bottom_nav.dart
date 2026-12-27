import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';

class AnimatedBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AnimatedBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [
    (icon: LucideIcons.house, activeIcon: LucideIcons.house, label: 'Beranda'),
    (icon: LucideIcons.clipboardList, activeIcon: LucideIcons.clipboardList, label: 'Persiapan'),
    (icon: LucideIcons.wallet, activeIcon: LucideIcons.wallet, label: 'Keuangan'),
    (icon: LucideIcons.barChart3, activeIcon: LucideIcons.barChart3, label: 'Laporan'),
    (icon: LucideIcons.user, activeIcon: LucideIcons.user, label: 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: neu.base,
        boxShadow: [
          BoxShadow(
            color: neu.darkShadow.withValues(alpha: neu.darkShadow.a * 0.55),
            offset: const Offset(0, -4),
            blurRadius: 12,
          ),
          BoxShadow(
            color: neu.lightShadow.withValues(alpha: neu.lightShadow.a * 0.5),
            offset: const Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / 5;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                    left: currentIndex * itemWidth + 4,
                    top: 6,
                    width: itemWidth - 8,
                    height: 56,
                    child: NeuContainer(
                      style: NeuStyle.inset,
                      radius: 16,
                      color: neu.softPrimary,
                      distance: 3,
                      blur: 6,
                    ),
                  ),
                  Row(
                    children: List.generate(5, (i) {
                      final isActive = i == currentIndex;
                      return Expanded(
                        child: Semantics(
                          button: true,
                          selected: isActive,
                          label: _items[i].label,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onTap(i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.elasticOut,
                                    scale: isActive ? 1.1 : 1.0,
                                    child: Icon(
                                      isActive ? _items[i].activeIcon : _items[i].icon,
                                      color: isActive ? neu.primary : neu.muted,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 250),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                      color: isActive ? neu.primary : neu.muted,
                                    ),
                                    child: Text(_items[i].label),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
