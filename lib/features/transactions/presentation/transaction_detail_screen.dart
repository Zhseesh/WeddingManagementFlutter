import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/transactions/data/transaction_model.dart';
import 'package:weddingmanagementf/features/transactions/presentation/providers/transaction_providers.dart';

class TransactionDetailScreen extends ConsumerWidget {
  final int transactionId;
  const TransactionDetailScreen({super.key, required this.transactionId});

  Future<void> _void(
    BuildContext context,
    WidgetRef ref,
    TransactionModel tx,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Void transaksi?'),
        content: const Text(
          'Transaksi tidak akan dihapus, tetapi tidak lagi dihitung '
          'dalam ringkasan dan laporan.',
        ),
        actions: [
          NeuDialogActions(
            secondaryLabel: 'Batal',
            onSecondary: () => Navigator.of(ctx).pop(false),
            primaryLabel: 'Void',
            primaryVariant: NeuButtonVariant.danger,
            onPrimary: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await ref.read(transactionRepositoryProvider).voidTransaction(tx.id!);
    ref.invalidate(transactionListProvider);
    ref.invalidate(transactionByIdProvider(transactionId));
    ref.invalidate(dashboardDataProvider);
    ref.invalidate(reportDataProvider);
    ref.invalidate(budgetSummaryProvider);
    ref.invalidate(categorySpendingProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi di-void.')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppTheme.of(context);
    final async = ref.watch(transactionByIdProvider(transactionId));
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Transaksi')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (tx) {
          if (tx == null) {
            return const Center(child: Text('Transaksi tidak ditemukan.'));
          }
          final isIncome = tx.isIncome;
          final color = isIncome ? AppTheme.success : AppTheme.error;
          final soft = isIncome ? palette.softSuccess : palette.softError;

          final rows = <(String, String)>[
            ('Tanggal', DateFormat('d MMMM yyyy', 'id_ID').format(tx.transactionDate)),
            ('Metode', tx.paymentMethod ?? '-'),
            if (tx.source != null) ('Sumber/Penerima', tx.source!),
            if (tx.description != null) ('Deskripsi', tx.description!),
            ('Status', tx.isPosted ? 'Posted' : 'Void'),
          ];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Column(
                children: [
                  NeuContainer(
                    style: NeuStyle.inset,
                    radius: 36,
                    width: 72,
                    height: 72,
                    color: soft,
                    distance: 3,
                    blur: 6,
                    child: Icon(
                      isIncome ? LucideIcons.arrowDown : LucideIcons.arrowUp,
                      color: color,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isIncome ? 'Pemasukan' : 'Pengeluaran',
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      CurrencyFormatter.format(tx.amount),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                  if (tx.isVoid) ...[
                    const SizedBox(height: 8),
                    NeuContainer(
                      style: NeuStyle.inset,
                      radius: 12,
                      color: palette.softError,
                      distance: 2,
                      blur: 4,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: const Text(
                        'VOID',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 24),
              NeuContainer(
                radius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(
                  children: rows.asMap().entries.map((entry) {
                    final (label, value) = entry.value;
                    return Column(
                      children: [
                        if (entry.key > 0) const NeuDivider(height: 2),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 110,
                                child: Text(
                                  label,
                                  style: TextStyle(fontSize: 11, color: palette.muted),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  value,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: palette.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),
              if (tx.isPosted)
                NeuButton(
                  label: 'Void Transaksi',
                  icon: LucideIcons.ban,
                  variant: NeuButtonVariant.danger,
                  expand: true,
                  onPressed: () => _void(context, ref, tx),
                ),
            ],
          );
        },
      ),
    );
  }
}
