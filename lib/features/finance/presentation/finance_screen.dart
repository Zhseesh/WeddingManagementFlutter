import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/providers/navigation_providers.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/features/budget/presentation/budget_screen.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/installments/presentation/installment_form_sheet.dart';
import 'package:weddingmanagementf/features/installments/presentation/installment_list_screen.dart';
import 'package:weddingmanagementf/features/transactions/data/transaction_model.dart';
import 'package:weddingmanagementf/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:weddingmanagementf/features/transactions/presentation/transaction_form_sheet.dart';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(financeTabProvider).clamp(0, 2);
    _tab = TabController(length: 3, vsync: this, initialIndex: initialIndex);

    _tab.addListener(() {
      if (mounted) {
        setState(() {});
        if (ref.read(financeTabProvider) != _tab.index) {
          ref.read(financeTabProvider.notifier).state = _tab.index;
        }
      }
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  void _onAdd() {
    if (_tab.index == 1) {
      showTransactionFormSheet(context);
    } else if (_tab.index == 2) {
      showInstallmentFormSheet(context);
    }
  }

  static const _fabLabels = ['', 'Transaksi', 'Cicilan'];

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    ref.listen<int>(financeTabProvider, (previous, next) {
      if (mounted && _tab.index != next) {
        _tab.animateTo(next);
      }
    });

    final targetIndex = ref.watch(financeTabProvider).clamp(0, 2);
    if (_tab.index != targetIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tab.index != targetIndex) {
          _tab.animateTo(targetIndex);
        }
      });
    }

    final dashboardAsync = ref.watch(dashboardDataProvider);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final showFab = _tab.index > 0 && !isKeyboardOpen;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Keuangan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('Anggaran, transaksi, dan cicilan',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: neu.muted)),
          ],
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              if (dashboardAsync.hasValue)
                _FinanceStats(data: dashboardAsync.value!),
              if (dashboardAsync.hasValue) const SizedBox(height: 16),
              NeuTabBar(
                controller: _tab,
                tabs: const ['Anggaran', 'Transaksi', 'Cicilan'],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tab,
                  children: const [
                    BudgetScreen(),
                    _TransactionTab(),
                    InstallmentListScreen(),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: IgnorePointer(
              ignoring: !showFab || _tab.indexIsChanging,
              child: AnimatedSlide(
                offset: showFab ? Offset.zero : const Offset(0, 0.5),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: showFab ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Semantics(
                    button: true,
                    label: 'Tambah ${_tab.index > 0 ? _fabLabels[_tab.index] : ''}',
                    excludeSemantics: true,
                    child: NeuContainer(
                      style: NeuStyle.extruded,
                      radius: 18,
                      color: neu.primary,
                      distance: 4,
                      blur: 8,
                      accentShadow: true,
                      onTap: _onAdd,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.plus,
                              size: 20, color: neu.onPrimary),
                          const SizedBox(width: 6),
                          Text(
                            _tab.index > 0 ? _fabLabels[_tab.index] : '',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: neu.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab bar Neumorphic: track cekung dengan pill aktif yang meluncur
/// mengikuti posisi tab.
class NeuTabBar extends StatelessWidget {
  final TabController controller;
  final List<String> tabs;
  final EdgeInsetsGeometry? margin;

  const NeuTabBar({
    super.key,
    required this.controller,
    required this.tabs,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    return Padding(
      padding: margin ?? const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: NeuContainer(
        style: NeuStyle.inset,
        radius: 14,
        padding: const EdgeInsets.all(4),
        distance: 3,
        blur: 6,
        child: SizedBox(
          height: 40,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / tabs.length;
              return AnimatedBuilder(
                animation: controller.animation ?? controller,
                builder: (context, _) {
                  final position =
                      (controller.animation?.value ?? controller.index.toDouble())
                          .clamp(0.0, tabs.length - 1.0);
                  return Stack(
                    children: [
                      Positioned(
                        left: position * tabWidth,
                        top: 0,
                        bottom: 0,
                        width: tabWidth,
                        child: NeuContainer(
                          style: NeuStyle.extruded,
                          radius: 10,
                          color: neu.base,
                          distance: 3,
                          blur: 6,
                        ),
                      ),
                      Row(
                        children: List.generate(tabs.length, (i) {
                          final active = controller.index == i;
                          final t =
                              (1 - (position - i).abs()).clamp(0.0, 1.0);
                          return Expanded(
                            child: Semantics(
                              button: true,
                              selected: active,
                              label: tabs[i],
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => controller.animateTo(i),
                                child: Center(
                                  child: Text(
                                    tabs[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: t > 0.5
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: Color.lerp(
                                        neu.muted,
                                        neu.primary,
                                        t,
                                      ),
                                    ),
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
              );
            },
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Finance Stats
// ============================================================

class _FinanceStats extends StatelessWidget {
  final dynamic data;
  const _FinanceStats({required this.data});

  @override
  Widget build(BuildContext context) {
    final neu = AppTheme.of(context);
    final items = [
      _FinanceStatItem(
        label: 'Anggaran',
        value: CurrencyFormatter.format(data.totalBudget),
        icon: LucideIcons.wallet,
        color: neu.primary,
        bg: neu.softPrimary,
      ),
      _FinanceStatItem(
        label: 'Pemasukan',
        value: CurrencyFormatter.format(data.totalIncome),
        icon: LucideIcons.arrowDown,
        color: AppTheme.success,
        bg: neu.softSuccess,
      ),
      _FinanceStatItem(
        label: 'Pengeluaran',
        value: CurrencyFormatter.format(data.totalPaid),
        icon: LucideIcons.arrowUp,
        color: AppTheme.error,
        bg: neu.softError,
      ),
      _FinanceStatItem(
        label: 'Sisa',
        value: CurrencyFormatter.format(data.remainingBudget),
        icon: LucideIcons.piggyBank,
        color: AppTheme.tertiary,
        bg: neu.isDark ? const Color(0xFF1B2A44) : const Color(0xFFDCE7FA),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 12.0;
          final width = (constraints.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: items
                .map((it) =>
                    SizedBox(width: width, child: _FinanceStatCard(item: it)))
                .toList(),
          );
        },
      ),
    );
  }
}

class _FinanceStatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;
  const _FinanceStatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });
}

class _FinanceStatCard extends StatelessWidget {
  final _FinanceStatItem item;
  const _FinanceStatCard({required this.item});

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
// Transaction Tab
// ============================================================

class _TransactionTab extends ConsumerWidget {
  const _TransactionTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neu = AppTheme.of(context);
    final listAsync = ref.watch(transactionListProvider);
    final filter = ref.watch(transactionTypeFilterProvider);

    Widget chip(String label, String? value) {
      final selected = filter == value;
      return NeuContainer(
        style: selected ? NeuStyle.inset : NeuStyle.extruded,
        radius: 12,
        onTap: () {
          ref.read(transactionTypeFilterProvider.notifier).state = value;
        },
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        color: selected ? neu.softPrimary : neu.base,
        distance: selected ? 3 : 4,
        blur: selected ? 6 : 8,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? neu.primary : neu.ink,
          ),
        ),
      );
    }

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              chip('Semua', null),
              const SizedBox(width: 8),
              chip('Masuk', 'income'),
              const SizedBox(width: 8),
              chip('Keluar', 'expense'),
            ],
          ),
        ),
        Expanded(
          child: listAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (items) {
              if (items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NeuContainer(
                          style: NeuStyle.inset,
                          radius: 28,
                          width: 56,
                          height: 56,
                          child: Icon(LucideIcons.receipt,
                              size: 26, color: neu.muted),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada transaksi',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: neu.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tekan + Transaksi untuk mulai mencatat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: neu.muted),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(transactionListProvider);
                  await ref.read(transactionListProvider.future);
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _TransactionCard(tx: items[i]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final TransactionModel tx;
  const _TransactionCard({required this.tx});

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

    return NeuContainer(
      radius: 16,
      onTap: () => context.push('/finance/transaction/${tx.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            NeuContainer(
              style: NeuStyle.inset,
              radius: 12,
              width: 40,
              height: 40,
              color: tx.isVoid ? neu.line : bgColor,
              distance: 2,
              blur: 4,
              child: Icon(
                isIncome ? LucideIcons.arrowDown : LucideIcons.arrowUp,
                color: tx.isVoid ? neu.muted : color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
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
                      color: tx.isVoid ? neu.muted : neu.ink,
                      decoration:
                          tx.isVoid ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${df.format(tx.transactionDate)}${tx.isVoid ? ' · VOID' : ''}',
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
                    color: tx.isVoid ? neu.muted : color,
                    decoration: tx.isVoid ? TextDecoration.lineThrough : null,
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
