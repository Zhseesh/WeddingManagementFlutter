import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_button.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_divider.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/features/budget/presentation/providers/budget_providers.dart';
import 'package:weddingmanagementf/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:weddingmanagementf/features/reports/presentation/providers/report_providers.dart';
import 'package:weddingmanagementf/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:weddingmanagementf/features/vendors/data/vendor_model.dart';
import 'package:weddingmanagementf/features/vendors/presentation/payment_form_sheet.dart';
import 'package:weddingmanagementf/features/vendors/presentation/providers/vendor_providers.dart';
import 'package:weddingmanagementf/features/vendors/presentation/vendor_form_sheet.dart';

class VendorDetailScreen extends ConsumerWidget {
  final int vendorId;
  const VendorDetailScreen({super.key, required this.vendorId});

  Future<void> _void(BuildContext context, WidgetRef ref, PaymentRecord p) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Void pembayaran?'),
        content: const Text('Transaksi terkait tidak dihapus, tetapi tidak dihitung sebagai pembayaran.'),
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
    await ref.read(vendorRepositoryProvider).voidPayment(p.transactionId);
    ref.invalidate(vendorDetailProvider(vendorId));
    ref.invalidate(vendorListProvider);
    ref.invalidate(transactionListProvider);
    ref.invalidate(dashboardDataProvider);
    ref.invalidate(reportDataProvider);
    ref.invalidate(budgetSummaryProvider);
    ref.invalidate(categorySpendingProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppTheme.of(context);
    final async = ref.watch(vendorDetailProvider(vendorId));
    final detail = async.asData?.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Vendor'),
        actions: [
          NeuIconButton(
            icon: LucideIcons.pencil,
            tooltip: 'Edit vendor',
            onPressed: detail == null
                ? null
                : () => showVendorFormSheet(context, initial: detail.summary.vendor),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (detail) {
          if (detail == null) {
            return const Center(child: Text('Vendor tidak ditemukan.'));
          }
          final s = detail.summary;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _HeaderCard(summary: s),
              const SizedBox(height: 16),
              _InfoCard(vendor: s.vendor),
              const SizedBox(height: 20),
              Text(
                'Riwayat Pembayaran (${detail.payments.length})',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: palette.ink),
              ),
              const SizedBox(height: 8),
              if (detail.payments.isEmpty)
                NeuContainer(
                  style: NeuStyle.inset,
                  radius: 16,
                  padding: const EdgeInsets.all(24),
                  distance: 3,
                  blur: 6,
                  child: Center(
                    child: Text('Belum ada pembayaran.', style: TextStyle(color: palette.muted)),
                  ),
                )
              else
                ...detail.payments.map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PaymentTile(
                        record: p,
                        onVoid: p.isVoid ? null : () => _void(context, ref, p),
                      ),
                    )),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
      floatingActionButton: detail == null
          ? null
          : Semantics(
              button: true,
              label: 'Catat Pembayaran',
              excludeSemantics: true,
              child: NeuContainer(
                style: NeuStyle.extruded,
                radius: 18,
                color: palette.primary,
                distance: 4,
                blur: 8,
                accentShadow: true,
                onTap: () => showPaymentFormSheet(context, detail.summary),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.plus, size: 20, color: palette.onPrimary),
                    const SizedBox(width: 6),
                    Text(
                      'Catat Pembayaran',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final VendorWithPayment summary;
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
                  summary.vendor.name,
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
                  summary.vendor.statusEnum.label,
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
            '$pct% · Dibayar ${CurrencyFormatter.format(summary.totalPaid)} / ${CurrencyFormatter.format(summary.vendor.agreedPrice)}',
            style: TextStyle(color: palette.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final VendorModel vendor;
  const _InfoCard({required this.vendor});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final rows = <(IconData, String, String)>[
      if (vendor.contactName != null) (LucideIcons.user, 'Kontak', vendor.contactName!),
      if (vendor.phone != null) (LucideIcons.phone, 'Telepon', vendor.phone!),
      if (vendor.address != null) (LucideIcons.mapPin, 'Alamat', vendor.address!),
      if (vendor.notes != null) (LucideIcons.stickyNote, 'Catatan', vendor.notes!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return NeuContainer(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: rows.asMap().entries.map((entry) {
          final (icon, label, value) = entry.value;
          return Column(
            children: [
              if (entry.key > 0) const NeuDivider(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    NeuContainer(
                      style: NeuStyle.inset,
                      radius: 11,
                      width: 36,
                      height: 36,
                      color: palette.softPrimary,
                      distance: 2,
                      blur: 4,
                      child: Icon(icon, size: 18, color: palette.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: TextStyle(fontSize: 11, color: palette.muted)),
                          const SizedBox(height: 2),
                          Text(value,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.ink)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final PaymentRecord record;
  final VoidCallback? onVoid;
  const _PaymentTile({required this.record, this.onVoid});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return NeuContainer(
      radius: 16,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          NeuContainer(
            style: NeuStyle.inset,
            radius: 12,
            width: 40,
            height: 40,
            color: record.isVoid ? palette.line : palette.softSuccess,
            distance: 2,
            blur: 4,
            child: Icon(LucideIcons.banknote,
                size: 20, color: record.isVoid ? palette.muted : AppTheme.success),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CurrencyFormatter.format(record.amount),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: palette.ink,
                      decoration: record.isVoid ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${DateFormat('d MMM yyyy', 'id_ID').format(record.date)}'
                  '${record.method != null ? ' · ${record.method}' : ''}'
                  '${record.isVoid ? ' · VOID' : ''}',
                  style: TextStyle(fontSize: 11, color: palette.muted),
                ),
              ],
            ),
          ),
          if (!record.isVoid)
            NeuIconButton(
              icon: LucideIcons.undo2,
              tooltip: 'Void pembayaran',
              color: AppTheme.error,
              iconSize: 18,
              onPressed: onVoid,
            ),
        ],
      ),
    );
  }
}
