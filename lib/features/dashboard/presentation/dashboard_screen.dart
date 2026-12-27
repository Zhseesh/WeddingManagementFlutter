import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/providers/navigation_providers.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/features/dashboard/data/dashboard_data.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/transactions/data/transaction_model.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neu = AppTheme.of(context);
    final async = ref.watch(dashboardDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Beranda',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('Wedding Management',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: neu.muted)),
          ],
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => _ErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(dashboardDataProvider),
        ),
        data: (data) {
          if (data == null) return const _EmptyView();
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(dashboardDataProvider);
              await ref.read(dashboardDataProvider.future);
            },
            child: _DashboardContent(data: data),
          );
        },
      ),
    );
  }
}

// Helper untuk pindah tab
void _goToTab(WidgetRef ref, {required int mainTab, int? prepSubTab, int? financeSubTab}) {
  ref.read(mainTabProvider.notifier).state = mainTab;
  if (prepSubTab != null) ref.read(prepTabProvider.notifier).state = prepSubTab;
  if (financeSubTab != null) ref.read(financeTabProvider.notifier).state = financeSubTab;
}

class _DashboardContent extends ConsumerWidget {
  final DashboardData data;
  const _DashboardContent({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _HeroCard(data: data),
        const SizedBox(height: 16),
        _StatsGrid(data: data),
        const SizedBox(height: 20),
        _SectionHead(
          title: 'Ringkasan Anggaran',
          actionLabel: 'Lihat detail',
          onAction: () => _goToTab(ref, mainTab: 2, financeSubTab: 0),
        ),
        const SizedBox(height: 8),
        _CategoryList(categories: data.categories),
        const SizedBox(height: 20),
        _SectionHead(
          title: 'Aktivitas Terbaru',
          actionLabel: 'Semua',
          onAction: () => _goToTab(ref, mainTab: 2, financeSubTab: 1),
        ),
        const SizedBox(height: 8),
        _RecentTransactionsList(items: data.recentTransactions),
        const SizedBox(height: 20),
        const _SectionHead(title: 'Akses Cepat'),
        const SizedBox(height: 8),
        const _QuickActionsGrid(),
      ],
    );
  }
}

// ============================================================
// Hero Countdown
// ============================================================

class _HeroCard extends StatelessWidget {
  final DashboardData data;
  const _HeroCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final days = data.daysToWedding;
    final isPast = days < 0;
    final isToday = days == 0;
    final df = DateFormat('d MMMM yyyy', 'id_ID');
    final dateText = data.profile.weddingDate != null
        ? df.format(data.profile.weddingDate!)
        : 'Tanggal belum diatur';

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        // Gradient aksen lembut: membedakan kartu utama dari kartu ringkasan.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(neu.base, neu.primary, neu.isDark ? 0.30 : 0.18)!,
            Color.lerp(neu.base, neu.primary, neu.isDark ? 0.14 : 0.08)!,
            neu.base,
          ],
        ),
        boxShadow: neu.extrudedShadows(distance: 5, blur: 12),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPast
                        ? 'SELAMAT MENEMPUH HIDUP BARU'
                        : isToday
                            ? 'HARI BAHAGIA TELAH TIBA'
                            : 'MENUJU HARI BAHAGIA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: neu.muted,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (!isPast && !isToday) ...[
                    Text(
                      NumberFormat.decimalPattern('id_ID').format(days),
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: neu.primary,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'Hari lagi menuju pernikahan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: neu.ink,
                      ),
                    ),
                  ] else
                    Text(
                      isPast ? 'Selamat!' : 'Hari ini!',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: neu.primary,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    '${data.profile.partnerOne} & ${data.profile.partnerTwo} · $dateText',
                    style: TextStyle(fontSize: 12, color: neu.muted),
                  ),
                ],
              ),
            ),
            // Lingkaran cekung sebagai jangkar ikon hati.
            NeuContainer(
              style: NeuStyle.inset,
              radius: 36,
              width: 72,
              height: 72,
              padding: const EdgeInsets.all(12),
              color: Color.lerp(neu.base, neu.primary, neu.isDark ? 0.22 : 0.12),
              child: Icon(
                LucideIcons.heart,
                size: 34,
                color: neu.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Stats 2x2
// ============================================================

class _StatsGrid extends StatelessWidget {
  final DashboardData data;
  const _StatsGrid({required this.data});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final percent = data.budgetPercent;
    final items = [
      _StatItem(
        label: 'Total Anggaran',
        value: CurrencyFormatter.format(data.totalBudget),
        icon: LucideIcons.wallet,
        color: neu.primary,
        bg: neu.softPrimary,
      ),
      _StatItem(
        label: 'Total Terbayar',
        value: CurrencyFormatter.format(data.totalPaid),
        icon: LucideIcons.circleCheck,
        color: AppTheme.success,
        bg: neu.softSuccess,
      ),
      _StatItem(
        label: 'Sisa Anggaran',
        value: CurrencyFormatter.format(data.remainingBudget),
        icon: LucideIcons.piggyBank,
        color: AppTheme.tertiary,
        bg: neu.isDark ? const Color(0xFF1B2A44) : const Color(0xFFDCE7FA),
      ),
      _StatItem(
        label: 'Progres',
        value: '${percent.toStringAsFixed(1).replaceAll('.', ',')}%',
        icon: LucideIcons.trendingUp,
        color: AppTheme.warning,
        bg: neu.softWarning,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items
              .map((it) => SizedBox(
                    width: width,
                    child: _StatCard(item: it),
                  ))
              .toList(),
        );
      },
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });
}

class _StatCard extends StatelessWidget {
  final _StatItem item;
  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return NeuContainer(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          NeuContainer(
            style: NeuStyle.inset,
            radius: 12,
            padding: const EdgeInsets.all(9),
            color: item.bg,
            distance: 2,
            blur: 4,
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: neu.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: neu.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Section head
// ============================================================

class _SectionHead extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionHead({
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: neu.ink,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: neu.primary,
              backgroundColor: neu.softPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(44, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

// ============================================================
// Category list (Ringkasan Anggaran)
// ============================================================

class _CategoryList extends StatelessWidget {
  final List<DashboardCategory> categories;
  const _CategoryList({required this.categories});

  Color _parseHex(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    try {
      final cleaned = hex.replaceFirst('#', '');
      return Color(int.parse('FF$cleaned', radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    if (categories.isEmpty) {
      return NeuContainer(
        radius: 18,
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Belum ada kategori anggaran.',
            style: TextStyle(fontSize: 12, color: neu.muted),
          ),
        ),
      );
    }
    final totalCategoryBudget =
        categories.fold<int>(0, (sum, c) => sum + c.budget);
    return NeuContainer(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          if (totalCategoryBudget == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(LucideIcons.info, size: 14, color: neu.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Anggaran kategori belum dialokasikan.',
                      style: TextStyle(fontSize: 11, color: neu.muted),
                    ),
                  ),
                ],
              ),
            ),
          ...categories.asMap().entries.map((entry) {
          final index = entry.key;
          final c = entry.value;
          final color = _parseHex(c.colorHex, neu.primary);
          return Column(
            children: [
              if (index > 0) const NeuDivider(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: neu.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 0,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${CurrencyFormatter.format(c.spent)} / ${CurrencyFormatter.format(c.budget)}',
                              style: TextStyle(fontSize: 11, color: neu.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    NeuProgressBar(value: c.progress, height: 8, color: color),
                  ],
                ),
              ),
            ],
          );
        }),
        ],
      ),
    );
  }
}

// ============================================================
// Recent transactions (Aktivitas Terbaru)
// ============================================================

class _RecentTransactionsList extends StatelessWidget {
  final List<TransactionModel> items;
  const _RecentTransactionsList({required this.items});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    if (items.isEmpty) {
      return NeuContainer(
        radius: 18,
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            NeuContainer(
              style: NeuStyle.inset,
              radius: 28,
              width: 56,
              height: 56,
              child: Icon(LucideIcons.receipt, size: 26, color: neu.muted),
            ),
            const SizedBox(height: 10),
            Text(
              'Belum ada transaksi',
              style: TextStyle(fontSize: 13, color: neu.ink),
            ),
            const SizedBox(height: 2),
            Text(
              'Tekan + Transaksi untuk mulai mencatat',
              style: TextStyle(fontSize: 11, color: neu.muted),
            ),
          ],
        ),
      );
    }
    return NeuContainer(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final tx = entry.value;
          final isLast = entry.key == items.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _RecentTile(tx: tx),
              ),
              if (!isLast) const NeuDivider(height: 2),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  final TransactionModel tx;
  const _RecentTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final isIncome = tx.isIncome;
    final color = isIncome ? AppTheme.success : AppTheme.error;
    final bgColor = isIncome ? neu.softSuccess : neu.softError;
    final sign = isIncome ? '+' : '-';
    final title = tx.description?.isNotEmpty == true
        ? tx.description!
        : (tx.source?.isNotEmpty == true
            ? tx.source!
            : (isIncome ? 'Pemasukan' : 'Pengeluaran'));
    final df = DateFormat('d MMM yyyy', 'id_ID');

    return Row(
      children: [
        NeuContainer(
          style: NeuStyle.inset,
          radius: 11,
          width: 36,
          height: 36,
          color: bgColor,
          distance: 2,
          blur: 4,
          child: Icon(
            isIncome ? LucideIcons.arrowDown : LucideIcons.arrowUp,
            color: color,
            size: 18,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: neu.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                df.format(tx.transactionDate),
                style: TextStyle(fontSize: 11, color: neu.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '$sign${CurrencyFormatter.format(tx.amount)}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Quick actions (Akses Cepat)
// ============================================================

class _QuickActionsGrid extends ConsumerWidget {
  const _QuickActionsGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neu = AppTheme.of(context);

    final actions = [
      _QuickAction(
        label: 'Vendor',
        icon: LucideIcons.store,
        color: neu.primary,
        bgColor: neu.softPrimary,
        onTap: () => _goToTab(ref, mainTab: 1, prepSubTab: 0),
      ),
      _QuickAction(
        label: 'Lamaran',
        icon: LucideIcons.gem,
        color: AppTheme.secondary,
        bgColor: neu.isDark ? const Color(0xFF2A2342) : const Color(0xFFE9E1FB),
        onTap: () => _goToTab(ref, mainTab: 1, prepSubTab: 2),
      ),
      _QuickAction(
        label: 'Seserahan',
        icon: LucideIcons.gift,
        color: AppTheme.warning,
        bgColor: neu.softWarning,
        onTap: () => _goToTab(ref, mainTab: 1, prepSubTab: 3),
      ),
      _QuickAction(
        label: 'Transaksi',
        icon: LucideIcons.receipt,
        color: AppTheme.tertiary,
        bgColor: neu.isDark ? const Color(0xFF1B2A44) : const Color(0xFFDCE7FA),
        onTap: () => _goToTab(ref, mainTab: 2, financeSubTab: 1),
      ),
      _QuickAction(
        label: 'Cicilan',
        icon: LucideIcons.calendarCheck,
        color: AppTheme.success,
        bgColor: neu.softSuccess,
        onTap: () => _goToTab(ref, mainTab: 2, financeSubTab: 2),
      ),
      _QuickAction(
        label: 'Checklist',
        icon: LucideIcons.listChecks,
        color: AppTheme.error,
        bgColor: neu.softError,
        onTap: () => _goToTab(ref, mainTab: 1, prepSubTab: 1),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 3;
        const gap = 10.0;
        final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: actions
              .map((a) => SizedBox(width: width, child: _QuickActionButton(action: a)))
              .toList(),
        );
      },
    );
  }
}

class _QuickAction {
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });
}

class _QuickActionButton extends StatelessWidget {
  final _QuickAction action;
  const _QuickActionButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return NeuContainer(
      radius: 16,
      onTap: action.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        child: Column(
          children: [
            NeuContainer(
              style: NeuStyle.inset,
              radius: 20,
              padding: const EdgeInsets.all(8),
              color: action.bgColor,
              distance: 2,
              blur: 4,
              child: Icon(action.icon, size: 20, color: action.color),
            ),
            const SizedBox(height: 8),
            Text(
              action.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: neu.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Empty & Error states
// ============================================================

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Profil pernikahan belum dibuat. Restart aplikasi untuk setup.',
          textAlign: TextAlign.center,
          style: TextStyle(color: neu.muted),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.circleAlert, size: 48, color: AppTheme.error),
            const SizedBox(height: 12),
            Text(
              'Gagal memuat data',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: neu.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: neu.muted),
            ),
            const SizedBox(height: 16),
            NeuButton(
              label: 'Coba Lagi',
              icon: LucideIcons.refreshCw,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
