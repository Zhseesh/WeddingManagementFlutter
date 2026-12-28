import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/installments/data/installment_model.dart';
import 'package:weddingmanagementf/features/installments/presentation/installment_form_sheet.dart';
import 'package:weddingmanagementf/features/installments/presentation/installment_payment_form_sheet.dart';
import 'package:weddingmanagementf/features/installments/presentation/providers/installment_providers.dart';
import 'package:weddingmanagementf/features/transactions/presentation/providers/transaction_providers.dart';

class InstallmentDetailScreen extends ConsumerWidget {
  final int installmentId;
  const InstallmentDetailScreen({super.key, required this.installmentId});

  Future<void> _cancelInstallment(BuildContext context, WidgetRef ref) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan cicilan?'),
        content: const Text('Cicilan akan ditandai "Dibatalkan". Riwayat pembayaran tetap ada.'),
        actions: [
          NeuDialogActions(
            secondaryLabel: 'Batal',
            onSecondary: () => Navigator.of(ctx).pop(false),
            primaryLabel: 'Batalkan',
            primaryVariant: NeuButtonVariant.danger,
            onPrimary: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(installmentRepositoryProvider).cancelInstallment(installmentId);
    ref.invalidate(installmentDetailProvider(installmentId));
    ref.invalidate(installmentListProvider);
    ref.invalidate(dashboardDataProvider);
    ref.invalidate(reportDataProvider);
  }

  Future<void> _voidPayment(BuildContext context, WidgetRef ref, InstallmentPaymentRecord p, int scheduleId) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Void pembayaran?'),
        content: const Text('Transaksi terkait tidak dihapus, tetapi tidak lagi dihitung.'),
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
    if (ok != true) return;
    await ref.read(installmentRepositoryProvider).voidSchedulePayment(
      transactionId: p.transactionId,
      scheduleId: scheduleId,
      installmentId: installmentId,
    );
    ref.invalidate(installmentDetailProvider(installmentId));
    ref.invalidate(installmentListProvider);
    ref.invalidate(transactionListProvider);
    ref.invalidate(dashboardDataProvider);
    ref.invalidate(reportDataProvider);
    ref.invalidate(budgetSummaryProvider);
    ref.invalidate(categorySpendingProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final async = ref.watch(installmentDetailProvider(installmentId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Cicilan'),
        actions: [
          async.maybeWhen(
            data: (d) => d == null
                ? const SizedBox.shrink()
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NeuIconButton(
                        icon: LucideIcons.pencil,
                        tooltip: 'Edit cicilan',
                        onPressed: d.summary.installment.status == 'cancelled'
                            ? null
                            : () => showInstallmentFormSheet(context, initial: d),
                      ),
                      const SizedBox(width: 8),
                      NeuIconButton(
                        icon: LucideIcons.circleX,
                        tooltip: 'Batalkan cicilan',
                        color: AppTheme.error,
                        onPressed: d.summary.installment.status == 'cancelled'
                            ? null
                            : () => _cancelInstallment(context, ref),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (detail) {
          if (detail == null) return const Center(child: Text('Cicilan tidak ditemukan.'));
          final s = detail.summary;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            children: [
              _HeaderCard(summary: s),
              const SizedBox(height: 20),
              const Text('Termin', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...detail.schedules.map((sw) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ScheduleTile(
                      sw: sw,
                      onPay: () => showInstallmentPaymentFormSheet(context, installmentId: installmentId, scheduleId: sw.schedule.id!),
                      onVoid: (payment) => _voidPayment(context, ref, payment, sw.schedule.id!),
                      canPay: s.installment.status != 'cancelled',
                    ),
                  )),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final InstallmentWithSummary summary;
  const _HeaderCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final pct = (summary.progress * 100).round();
    return NeuContainer(
      radius: 22,
      padding: const EdgeInsets.all(16),
      accentShadow: true,
      color: Color.lerp(palette.base, palette.primary, palette.isDark ? 0.30 : 0.16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  summary.installment.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.ink, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              NeuContainer(
                style: NeuStyle.inset,
                radius: 10,
                color: palette.softPrimary,
                distance: 2,
                blur: 4,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(
                  summary.installment.statusLabel,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: palette.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Sisa Tagihan', style: TextStyle(color: palette.muted, fontSize: 12)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(summary.remaining),
              style: TextStyle(color: palette.ink, fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          NeuProgressBar(value: summary.progress, height: 8),
          const SizedBox(height: 8),
          Text(
            '$pct% · Dibayar ${CurrencyFormatter.format(summary.totalPaid)} / ${CurrencyFormatter.format(summary.installment.totalAmount)}',
            style: TextStyle(color: palette.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  final ScheduleWithPayments sw;
  final VoidCallback onPay;
  final void Function(InstallmentPaymentRecord) onVoid;
  final bool canPay;
  const _ScheduleTile({required this.sw, required this.onPay, required this.onVoid, required this.canPay});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final s = sw.schedule;
    final display = s.displayStatus;
    Color statusColor;
    switch (display) {
      case 'paid':
        statusColor = AppTheme.success;
      case 'overdue':
        statusColor = AppTheme.error;
      case 'partial':
        statusColor = palette.primary;
      default:
        statusColor = palette.muted;
    }

    return NeuContainer(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Termin ${s.sequenceNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.ink)),
              ),
              const SizedBox(width: 8),
              NeuContainer(
                style: NeuStyle.inset,
                radius: 8,
                color: Color.lerp(palette.base, statusColor, palette.isDark ? 0.25 : 0.14),
                distance: 2,
                blur: 4,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(s.displayStatusLabel,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor)),
              ),
              if (canPay && display != 'paid') ...[
                const SizedBox(width: 8),
                NeuButton(
                  label: 'Bayar',
                  variant: NeuButtonVariant.soft,
                  minHeight: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  onPressed: onPay,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text('Jatuh tempo: ${DateFormat('d MMM yyyy', 'id_ID').format(s.dueDate)}',
              style: TextStyle(fontSize: 11, color: palette.muted)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _amount('Total', s.amount, palette.ink, palette)),
              Expanded(child: _amount('Dibayar', sw.totalPaid, AppTheme.success, palette)),
              Expanded(child: _amount('Sisa', sw.remaining, sw.remaining > 0 ? AppTheme.error : palette.muted, palette)),
            ],
          ),
          const SizedBox(height: 8),
          NeuProgressBar(value: sw.progress, height: 8),
          if (sw.payments.isNotEmpty) ...[
            const SizedBox(height: 10),
            const NeuDivider(height: 2),
            const SizedBox(height: 6),
            ...sw.payments.map((p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(LucideIcons.banknote, size: 16, color: p.isVoid ? palette.muted : AppTheme.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${CurrencyFormatter.format(p.amount)} · ${DateFormat('d MMM yyyy', 'id_ID').format(p.date)}${p.isVoid ? ' · VOID' : ''}',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.ink,
                              decoration: p.isVoid ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                      ),
                      if (!p.isVoid)
                        NeuIconButton(
                          icon: LucideIcons.undo2,
                          tooltip: 'Void pembayaran',
                          color: AppTheme.error,
                          size: 44,
                          iconSize: 16,
                          onPressed: () => onVoid(p),
                        ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _amount(String label, int value, Color color, NeuPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: palette.muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(CurrencyFormatter.format(value),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ),
      ],
    );
  }
}
