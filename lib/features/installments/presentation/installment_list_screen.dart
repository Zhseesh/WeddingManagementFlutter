import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:weddingmanagementf/app/theme/app_theme.dart';
import 'package:weddingmanagementf/core/utils/currency_formatter.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_container.dart';
import 'package:weddingmanagementf/core/widgets/neu/neu_progress_bar.dart';
import 'package:weddingmanagementf/features/installments/data/installment_model.dart';
import 'package:weddingmanagementf/features/installments/presentation/providers/installment_providers.dart';

class InstallmentListScreen extends ConsumerWidget {
  const InstallmentListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(installmentListProvider);
    final palette = AppTheme.of(context);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                'Belum ada cicilan.\nTekan tombol + untuk menambah.',
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.muted),
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(installmentListProvider);
            await ref.read(installmentListProvider.future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _InstallmentCard(item: items[i]),
          ),
        );
      },
    );
  }
}

class _InstallmentCard extends StatelessWidget {
  final InstallmentWithSummary item;
  const _InstallmentCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final inst = item.installment;
    final nextDue = item.nextDueDate != null
        ? DateFormat('d MMM yyyy', 'id_ID').format(item.nextDueDate!)
        : null;
    return NeuContainer(
      radius: 16,
      onTap: () => context.push('/finance/installment/${inst.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    inst.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                NeuContainer(
                  style: NeuStyle.inset,
                  radius: 10,
                  color: palette.softPrimary,
                  distance: 2,
                  blur: 4,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    inst.statusLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _amount(context, 'Total', inst.totalAmount,
                      color: palette.ink),
                ),
                Expanded(
                  child: _amount(context, 'Dibayar', item.totalPaid,
                      color: AppTheme.tertiary),
                ),
                Expanded(
                  child: _amount(context, 'Sisa', item.remaining,
                      color: item.remaining > 0
                          ? AppTheme.error
                          : palette.muted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            NeuProgressBar(value: item.progress, height: 8),
            if (nextDue != null) ...[
              const SizedBox(height: 8),
              Text(
                'Jatuh tempo berikutnya: $nextDue',
                style: TextStyle(fontSize: 11, color: palette.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _amount(BuildContext context, String label, int value,
      {Color? color}) {
    final palette = AppTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 10, color: palette.muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            CurrencyFormatter.format(value),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
